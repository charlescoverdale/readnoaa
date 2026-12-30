# NOAA's websites themselves: do the addresses, columns and figures still hold?
# Run with LIVE_CHECKS=true. GitHub does so every week.

live <- function(.env = parent.frame()) {
  skip_if(Sys.getenv("LIVE_CHECKS") != "true", "LIVE_CHECKS is not true")
  withr::local_options(readnoaa.cache_dir = withr::local_tempdir(.local_envir = .env),
                       readnoaa.quiet = TRUE, .local_envir = .env)
}
days_ago <- function(n) format(Sys.Date() - n)

test_that("daily weather", {
  live()
  x <- noaa_daily(NY, "2024-01-01", "2024-01-07", c("TMAX", "PRCP"), include_flags = TRUE)
  expect_identical(x$tmax[1:2], c(8.3, 5.6))
  expect_true("tmax_attributes" %in% names(x))
  x <- noaa_daily(NY, days_ago(60), days_ago(0), "TMAX")
  expect_gt(max(x$date), Sys.Date() - 30)
})

test_that("monthly and annual weather", {
  live()
  # Rounded, because NOAA works the summaries out again from time to time.
  expect_equal(noaa_monthly(NY, "2024-01", "2024-01", "PRCP")$prcp, 134.1, tolerance = 0.02)
  # The service sends a tenth of this one if it is asked for units.
  wet <- noaa_daily(NY, "2024-07-01", "2024-07-31", "AWBT")$awbt
  expect_equal(noaa_monthly(NY, "2024-07", "2024-07", "AWBT")$awbt, mean(wet), tolerance = 0.005)
  expect_gt(max(noaa_monthly(NY, days_ago(300), days_ago(0), "TMAX")$date), Sys.Date() - 120)
  x <- noaa_annual(NY, "2020-01-01", format(Sys.Date()), "TAVG")
  expect_equal(x$tavg[1], 14.1, tolerance = 0.02)
  expect_gt(max(x$date), Sys.Date() - 2.5 * 365)
})

