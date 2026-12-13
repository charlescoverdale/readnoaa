# ---- offline: recorded CO-OPS responses -------------------------------------

coops_router <- function(req) {
  url <- req$url
  q <- httr2::url_parse(url)$query
  if (grepl("stations.json", url, fixed = TRUE)) {
    return(mock_response(
      fixture_text(paste0("coops_stations_", q$type, ".json")),
      type = "application/json"
    ))
  }
  file <- switch(q$product,
    predictions   = "coops_hilo.csv",
    water_level   = "coops_water_level.csv",
    hourly_height = "coops_hourly.csv",
    monthly_mean  = "coops_monthly.csv",
    water_temperature = "coops_water_temperature.csv"
  )
  mock_response(fixture_text(file))
}

local_coops_mock <- function(respond = coops_router, .env = parent.frame()) {
  local_noaa_mock(respond, .env = .env)
  withr::local_options(readnoaa.quiet = TRUE, .local_envir = .env)
}


test_that("station IDs and arguments are validated before any request", {
  expect_error(noaa_tides("941429", "2025-01-01", "2025-01-02"),
               "seven-character")
  expect_error(noaa_tides(c("9414290", "8665530"), "2025-01-01",
                          "2025-01-02"), "seven-character")
  expect_error(noaa_tides("9414290", "2025-02-01", "2025-01-01"),
               "must be before")
  expect_error(noaa_water_level("9414290", "2025-01-01", "2025-01-02",
                                units = "imperial"))
  expect_error(noaa_tides("9414290", "2025-01-01", "2025-01-02", datum = ""),
               "datum")
  expect_error(noaa_tide_stations(lat = 30), "both")
})

test_that("date ranges are chunked to the product limit", {
  ch <- coops_chunks(as.Date("2024-01-01"), as.Date("2024-03-15"), 31L)
  expect_length(ch, 3L)
  expect_identical(ch[[1]], as.Date(c("2024-01-01", "2024-01-31")))
  expect_identical(ch[[3]], as.Date(c("2024-03-03", "2024-03-15")))

  # Leap year: 366 days need two 365-day chunks, with no gap or overlap.
  ch <- coops_chunks(as.Date("2024-01-01"), as.Date("2024-12-31"), 365L)
  expect_length(ch, 2L)
  expect_identical(ch[[2]], as.Date(c("2024-12-31", "2024-12-31")))

  expect_length(
    coops_chunks(as.Date("2024-01-01"), as.Date("2024-01-01"), 31L), 1L
  )
})

test_that("noaa_tides parses high/low predictions", {
  local_coops_mock()
  df <- noaa_tides("9414290", "2025-01-01", "2025-01-02")

  expect_named(df, c("station", "datetime", "prediction", "type"))
  expect_s3_class(df$datetime, "POSIXct")
  expect_identical(attr(df$datetime, "tzone"), "UTC")
  expect_identical(df$datetime[1], as.POSIXct("2025-01-01 01:55", tz = "UTC"))
  expect_type(df$prediction, "double")
  expect_identical(df$type[1:2], c("L", "H"))
  expect_identical(attr(df, "datum"), "MLLW")
  expect_identical(attr(df, "units"), "metric")
})

test_that("tz changes the display zone but not the instants", {
  local_coops_mock()
  utc <- noaa_tides("9414290", "2025-01-01", "2025-01-02")
  la  <- noaa_tides("9414290", "2025-01-01", "2025-01-02",
                    tz = "America/Los_Angeles")
  expect_identical(as.numeric(utc$datetime), as.numeric(la$datetime))
  expect_identical(format(la$datetime[1], "%H:%M"), "17:55")
  expect_error(
    noaa_tides("9414290", "2025-01-01", "2025-01-02", tz = "Mars/Base"),
    "time zone"
  )
})

test_that("chunks are bound in order without duplicates", {
  local_coops_mock()
  # A 40-day 6-minute request makes two calls; the mock returns the same
  # rows to both, which must not be duplicated in the result.
  df <- noaa_water_level("9414290", "2025-01-01", "2025-02-09",
                         interval = "6")
  expect_false(anyDuplicated(df$datetime) > 0)
  expect_false(is.unsorted(df$datetime))
})

