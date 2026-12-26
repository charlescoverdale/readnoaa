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

# --- 1. Missing codes in the normals ------------------------------------------

test_that("the normals' missing code is NA, not -9999", {
  # JFK airport, extracted from the daily normals.
  mock_csv(c(
    '"STATION","DATE","DLY-SNOW-50PCTL","YTD-PRCP-NORMAL"',
    '"USW00094789","02-28","   1.4","   5.99"',
    '"USW00094789","02-29","-9999.0","-9999.00"',
    '"USW00094789","03-01","   1.0","   6.11"'
  ))
  n <- noaa_normals("USW00094789", "daily")
  expect_equal(n$ytd_prcp_normal, c(5.99, NA, 6.11))
  expect_equal(mean(n$dly_snow_50pctl, na.rm = TRUE), 1.2)
  g <- noaa_get("normals-daily-1991-2020", "USW00094789", "2020-02-28",
                "2020-03-01")
  expect_true(is.na(g$dly_snow_50pctl[2]))
})

test_that("a normal that rounds to zero is 0 and -9999 elsewhere is kept", {
  # -7777 is documented as "nonzero value that rounds to zero".
  df <- parse_noaa_csv(
    'STATION,DATE,NormalsCoolingDegreeDay\nA,2024-01-31T23:59:00,-7777',
    "local-climatological-data"
  )
  expect_equal(df$normalscoolingdegreeday, 0)
  # Central Park, 1 January, 1981-2010 normals. The -6666 is made up.
  df <- parse_noaa_csv(paste0("STATION,DATE,DLY-CLDD-BASE45,DLY-HTDD-BASE40,",
                              "DLY-SNWD-50PCTL\nUSW00094728,01-01,-7777,8,-6666"),
                       "normals-daily")
  expect_equal(df$dly_cldd_base45, 0)
  expect_equal(df$dly_htdd_base40, 8)
  expect_true(is.na(df$dly_snwd_50pctl))
  df <- parse_noaa_csv("STATION,DATE,X\nA,2024-01-01,-9999", "daily-summaries")
  expect_equal(df$x, -9999)
})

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

# --- 3. Global summary of the day -----------------------------------------------

gsod <- c(
  # Central Park, 1 and 4 January 2024, as NCEI publishes them.
  paste0('"STATION","DATE","FRSHTT","GUST","MAX","PRCP","SLP","SNDP","STP",',
         '"TEMP","VISIB","WDSP"'),
  paste0('"72505394728","2024-01-01","010000","999.9","  46.9"," 0.01",',
         '"1016.1","999.9","011.1","  42.5","  9.8","  3.0"'),
  paste0('"72505394728","2024-01-04","000000"," 22.9","9999.9","99.99",',
         '"9999.9","999.9","9999.9","  40.0","999.9","  6.0"')
)

test_that("the global summary of the day is metric, without missing codes", {
  log <- mock_csv(gsod)
  g <- noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01",
                "2024-01-04", drop_empty = FALSE)
  # By hand: (42.5 - 32) * 5/9 = 5.8 C; 22.9 knots * 0.51444 = 11.8 m/s;
  # 0.01 in = 0.25 mm; 9.8 miles = 15.8 km.
  expect_equal(g$temp, c(5.8, 4.4))
  expect_equal(g$gust, c(NA, 11.8))
  expect_equal(g$prcp, c(0.25, NA))
  expect_equal(g$max, c(8.3, NA))
  expect_equal(g$visib, c(15.8, NA))
  expect_equal(g$slp, c(1016.1, NA))
  expect_true(all(is.na(g$sndp)))
  expect_identical(g$frshtt, c("010000", "000000"))
  # Ask for the published units: the service converts the missing codes.
  expect_false(grepl("units=", log$urls[1], fixed = TRUE))
})

test_that("standard units of the global summary of the day are unchanged", {
  mock_csv(gsod)
  g <- noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01",
                "2024-01-04", units = "standard")
  expect_equal(g$temp, c(42.5, 40))
  expect_equal(g$gust, c(NA, 22.9))
  expect_equal(g$slp, c(30.01, NA)) # the service's own conversion
})

test_that("hourly precipitation is in millimetres, without missing codes", {
  mock_csv(c('"STATION","DATE","DlySum","HR00Val","HR01Val"',
             '"USC00087851","2012-01-18","31","31","-9999"'))
  p <- noaa_get("coop-hourly-precipitation", "USC00087851", "2012-01-18",
                "2012-01-18", drop_empty = FALSE)
  # 31 hundredths of an inch is 7.87 mm.
  expect_equal(p$dlysum, 7.87)
  expect_true(is.na(p$hr01val))
  p <- noaa_get("coop-hourly-precipitation", "USC00087851", "2012-01-18",
                "2012-01-18", units = "standard")
  expect_equal(p$dlysum, 0.31)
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

# --- 7 and 8. Local climatological data --------------------------------------------------

lcd <- c(
  paste0('"STATION","DATE","SOURCE","HourlyPrecipitation","HourlyVisibility",',
         '"HourlyWindDirection","HourlySkyConditions","DailySnowfall"'),
  '"72505394728","2024-01-01T00:51:00","7","T","2.82V","VRB","OVC:08 50","T"',
  '"72505394728","2024-01-01T01:51:00","O","0.25","16.09","040","CLR:00","9.9s"',
  '"72505394728","2024-01-01T02:51:00","7","","M","VRB","CLR:00",""'
)

test_that("local climatological data keep traces and marked numbers", {
  mock_csv(lcd)
  expect_warning(
    x <- noaa_get("local-climatological-data", "72505394728", "2024-01-01",
                  "2024-01-01"),
    'hourlywinddirection: 2 \\("VRB"\\)'
  )
  expect_equal(x$hourlyprecipitation, c(0, 0.25, NA))
  expect_equal(x$dailysnowfall, c(0, 9.9, NA))
  expect_equal(x$hourlyvisibility, c(2.82, 16.09, NA))
  expect_equal(x$hourlywinddirection, c(NA, 40, NA))
  expect_equal(x$hourlyskyconditions[1], "OVC:08 50")
  # A documented missing value is not reported as lost.
  w <- tryCatch(parse_noaa_csv(paste(lcd, collapse = "\n"),
                               "local-climatological-data"),
                warning = conditionMessage)
  expect_false(grepl("visibility|source", w))
})

test_that("local climatological data say that times are local", {
  mock_csv(lcd)
  withr::local_options(readnoaa.quiet = FALSE)
  expect_message(
    suppressWarnings(noaa_get("local-climatological-data", "72505394728",
                              "2024-01-01", "2024-01-01")),
    "local standard time"
  )
})

test_that("marine flag strings stay text", {
  df <- parse_noaa_csv(
    "STATION,DATE,TRIM_FLAG,AIR_TEMP\nA,2010-01-01T00:00:00,1111FF,13.6",
    "global-marine"
  )
  expect_identical(df$trim_flag, "1111FF")
  df <- parse_noaa_csv(
    "STATION,DATE,TRIM_FLAG,AIR_TEMP\nA,2010-01-01T00:00:00,111111,13.6",
    "global-marine"
  )
  expect_identical(df$trim_flag, "111111")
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
