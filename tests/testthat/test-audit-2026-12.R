# Regression tests for the faults found by the December 2026 audit. Most run
# on short extracts of real NCEI responses, so they need no connection; the
# live tests at the end check whole responses.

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

test_that("station pressure has its thousands digit, and NA where missing", {
  # The four shapes NCEI publishes. The last is a real 999.9, which only its
  # count of observations shows.
  rows <- c('"STATION","DATE","STP","STP_ATTRIBUTES"',
            '"A","2024-01-01","011.1","24"',
            '"A","2024-01-02","832.0","24"',
            '"A","2024-01-03","999.9"," 0"',
            '"A","2024-01-04","999.9","14"')
  get <- function(...) {
    noaa_get("global-summary-of-the-day", "A", "2024-01-01", "2024-01-04",
             drop_empty = FALSE, ...)
  }
  mock_csv(rows)
  expect_equal(get(include_flags = TRUE)$stp, c(1011.1, 832, NA, 999.9))
  mock_csv(sub(',"[^"]*"$', "", rows))
  expect_equal(get()$stp, c(1011.1, 832, NA, NA))
  # 1011.1 hPa is 29.86 inches of mercury, not 0.33.
  expect_equal(get(units = "standard", cache = FALSE)$stp[1:2],
               c(29.86, 24.57))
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

# --- 5. Data type codes -------------------------------------------------------------

test_that("data types are matched in any case, and an empty one is reported", {
  # The service returns an empty column for a code it does not know.
  local_noaa_mock(function(req) {
    code <- httr2::url_parse(req$url)$query$dataTypes
    value <- if (identical(code, "TMAX")) "8.3" else ""
    mock_response(paste0('"STATION","DATE","', code, '"\n',
                         '"USW00094728","2024-01-01","', value, '"'))
  })
  withr::local_options(readnoaa.quiet = TRUE)
  expect_no_warning(
    d <- noaa_daily("USW00094728", "2024-01-01", "2024-01-01", "tmax")
  )
  expect_equal(d$tmax, 8.3)
  expect_warning(
    d <- noaa_daily("USW00094728", "2024-01-01", "2024-01-01", "TMXA"), "TMXA"
  )
  expect_true(is.na(d$tmxa))

  # Two datasets have mixed-case codes, which must be sent as given.
  log <- mock_csv(c('"STATION","DATE","HourlyDryBulbTemperature"',
                    '"72505394728","2024-01-01T00:51:00","5.6"'))
  noaa_get("local-climatological-data", "72505394728", "2024-01-01",
           "2024-01-01", datatypes = "HourlyDryBulbTemperature")
  expect_match(log$urls[1], "dataTypes=HourlyDryBulbTemperature")
})

test_that("units are matched in any case and checked", {
  log <- mock_csv(c('"STATION","DATE","TMAX"', '"USW00094728","2024-01-01","8"'))
  noaa_daily("USW00094728", "2024-01-01", "2024-01-01", units = "Metric")
  expect_match(log$urls[1], "units=metric")
  expect_error(
    noaa_daily("USW00094728", "2024-01-01", "2024-01-01", units = "celsius"),
    "metric"
  )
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

# --- 9. Stations without data ----------------------------------------------------------

test_that("stations that returned nothing are named in a warning", {
  mock_csv(c('"STATION","DATE","TMAX"', '"USW00094728","2024-01-01","8.3"'))
  ids <- c("USW00094728", "USW00099999")
  expect_warning(noaa_daily(ids, "2024-01-01", "2024-01-01"), "USW00099999")
  expect_warning(noaa_monthly(ids, "2024-01", "2024-01"), "USW00099999")
  expect_warning(noaa_annual(ids, "2024-01", "2024-01"), "USW00099999")
  expect_warning(noaa_get("daily-summaries", ids, "2024-01", "2024-01"),
                 "USW00099999")
  expect_no_warning(noaa_daily(ids[1], "2024-01-01", "2024-01-01"))
  mock_csv('"STATION","DATE","HLY-TEMP-NORMAL"')
  expect_warning(noaa_normals("USW00094728", "hourly"), "USW00094728")
})

# --- 10. Data types of the monthly and annual summaries -----------------------------------

test_that("monthly data types are read from the monthly dataset", {
  local_noaa_mock()
  withr::local_options(readnoaa.quiet = TRUE)
  # The fixture holds PRCP and TAVG; the daily inventory has no TAVG here.
  expect_equal(noaa_datatypes("global-summary-of-the-month", "USW00094728"),
               c("PRCP", "TAVG"))
  expect_equal(noaa_datatypes("global-summary-of-the-year", "USW00094728"),
               c("PRCP", "TAVG"))
})

test_that("data types are listed in the spelling the service accepts", {
  mock_csv(c('"STATION","DATE","MLY-TMAX-NORMAL"',
             '"USW00094728","01","39.5"'))
  codes <- noaa_datatypes("normals-monthly-1991-2020", "USW00094728")
  expect_equal(codes, "MLY-TMAX-NORMAL")
  expect_no_warning(n <- noaa_normals("USW00094728", datatypes = codes))
  expect_named(attributes(n), c("names", "row.names", "class"),
               ignore.order = TRUE)
  mock_csv(c('"STATION","DATE","HourlyDryBulbTemperature"',
             '"72505394728","2024-01-01T00:51:00","5.6"'))
  expect_equal(noaa_datatypes("local-climatological-data", "72505394728"),
               "HourlyDryBulbTemperature")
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

# --- Messages -----------------------------------------------------------------------------

test_that("a Great Lakes gauge is pointed to its datum, not its station ID", {
  local_noaa_mock(function(req) {
    mock_response("There is no MLLW for the station: 9087023", 400L,
                  "text/plain")
  })
  withr::local_options(readnoaa.quiet = TRUE)
  expect_error(noaa_water_level("9087023", "2024-01-01", "2024-01-01"), "IGLD")
})

test_that("a server error on the station list is not called a lost connection", {
  local_noaa_mock(function(req) mock_response("gone", 404L, "text/plain"))
  withr::local_options(readnoaa.quiet = TRUE)
  msg <- tryCatch(noaa_stations(text = "Heathrow"), error = conditionMessage)
  expect_match(msg, "HTTP 404")
  expect_no_match(msg, "internet connection")
})

# --- Live responses --------------------------------------------------------------------------

local_live <- function(.env = parent.frame()) {
  skip_on_cran()
  skip_if_offline()
  withr::local_options(readnoaa.cache_dir = withr::local_tempdir(.local_envir = .env),
                       readnoaa.quiet = TRUE, .local_envir = .env)
}

test_that("live: a year asked for by month has every day and all its rain", {
  local_live()
  d <- noaa_daily("USW00094728", "2024-01", "2024-12", "prcp")
  expect_equal(nrow(d), 366L)
  # NCEI's own total for 2024 is 1,178.0 mm.
  y <- noaa_annual("USW00094728", "2024-01", "2024-12", "PRCP")
  expect_equal(sum(d$prcp), y$prcp, tolerance = 0.001)
  expect_equal(y$prcp, 1178, tolerance = 0.001)
})

test_that("live: no missing codes are left in the normals", {
  local_live()
  n <- noaa_normals("USW00094789", "daily")
  num <- unlist(n[vapply(n, is.numeric, NA)])
  expect_gt(min(num, na.rm = TRUE), -200)
  expect_equal(mean(n$dly_snow_50pctl, na.rm = TRUE), 0.815, tolerance = 0.01)
})

test_that("live: GSOD agrees with GHCN-Daily for the same station", {
  local_live()
  g <- noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01",
                "2024-01-10")
  expect_lt(max(g$temp), 12)
  expect_lt(max(g$gust, na.rm = TRUE), 40)
  d <- noaa_daily("USW00094728", "2024-01-01", "2024-01-10", "TMAX")
  # GSOD uses the UTC day, so compare the warmest day, not each day.
  expect_equal(max(g$max), max(d$tmax), tolerance = 0.15)
})

test_that("live: the marine dataset works across the 180 degree line", {
  local_live()
  m <- quietly(noaa_get("global-marine", bbox = c(10, 170, 20, -170),
                        start_date = "2010-01-01", end_date = "2010-01-02"))
  expect_true(any(m$longitude > 170) && any(m$longitude < -170))
  expect_true(all(abs(m$longitude) >= 170))
})