test_that("noaa_water_level parses 6-minute, hourly and monthly products", {
  local_coops_mock()

  six <- noaa_water_level("9414290", "2025-01-01", "2025-01-01",
                          interval = "6")
  expect_named(
    six,
    c("station", "datetime", "water_level", "sigma", "o_or_i", "f", "r",
      "l", "quality")
  )
  expect_type(six$water_level, "double")
  expect_type(six$quality, "character")
  expect_identical(six$station[1], "9414290")

  hr <- noaa_water_level("9414290", "2025-01-01", "2025-01-01")
  expect_named(
    hr, c("station", "datetime", "water_level", "sigma", "o_or_i", "l")
  )

  mo <- noaa_water_level("9414290", "2020-01-01", "2020-03-31",
                         interval = "monthly", datum = "msl")
  expect_s3_class(mo$date, "Date")
  expect_identical(mo$date[1], as.Date("2020-01-01"))
  expect_true(all(c("highest", "msl", "mllw", "lowest") %in% names(mo)))
  expect_type(mo$inferred, "logical")
  expect_identical(attr(mo, "datum"), "MSL")
})

test_that("noaa_water_temperature parses readings, gaps and flags", {
  seen <- new.env()
  local_coops_mock(function(req) {
    seen$query <- httr2::url_parse(req$url)$query
    coops_router(req)
  })
  df <- noaa_water_temperature("9454240", "2025-11-12", "2025-11-12")

  expect_named(df, c("station", "datetime", "water_temperature", "x", "n",
                     "r"))
  expect_identical(df$datetime[1], as.POSIXct("2025-11-12 00:00", tz = "UTC"))
  expect_identical(df$water_temperature, c(5.4, 5.3, NA, 5.1))
  expect_identical(df$x, c(0, 0, 1, 0))
  expect_identical(attr(df, "units"), "metric")
  expect_null(attr(df, "datum"))

  # No datum is sent; hourly asks for interval = h, six-minute for none.
  expect_null(seen$query$datum)
  expect_identical(seen$query$product, "water_temperature")
  expect_identical(seen$query$interval, "h")
  noaa_water_temperature("9454240", "2025-11-12", "2025-11-12",
                         interval = "6", units = "standard")
  expect_null(seen$query$interval)
  expect_identical(seen$query$units, "english")
})

test_that("water temperature is chunked to 31 days at six minutes", {
  n <- new.env()
  n$calls <- 0L
  local_coops_mock(function(req) {
    n$calls <- n$calls + 1L
    coops_router(req)
  })
  noaa_water_temperature("9454240", "2025-01-01", "2025-03-15",
                         interval = "6", cache = FALSE)
  expect_identical(n$calls, 3L)
  n$calls <- 0L
  noaa_water_temperature("9454240", "2024-01-01", "2024-12-31",
                         cache = FALSE)
  expect_identical(n$calls, 2L)
})

test_that("standard units are sent to CO-OPS as english", {
  seen <- new.env()
  local_coops_mock(function(req) {
    seen$query <- httr2::url_parse(req$url)$query
    coops_router(req)
  })
  noaa_tides("9414290", "2025-01-01", "2025-01-02", units = "standard")
  seen <- seen$query
  expect_identical(seen$units, "english")
  expect_identical(seen$time_zone, "gmt")
  expect_identical(seen$interval, "hilo")
  expect_identical(seen$begin_date, "20250101")
})

test_that("a no-data window is an error only if every chunk is empty", {
  local_coops_mock(function(req) {
    mock_response(fixture_text("coops_nodata.csv"))
  })
  expect_error(
    noaa_water_level("9414290", "2027-01-01", "2027-01-02"),
    "returned no water levels"
  )
})

test_that("CO-OPS error shapes become informative errors", {
  local_coops_mock(function(req) {
    mock_response(
      paste0(
        '{"error": {"message":" The station is not a valid station ',
        'or there is system error."}}'
      ),
      status = 400L, type = "application/json"
    )
  })
  expect_error(noaa_tides("0000000", "2025-01-01", "2025-01-02"),
               "not a valid station")

  local_coops_mock(function(req) {
    mock_response(
      "\n The supported Datum values are: MHHW, MHW, MTL, MSL, MLW, MLLW\n",
      status = 400L
    )
  })
  expect_error(noaa_water_level("9414290", "2025-01-01", "2025-01-02",
                                datum = "FOO"),
               "supported Datum")

  local_coops_mock(function(req) {
    mock_response(paste(
      "Date Time, Prediction",
      paste(
        "No Predictions data was found.",
        "Please make sure the Datum input is valid."
      ),
      sep = "\n"
    ))
  })
  expect_error(noaa_tides("9414290", "2025-01-01", "2025-01-02",
                          datum = "FOO", interval = "h"),
               "Subordinate")
})

