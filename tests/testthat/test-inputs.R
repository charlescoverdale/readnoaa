# Every message must name the argument, and nothing may be downloaded.
refused <- function(expr, message) {
  log <- local_noaa()
  expect_error(expr, message)
  expect_length(log$urls, 0L)
}

test_that("stations, codes and dates are checked", {
  for (f in list(noaa_daily, noaa_monthly, noaa_annual)) {
    refused(f(NULL, "2024-01-01", "2024-01-02"), "`station` must be")
    refused(f(c(NY, NA), "2024-01-01", "2024-01-02"), "`station` must be")
    refused(f(NY, "2024-02-30", "2024-03-02"), "`start_date` must be")
    refused(f(NY, "2024-01-01", "31/01/2024"), "`end_date` must be")
    refused(f(NY, 2024, "2024-01-01"), "`start_date` must be")
    refused(f(NY, "2024-03", "2024-01"), "must not be after `end_date` \\(2024-01-31\\)")
    refused(f(NY, "2024-01-01", "2024-01-02", datatypes = 5), "`datatypes` must be")
    refused(f(NY, "2024-01-01", "2024-01-02", units = "celsius"), "`units` must be one of")
    refused(f(NY, "2024-01-01", "2024-01-02", include_flags = "yes"), "`include_flags` must be")
  }
  refused(noaa_normals(""), "`station` must be")
  refused(noaa_normals(NY, "weekly"), "`period` must be one of")
  refused(noaa_get(1), "`dataset` must be")
  refused(noaa_get("global-marine", bbox = c(40, -80, 30, -70)), "`bbox` must be four numbers.*south, west, north, east")
  refused(noaa_datatypes("daily-summaries", c("A", "B")), "`station` must be a single")
})

test_that("searches are checked", {
  refused(noaa_stations(bbox = 1:3), "`bbox` must be")
  refused(noaa_stations(text = 5), "`text` must be")
  refused(noaa_stations(limit = "all"), "`limit` must be")
  refused(noaa_stations(active_since = "recent"), "`active_since` must be")
  refused(noaa_stations(regex = NA), "`regex` must be")
  refused(noaa_nearby(c(40, 41), -74), "`lat` must be a single number from -90 to 90")
  refused(noaa_nearby(40, 500), "`lon` must be")
  refused(noaa_nearby(40, -74, radius_km = -1), "`radius_km` must be a single number, 0 or more")
  refused(noaa_coverage(character()), "`station` must be")
  refused(noaa_tide_stations("tides"), "`type` must be one of")
  refused(noaa_tide_stations(lat = 40), "`lon` must be")
  refused(noaa_tide_stations(state = 6), "`state` must be")
  local_noaa()
  expect_error(noaa_stations(text = "(", regex = TRUE), "`text` is not a valid regular expression")
})

test_that("tide requests are checked", {
  for (f in list(noaa_tides, noaa_water_level, noaa_water_temperature)) {
    refused(f("San Francisco", "2025-01-01", "2025-01-02"), "`station` must be an ID of seven digits")
    refused(f(SF, "2025-01-01", "2025-13-01"), "`end_date` must be")
    refused(f(SF, "2025-01-01", "2025-01-02", interval = "daily"), "`interval` must be one of")
    refused(f(SF, "2025-01-01", "2025-01-02", units = "feet"), "`units` must be one of")
    refused(f(SF, "2025-01-01", "2025-01-02", tz = "Mars/Base"), "`tz` must be")
  }
  refused(noaa_tides(SF, "2025-01-01", "2025-01-02", datum = NULL), "`datum` must be")
})

test_that("dates may be text, months or Date, and units in any case", {
  log <- local_noaa()
  noaa_daily(NY, as.Date("2024-01-01"), "2024-01", units = "Metric")
  expect_match(log$urls, "units=metric.*startDate=2024-01-01&endDate=2024-01-31")
  # A time counts as the day it shows, wherever it is.
  late <- as.POSIXct("2024-01-31 23:30", tz = "America/New_York")
  noaa_daily(NY, as.POSIXct("2024-01-01 00:30", tz = "Europe/Paris"), late, "TMAX")
  expect_match(log$urls[2], "startDate=2024-01-01&endDate=2024-01-31")
})
