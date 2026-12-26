# Offline tests against recorded NCEI responses (see helper-mock.R). These
# run everywhere, including on CRAN, and exercise the full request, parse and
# cache path without touching the network.

# Wraps the fixture router and records every request URL it sees.
recording_router <- function() {
  seen <- new.env()
  seen$urls <- character()
  list(
    respond = function(req) {
      seen$urls <- c(seen$urls, req$url)
      noaa_fixture_router(req)
    },
    urls = function() seen$urls
  )
}

query_of <- function(url) httr2::url_parse(url)$query


# ---- data functions ---------------------------------------------------------

test_that("noaa_daily parses a recorded response into a tidy frame", {
  local_noaa_mock()
  df <- suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07"))

  expect_named(df, c("station", "name", "date", "prcp", "tmax", "tmin"))
  expect_identical(nrow(df), 7L)
  expect_s3_class(df$date, "Date")
  expect_identical(df$date[1], as.Date("2024-01-01"))
  expect_type(df$tmax, "double")
  expect_identical(df$tmax[1], 8.3)
})

test_that("noaa_daily sends the documented query parameters", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  suppressMessages(noaa_daily(
    "USW00094728", "2024-01-01", "2024-01-07",
    datatypes = c("TMAX", "TMIN"), include_flags = TRUE,
    include_location = TRUE
  ))

  q <- query_of(rec$urls()[1])
  expect_identical(q$dataset, "daily-summaries")
  expect_identical(q$stations, "USW00094728")
  expect_identical(q$startDate, "2024-01-01")
  expect_identical(q$endDate, "2024-01-07")
  expect_identical(q$dataTypes, "TMAX,TMIN")
  expect_identical(q$includeAttributes, "true")
  expect_identical(q$includeStationLocation, "true")
  expect_identical(q$units, "metric")
})

test_that("noaa_monthly returns monthly dates", {
  local_noaa_mock()
  df <- suppressMessages(
    noaa_monthly("USW00094728", "2024-01-01", "2024-03-31")
  )
  expect_identical(nrow(df), 3L)
  expect_s3_class(df$date, "Date")
  expect_identical(
    df$date,
    as.Date(c("2024-01-01", "2024-02-01", "2024-03-01"))
  )
  expect_true(all(c("prcp", "tavg") %in% names(df)))
})

test_that("noaa_annual returns one row per year", {
  local_noaa_mock()
  df <- suppressMessages(
    noaa_annual("USW00094728", "2020-01-01", "2022-12-31")
  )
  expect_identical(nrow(df), 3L)
  expect_true(all(c("station", "date", "prcp", "tavg") %in% names(df)))
})

test_that("noaa_normals requests standard units and orders by station", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  df <- suppressMessages(noaa_normals("USW00094728"))

  q <- query_of(rec$urls()[1])
  expect_identical(q$dataset, "normals-monthly-1991-2020")
  expect_identical(q$units, "standard")
  expect_null(q$startDate)
  expect_identical(nrow(df), 12L)
  expect_true(all(c("mly_tmax_normal", "mly_tmin_normal") %in% names(df)))
})

test_that("noaa_normals warns that dates are ignored for monthly normals", {
  local_noaa_mock()
  expect_warning(
    suppressMessages(noaa_normals("USW00094728", start_date = "2020-01-01")),
    "ignored"
  )
})

test_that("noaa_get passes a bounding box and switches normals to standard", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  suppressMessages(noaa_get(
    "daily-summaries",
    station = "USW00094728",
    start_date = "2024-01-01", end_date = "2024-01-07",
    bbox = c(40, -75, 41, -73)
  ))
  suppressMessages(
    noaa_get("normals-monthly-1991-2020", station = "USW00094728")
  )

  urls <- rec$urls()
  expect_identical(query_of(urls[1])$boundingBox, "41,-75,40,-73")
  expect_identical(query_of(urls[2])$units, "standard")
})


# ---- cache ------------------------------------------------------------------

test_that("a second identical request is served from the cache", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  fetch <- function() {
    suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07"))
  }
  first <- fetch()
  second <- fetch()

  expect_length(rec$urls(), 1L)
  expect_identical(first, second)
})

test_that("refresh = TRUE and cache = FALSE both bypass the cache", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  args <- list("USW00094728", "2024-01-01", "2024-01-07")
  suppressMessages(do.call(noaa_daily, args))
  suppressMessages(do.call(noaa_daily, c(args, refresh = TRUE)))
  suppressMessages(do.call(noaa_daily, c(args, cache = FALSE)))

  expect_length(rec$urls(), 3L)
})