test_that("noaa_tide_stations reads and filters the station list", {
  local_coops_mock()

  wl <- noaa_tide_stations()
  expect_identical(wl$station, c("8665530", "9063020", "9414290"))
  expect_type(wl$latitude, "double")
  expect_identical(wl$tidal, c(TRUE, FALSE, TRUE))

  expect_identical(noaa_tide_stations(state = "ca")$station, "9414290")
  expect_identical(noaa_tide_stations(text = "charles")$station, "8665530")
  expect_identical(nrow(noaa_tide_stations(limit = 1)), 1L)
  expect_identical(
    noaa_tide_stations(bbox = c(30, -85, 35, -75))$station, "8665530"
  )

  # A numeric ID is accepted and treated as text.
  expect_identical(
    noaa_tides(9414290, "2025-01-01", "2025-01-02")$station[1], "9414290"
  )

  tp <- noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29,
                           radius_km = 100)
  expect_identical(tp$station, c("8674638", "8670870"))
  expect_false(is.unsorted(tp$distance_km))
  expect_identical(tp$prediction_type, c("subordinate", "harmonic"))
  expect_identical(tp$reference_station, c("8670870", NA))
})

test_that("noaa_tide_stations lists water temperature sensors", {
  local_coops_mock()
  wt <- noaa_tide_stations("watertemp", state = "AK")
  expect_identical(wt$station, c("9454050", "9454240"))
  expect_identical(wt$name, c("Cordova", "Valdez"))
  expect_true(all(wt$tidal))
})

test_that("predictions are cached and served without a second request", {
  counter <- new.env()
  counter$n <- 0L
  local_coops_mock(function(req) {
    counter$n <- counter$n + 1L
    coops_router(req)
  })
  a <- noaa_tides("9414290", "2025-01-01", "2025-01-02")
  b <- noaa_tides("9414290", "2025-01-01", "2025-01-02")
  expect_identical(counter$n, 1L)
  expect_identical(a, b)
  noaa_tides("9414290", "2025-01-01", "2025-01-02", refresh = TRUE)
  expect_identical(counter$n, 2L)
})

test_that("recent observations are not cached", {
  counter <- new.env()
  counter$n <- 0L
  local_coops_mock(function(req) {
    counter$n <- counter$n + 1L
    coops_router(req)
  })
  day <- format(Sys.Date() - 3)
  noaa_water_level("9414290", day, day, interval = "6")
  noaa_water_level("9414290", day, day, interval = "6")
  expect_identical(counter$n, 2L)
})

test_that("json_values handles escapes, numbers and nulls", {
  j <- paste0(
    '{"count": 2, "stations": [{"id":"1","name":"A \\"q\\" \\u00e9 b\\/c",',
    '"lat":1.5,"tidal":true,"s":{"self":null}},',
    '{"id":"2","name":null,"lat":-2,"tidal":false}]}'
  )
  expect_identical(json_values(j, "name"), c("A \"q\" é b/c", NA))
  expect_identical(json_values(j, "lat"), c("1.5", "-2"))
  expect_identical(json_values(j, "tidal"), c("true", "false"))
})


# ---- live -------------------------------------------------------------------

test_that("live: Fort Pulaski high/low predictions", {
  skip_on_cran()
  skip_if_offline()
  withr::local_options(readnoaa.cache_dir = tempfile(), readnoaa.quiet = TRUE)

  df <- noaa_tides("8670870", "2026-12-01", "2026-12-02")
  expect_gt(nrow(df), 6L)
  expect_setequal(unique(df$type), c("H", "L"))
})

test_that("live: San Francisco 6-minute water level spans chunks", {
  skip_on_cran()
  skip_if_offline()
  withr::local_options(readnoaa.cache_dir = tempfile(), readnoaa.quiet = TRUE)

  df <- noaa_water_level("9414290", "2024-12-15", "2025-01-20",
                         interval = "6")
  expect_identical(nrow(df), 37L * 240L)
  expect_false(anyDuplicated(df$datetime) > 0)
})

test_that("live: Valdez hourly water temperature spans a year boundary", {
  skip_on_cran()
  skip_if_offline()
  withr::local_options(readnoaa.cache_dir = tempfile(), readnoaa.quiet = TRUE)

  df <- noaa_water_temperature("9454240", "2024-12-20", "2025-01-10")
  expect_identical(nrow(df), 22L * 24L)
  expect_false(anyDuplicated(df$datetime) > 0)
  expect_true(all(df$water_temperature > -3 & df$water_temperature < 20,
                  na.rm = TRUE))
})

test_that("live: Charleston gauge is in the station list", {
  skip_on_cran()
  skip_if_offline()
  withr::local_options(readnoaa.cache_dir = tempfile(), readnoaa.quiet = TRUE)

  st <- noaa_tide_stations(state = "SC")
  expect_true("8665530" %in% st$station)
})