test_that("normals", {
  live()
  # Central Park in January: 33.7 F and 3.64 inches
  x <- noaa_normals(NY, datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
  expect_identical(x$month, 1:12)
  expect_identical(c(x$mly_tavg_normal[1], x$mly_prcp_normal[1]), c(33.7, 3.64))
  # The service leaves some out unless they are named.
  expect_identical(noaa_normals(NY)$mly_tavg_normal, x$mly_tavg_normal)
  expect_identical(noaa_normals(NY, "annual")$ann_tmax_avgnds_grth032, 352.1)
  # Leap days have no median snowfall: the code -9999 must not be left in.
  x <- noaa_normals("USW00094789", "daily")
  expect_identical(nrow(x), 366L)
  expect_gt(min(vapply(x[vapply(x, is.numeric, NA)], min, 0, na.rm = TRUE)), -500)
  expect_identical(nrow(noaa_normals(NY, "annual")), 1L)
  # Kennedy airport at midnight on 1 January: 34.4 F and 1018.2 hectopascals
  x <- noaa_normals("USW00094789", "hourly", start_date = "2020-01-01", end_date = "2020-01-01")
  expect_identical(nrow(x), 24L)
  expect_identical(c(x$hly_temp_normal[1], x$hly_pres_normal[1]), c(34.4, 1018.2))
})

test_that("the summary of the day agrees with the daily weather", {
  live()
  # NCEI has not updated this dataset since August 2025, so no check of the latest day.
  a <- noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01", "2024-01-10", c("MAX", "STP"))
  b <- noaa_daily(NY, "2024-01-01", "2024-01-10", "TMAX")
  expect_lt(median(abs(a$max - b$tmax)), 1)
  expect_true(all(a$stp > 900))
})

test_that("hourly datasets", {
  live()
  x <- suppressWarnings(noaa_get("local-climatological-data", "72505394728", "2024-01-01", "2024-01-02"))
  expect_true(is.numeric(x$hourlydrybulbtemperature))
  last_month <- Sys.Date() - 40
  x <- suppressWarnings(noaa_get("local-climatological-data-v2", NY, last_month, last_month + 1))
  expect_true(is.numeric(x$hourlydrybulbtemperature))
  # Heathrow is not in it, and the service answers with an empty file
  expect_warning(x <- noaa_get("local-climatological-data-v2", "UKM00003772", last_month, last_month + 1), "No data for station")
  expect_identical(nrow(x), 0L)
  # Snow is in millimetres and wind in metres per second, as in the daily data
  x <- suppressWarnings(noaa_get("local-climatological-data-v2", NY, "2026-01-25", "2026-01-31"))
  expect_equal(max(x$dailysnowfall, na.rm = TRUE), max(noaa_daily(NY, "2026-01-25", "2026-01-31")$snow, na.rm = TRUE))
  expect_equal(max(x$monthlyaveragewindspeed, na.rm = TRUE), noaa_monthly(NY, "2026-01", "2026-01")$awnd)
  x <- noaa_get("global-hourly", "72505394728", "2024-01-01", "2024-01-02")
  expect_match(x$tmp[1], "^[+-][0-9]{4},")
  x <- noaa_get("coop-hourly-precipitation", "USC00087851", "2012-01-18", "2012-01-18")
  expect_identical(x$dlysum, 7.87)
  x <- suppressWarnings(noaa_get("global-marine", bbox = c(10, 170, 20, -170),
                                 start_date = "2010-01-01", end_date = "2010-01-02"))
  expect_gt(nrow(x), 100)
  # A buoy off Boston, whose own file has waves of 1.91 metres at this time
  x <- suppressWarnings(noaa_get("global-marine", bbox = c(42.2, -70.8, 42.5, -70.5),
                                 start_date = "2024-01-10", end_date = "2024-01-10"))
  expect_identical(x$wave_hgt[x$station == "4400013" & format(x$date, "%H:%M") == "00:20"], 2)
})

test_that("weather stations", {
  live()
  x <- noaa_nearby(40.7789, -73.9692, 30, datatypes = "TMAX", active_since = as.integer(format(Sys.Date(), "%Y")) - 1)
  expect_identical(x$station[1], NY)
  expect_gt(nrow(noaa_stations(limit = Inf)), 125000)
  expect_identical(noaa_coverage(NY, "TMAX")$first_year, 1869L)
  expect_true(all(c("PRCP", "TMAX") %in% noaa_datatypes("daily-summaries", NY)))
  expect_true("TAVG" %in% noaa_datatypes("global-summary-of-the-year", NY))
})

test_that("tides", {
  live()
  x <- noaa_tides(SF, "2025-01-01", "2025-01-02")
  expect_equal(x$prediction[1:2], c(-0.35, 1.457), tolerance = 0.01)
  expect_identical(nrow(noaa_tides(SF, days_ago(-365), days_ago(-365), "h")), 24L)
  expect_gt(nrow(noaa_tides(SF, "2010-01-01", "2021-12-31")), 16000)
  x <- noaa_water_level(SF, "2025-01-01", "2025-01-01")
  expect_identical(x$water_level[1], 0.035)
  expect_identical(noaa_water_level(SF, "2020-01", "2020-01", "monthly", "MSL")$msl, 0.017)
  x <- noaa_water_level(SF, days_ago(3), days_ago(0), "6")
  expect_gt(as.Date(max(x$datetime)), Sys.Date() - 3)
  x <- noaa_water_temperature("9454240", "2025-11-12", "2025-11-12")
  expect_identical(x$water_temperature[1:2], c(9.4, 9.6))
  expect_error(noaa_water_level("9087023", "2024-01-01", "2024-01-01"), "IGLD")
  expect_error(noaa_tides("8674638", "2024-01-01", "2024-01-01", "h"), "Subordinate")
})

test_that("tide stations", {
  live()
  expect_gt(nrow(noaa_tide_stations()), 250)
  x <- noaa_tide_stations("tidepredictions")
  expect_gt(nrow(x), 3000)
  expect_false(anyNA(x$prediction_type))
  expect_gt(nrow(noaa_tide_stations("watertemp")), 150)
})
