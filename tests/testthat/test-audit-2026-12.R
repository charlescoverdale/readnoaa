# Regression tests for the faults found by the December 2026 audit. They run
# on short extracts of real NCEI responses, so they need no connection.

# Answer every request with one CSV text, and keep the URLs that were asked.
mock_csv <- function(lines, .env = parent.frame()) {
  log <- new.env()
  log$urls <- character()
  local_noaa_mock(function(req) {
    log$urls <- c(log$urls, utils::URLdecode(req$url))
    mock_response(paste(lines, collapse = "\n"))
  }, .env = .env)
  withr::local_options(readnoaa.quiet = TRUE, .local_envir = .env)
  log
}

quietly <- function(expr) suppressWarnings(suppressMessages(expr))

# --- 2. Month-only dates --------------------------------------------------------

test_that("a month as an end date means its last day", {
  expect_equal(validate_date("2024-02", "end_date", end = TRUE), "2024-02-29")
  expect_equal(validate_date("2023-12", "end_date", end = TRUE), "2023-12-31")
  expect_equal(validate_date("2024-02"), "2024-02-01")

  log <- mock_csv(c('"STATION","DATE","TMAX"', '"USW00094728","2024-01-01","8"'))
  noaa_daily("USW00094728", "2024-01", "2024-01")
  noaa_monthly("USW00094728", "2024-01", "2024-02")
  noaa_annual("USW00094728", "2024-01", "2024-12")
  noaa_get("daily-summaries", "USW00094728", "2024-01", "2024-04")
  expect_match(log$urls[1], "startDate=2024-01-01&endDate=2024-01-31")
  expect_match(log$urls[2], "endDate=2024-02-29")
  expect_match(log$urls[3], "endDate=2024-12-31")
  expect_match(log$urls[4], "endDate=2024-04-30")
})

test_that("the coastal functions end on the last day of the month too", {
  log <- mock_csv(fixture_text("coops_hourly.csv"))
  noaa_water_level("9414290", "2025-01", "2025-01")
  expect_match(log$urls[1], "begin_date=20250101&end_date=20250131")
})

# --- 4. Bounding box order --------------------------------------------------------

test_that("noaa_get sends the bounding box as north, west, south, east", {
  log <- mock_csv(c('"STATION","DATE","LATITUDE"',
                    '"A","2024-01-01T00:00:00","35"'))
  noaa_get("global-marine", bbox = c(30, -80, 40, -70),
           start_date = "2024-01-01", end_date = "2024-01-01")
  expect_match(log$urls[1], "boundingBox=40,-80,30,-70")
  noaa_get("global-marine", bbox = c(10, 170, 20, 190),
           start_date = "2024-01-01", end_date = "2024-01-01")
  expect_match(log$urls[2], "boundingBox=20,170,10,-170")
  expect_error(noaa_get("global-marine", bbox = c(40, -80, 30, -70)),
               "south, west, north, east")
})

# --- 6. The 180 degree line -----------------------------------------------------------

test_that("station searches work across the 180 degree line", {
  # Fiji, New York and Wellington.
  stations <- c(
    "FJM00091652 -16.6900 -179.8770    3.0    VANUA BALAVU",
    "FJM00091659 -17.7430  178.4500    6.0    SUVA",
    "USW00094728  40.7789  -73.9692   42.7 NY CENTRAL PARK",
    "NZM00093439 -41.3330  174.8000   12.0    WELLINGTON"
  )
  local_noaa_mock(function(req) {
    mock_response(paste(stations, collapse = "\n"), type = "text/plain")
  })
  withr::local_options(readnoaa.quiet = TRUE)
  fiji <- c("FJM00091652", "FJM00091659")
  expect_setequal(noaa_nearby(-17, 179.9, 300)$station, fiji)
  expect_setequal(noaa_nearby(-17, -179.9, 300)$station, fiji)
  expect_equal(noaa_nearby(-17, 179.9, 300)$distance_km,
               noaa_nearby(-17, -180.1 + 360, 300)$distance_km)
  expect_setequal(noaa_stations(bbox = c(-20, 177, -15, -178))$station, fiji)
  expect_setequal(noaa_stations(bbox = c(-20, 177, -15, 182))$station, fiji)
  expect_equal(noaa_nearby(40.78, 286.03, 25)$station, "USW00094728")
  expect_equal(nrow(noaa_stations(bbox = c(-90, -180, 90, 180))), 4L)
  expect_equal(nrow(noaa_stations(bbox = c(-90, 0, 90, 360))), 4L)
  expect_error(noaa_nearby(c(40, 41), -74), "single number")
})

test_that("a search near the pole looks at every longitude", {
  # 85 N: 60 degrees of longitude is only 499 km (law of cosines).
  local_noaa_mock(function(req) {
    mock_response("XXM00000001  85.0000   60.0000    0.0    ICE STATION",
                  type = "text/plain")
  })
  withr::local_options(readnoaa.quiet = TRUE)
  expected <- 6371 * acos(sin(85 * pi / 180)^2 +
                            cos(85 * pi / 180)^2 * cos(pi / 3))
  expect_equal(noaa_nearby(85, 0, 560)$distance_km, expected, tolerance = 1e-6)
})

# --- 11. Clearing the cache -------------------------------------------------------------

test_that("noaa_clear_cache deletes only what readnoaa wrote", {
  d <- withr::local_tempdir()
  withr::local_options(readnoaa.cache_dir = d, readnoaa.quiet = TRUE)
  dir.create(file.path(d, "results"))
  key <- noaa_cache_key("daily-summaries", "USW00094728", "2024-01-01")
  other <- noaa_cache_key("new-dataset", "A", "2024-01-01", "2024-01-31")
  ours <- c(key, other, paste0(key, ".tmp123"), "ghcnd_stations.rds",
            "coops_stations_waterlevels.json",
            "coops_predictions_9414290_20250101_0123456789ab.csv",
            "daily-summaries_USW00094728_2024-01-01_2024-01-31_metric.csv")
  theirs <- c("thesis.docx", file.path("results", "model.csv"), "rain.csv",
              "run_202412311230.csv")
  file.create(file.path(d, c(ours, theirs)))
  expect_setequal(noaa_cache_info()$file, ours)
  withr::with_options(
    list(readnoaa.quiet = FALSE),
    expect_message(noaa_clear_cache(), "Left 4 other items")
  )
  expect_setequal(list.files(d, recursive = TRUE), theirs)
})