test_that("noaa_cache_info lists the cache and noaa_clear_cache empties it", {
  local_noaa_mock()
  suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07"))

  info <- noaa_cache_info()
  expect_named(info, c("file", "size_kb", "age_days"))
  expect_gte(nrow(info), 1L)

  suppressMessages(noaa_clear_cache())
  empty <- suppressMessages(noaa_cache_info())
  expect_identical(nrow(empty), 0L)
})

test_that("noaa_clear_cache reports when there is no cache directory", {
  local_noaa_mock()
  expect_message(noaa_clear_cache(), "No cache")
  expect_message(noaa_cache_info(), "No cache")
})


# ---- errors -----------------------------------------------------------------

test_that("an HTTP error from NCEI surfaces the API's own message", {
  local_noaa_mock(function(req) {
    mock_response('{"errorMessage":"Bad station"}',
      status = 400L,
      type = "application/json"
    )
  })
  expect_error(
    suppressMessages(noaa_daily("BAD", "2024-01-01", "2024-01-07")),
    "HTTP 400"
  )
})

test_that("an HTML error page is reported as such", {
  local_noaa_mock(function(req) {
    mock_response("<html>Oops</html>", type = "text/html")
  })
  expect_error(
    suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07")),
    "error page"
  )
})

test_that("an empty body is reported as no data", {
  local_noaa_mock(function(req) mock_response(""))
  expect_error(
    suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07")),
    "No data returned"
  )
})

test_that("a connection failure gives a clear error", {
  local_noaa_mock(function(req) stop("could not resolve host"))
  expect_error(
    suppressMessages(noaa_daily("USW00094728", "2024-01-01", "2024-01-07")),
    "Failed to connect"
  )
  expect_error(
    suppressMessages(noaa_stations(text = "park")),
    "station list"
  )
})

test_that("an HTTP error on a metadata file is reported", {
  local_noaa_mock(function(req) {
    mock_response("",
      status = 503L,
      type = "text/plain"
    )
  })
  expect_error(suppressMessages(noaa_coverage("USW00094728")), "HTTP 503")
})

test_that("a header-only response is returned but not cached", {
  local_noaa_mock(function(req) {
    mock_response('"STATION","NAME","DATE","TMAX"')
  })
  expect_warning(
    df <- suppressMessages(
      noaa_daily("USW00094728", "2030-01-01", "2030-01-07")
    ),
    "No data for station"
  )
  expect_identical(nrow(df), 0L)
  expect_length(list.files(getOption("readnoaa.cache_dir")), 0L)
})


# ---- stations and coverage ---------------------------------------------------

test_that("noaa_stations searches the station list by name", {
  local_noaa_mock()
  df <- suppressMessages(noaa_stations(text = "cntrl park"))
  expect_identical(df$station, "USW00094728")
  expect_identical(df$hcn_crn_flag, "HCN")
  expect_identical(df$wmo_id, "72506")
})

test_that("noaa_stations filters by bounding box, element and activity", {
  local_noaa_mock()
  ny <- suppressMessages(noaa_stations(bbox = c(40, -75, 41, -73)))
  expect_setequal(ny$station, c("USW00094728", "USW00014732", "USW00094789"))

  snow <- suppressMessages(noaa_stations(
    bbox = c(40, -75, 41, -73), datatypes = "SNOW", active_since = 2020
  ))
  expect_true(all(snow$station %in% ny$station))
  expect_lte(nrow(snow), nrow(ny))

  one <- suppressMessages(noaa_stations(bbox = c(40, -75, 41, -73), limit = 1))
  expect_identical(nrow(one), 1L)
})

test_that("the station list is cached after the first download", {
  rec <- recording_router()
  local_noaa_mock(rec$respond)
  suppressMessages(noaa_stations(text = "heathrow"))
  suppressMessages(noaa_stations(text = "sydney"))
  expect_length(rec$urls(), 1L)
})

test_that("noaa_nearby finds and ranks stations around a point", {
  local_noaa_mock()
  df <- suppressMessages(noaa_nearby(40.78, -73.97, radius_km = 20))
  expect_identical(df$station[1], "USW00094728")
  expect_false(is.unsorted(df$distance_km))
  expect_true(all(df$distance_km <= 20))

  tmax <- suppressMessages(noaa_nearby(40.78, -73.97,
    radius_km = 30,
    datatypes = "TMAX", limit = 2
  ))
  expect_lte(nrow(tmax), 2L)

  none <- suppressMessages(noaa_nearby(0, 0, radius_km = 5))
  expect_identical(nrow(none), 0L)
  expect_true("distance_km" %in% names(none))
})

test_that("noaa_coverage reports element records and flags unknown stations", {
  local_noaa_mock()
  cov <- suppressMessages(
    noaa_coverage("USW00094728", datatypes = c("tmax", "prcp"))
  )
  expect_identical(cov$element, c("PRCP", "TMAX"))
  expect_identical(cov$years, cov$last_year - cov$first_year + 1L)

  expect_warning(
    out <- suppressMessages(noaa_coverage(c("USW00094728", "NOPE0000000"))),
    "No inventory entry"
  )
  expect_true(all(out$station == "USW00094728"))
  expect_error(noaa_coverage(character()), "at least one station")
})


# ---- data types --------------------------------------------------------------

test_that("noaa_datatypes reads the inventory for daily datasets", {
  local_noaa_mock()
  all_time <- suppressMessages(noaa_datatypes("daily-summaries", "USW00094728"))
  expect_true(all(c("PRCP", "SNOW", "TMAX", "TMIN") %in% all_time))
  expect_false(is.unsorted(all_time))

  # TAVG ran 1998 to 2005 at Central Park, so a later window drops it.
  recent <- suppressMessages(noaa_datatypes(
    "daily-summaries", "USW00094728",
    start_date = "2020-01-01",
    end_date = "2024-12-31"
  ))
  expect_true("TAVG" %in% all_time)
  expect_false("TAVG" %in% recent)
})

test_that("noaa_datatypes falls back to a sample request", {
  local_noaa_mock()
  types <- suppressMessages(noaa_datatypes(
    "normals-monthly-1991-2020", "USW00094728",
    start_date = "2020-01-01", end_date = "2020-12-31"
  ))
  expect_identical(types, c("MLY-TMAX-NORMAL", "MLY-TMIN-NORMAL"))

  expect_warning(
    fallback <- suppressMessages(noaa_datatypes(
      "daily-summaries", "NOPE0000000",
      start_date = "2024-01-01", end_date = "2024-01-07"
    )),
    "No inventory entry"
  )
  expect_true("TMAX" %in% fallback)
})

test_that("noaa_datatypes warns when the sample request is empty", {
  local_noaa_mock(function(req) {
    mock_response('"STATION","NAME","DATE","TMAX"')
  })
  expect_warning(
    types <- suppressMessages(noaa_datatypes(
      "normals-monthly-1991-2020", "USW00094728"
    )),
    "No data returned"
  )
  expect_identical(types, character())
})


# ---- messages ----------------------------------------------------------------

test_that("readnoaa.quiet silences progress messages", {
  local_noaa_mock()
  expect_message(
    noaa_daily("USW00094728", "2024-01-01", "2024-01-07"),
    "Fetching daily summaries"
  )

  withr::local_options(readnoaa.quiet = TRUE)
  expect_silent(noaa_daily("USW00094728", "2024-01-01", "2024-01-07",
    refresh = TRUE
  ))
  expect_silent(noaa_stations(text = "heathrow"))
  expect_silent(noaa_coverage("USW00094728"))
  expect_silent(noaa_clear_cache())
  expect_silent(noaa_cache_info())
})

test_that("the deprecated element argument still works but warns", {
  local_noaa_mock()
  expect_warning(
    old <- suppressMessages(noaa_coverage("USW00094728", element = "TMAX")),
    "deprecated"
  )
  new <- suppressMessages(noaa_coverage("USW00094728", datatypes = "TMAX"))
  expect_identical(old, new)
  expect_warning(
    suppressMessages(noaa_stations(text = "cntrl", element = "TMAX")),
    "deprecated"
  )
  expect_warning(
    suppressMessages(noaa_nearby(40.78, -73.97, element = "TMAX")),
    "deprecated"
  )
})

test_that("active_since accepts years, dates and date strings alike", {
  expect_identical(validate_active_since(2020), 2020L)
  expect_identical(validate_active_since(2020L), 2020L)
  expect_identical(validate_active_since("2020"), 2020L)
  expect_identical(validate_active_since("2020-06"), 2020L)
  expect_identical(validate_active_since("2020-06-15"), 2020L)
  expect_identical(validate_active_since(as.Date("2020-06-15")), 2020L)
  expect_null(validate_active_since(NULL))

  expect_error(validate_active_since("June 2020"), "single year or date")
  expect_error(validate_active_since("2020-13-01"), "not a valid date")
  expect_error(validate_active_since(2020.5), "single year or date")
  expect_error(validate_active_since(c(2019, 2020)), "single year or date")
  expect_error(validate_active_since(NA), "single year or date")
  expect_error(validate_active_since(20), "single year or date")
})

test_that("a date string for active_since filters like the year", {
  local_noaa_mock()
  by_year <- suppressMessages(noaa_stations(
    bbox = c(40, -75, 41, -73), active_since = 2020
  ))
  by_date <- suppressMessages(noaa_stations(
    bbox = c(40, -75, 41, -73), active_since = "2020-01-01"
  ))
  expect_gt(nrow(by_year), 0L)
  expect_identical(by_date, by_year)
  expect_error(
    noaa_stations(bbox = c(40, -75, 41, -73), active_since = "last year"),
    "single year or date"
  )
})
