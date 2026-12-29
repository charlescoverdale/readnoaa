test_that("tide predictions have a time, a height and a type", {
  log <- local_noaa()
  x <- noaa_tides(SF, "2025-01-01", "2025-01-02")
  expect_named(x, c("station", "datetime", "prediction", "type"))
  expect_identical(x$datetime[1], as.POSIXct("2025-01-01 01:55", tz = "UTC"))
  expect_identical(x$prediction[1:2], c(-0.35, 1.457))
  expect_identical(x$type[1:2], c("L", "H"))
  expect_identical(attributes(x)[c("datum", "units")], list(datum = "MLLW", units = "metric"))
  expect_match(log$urls, "begin_date=20250101&end_date=20250102&units=metric&time_zone=gmt")

  la <- noaa_tides(9414290, "2025-01-01", "2025-01-02", tz = "America/Los_Angeles")
  expect_identical(format(la$datetime[1], "%H:%M"), "17:55")
  expect_equal(as.numeric(la$datetime), as.numeric(x$datetime))
})

test_that("each interval and unit is asked for in NOAA's words", {
  log <- local_noaa()
  noaa_tides(SF, "2025-01-01", "2025-01-02", 6, units = "standard")
  expect_match(log$urls[1], "units=english")
  expect_no_match(log$urls[1], "interval")
  expect_named(noaa_water_level(SF, "2025-01-01", "2025-01-01"),
               c("station", "datetime", "water_level", "sigma", "o_or_i", "l"))
  x <- noaa_water_level(SF, "2025-01-01", "2025-01-01", "6")
  expect_identical(x$quality[1], "v")
  expect_named(x, c("station", "datetime", "water_level", "sigma", "o_or_i", "f", "r", "l", "quality"))
  x <- noaa_water_level(SF, "2020-01", "2020-03", "monthly", datum = "msl")
  expect_identical(x$date, as.Date(c("2020-01-01", "2020-02-01", "2020-03-01")))
  expect_identical(x$msl, c(0.017, 0.013, 0.049))
  expect_identical(x$inferred, c(FALSE, FALSE, FALSE))
  expect_identical(attr(x, "datum"), "MSL")
  expect_match(log$urls[4], "begin_date=20200101&end_date=20200331")
  x <- noaa_water_temperature("9454240", "2025-11-12", "2025-11-12")
  expect_identical(x$water_temperature, c(9.4, 9.6, NA, 9.4))
  expect_identical(x$x, c(0, 0, 1, 0))
  expect_no_match(log$urls[5], "datum")
})

test_that("long periods are split at NOAA's limits, without gaps or repeats", {
  log <- local_noaa()
  noaa_water_temperature(SF, "2025-01-01", "2025-03-15", "6")
  expect_match(log$urls[1], "begin_date=20250101&end_date=20250131")
  expect_match(log$urls[2], "begin_date=20250201&end_date=20250303")
  expect_match(log$urls[3], "begin_date=20250304&end_date=20250315")
  # NOAA's server gives up on more than about nine years of high and low tides.
  noaa_tides(SF, "2020-01-01", "2022-12-31")
  expect_match(log$urls[4], "begin_date=20200101&end_date=20211230")
  expect_match(log$urls[5], "begin_date=20211231&end_date=20221231")
  # 2024 had 366 days.
  x <- noaa_water_level(SF, "2024-01-01", "2024-12-31")
  expect_match(log$urls[7], "begin_date=20241231&end_date=20241231")
  expect_false(anyDuplicated(x$datetime) > 0)
})

test_that("any mark but 0 means that a monthly level was inferred", {
  # San Francisco, October and November 1962, above the station's zero
  local_reply(c("Year, Month, MSL, Inferred ", "1962,10,2.798,0", "1962,11,2.697,11", "1962,12,2.7,1"))
  x <- noaa_water_level(SF, "1962-10", "1962-12", "monthly", datum = "STND")
  expect_identical(x$inferred, c(FALSE, TRUE, TRUE))
})

test_that("no data is an error, and a gap is a warning", {
  local_reply(fixture("coops_nodata.csv"))
  expect_error(noaa_water_level(SF, "1700-01-01", "1700-01-02"), "NOAA has no water levels")
  local_noaa(function(req) {
    respond(fixture(if (grepl("begin_date=2023", req$url)) "coops_nodata.csv" else "coops_hourly.csv"))
  })
  expect_warning(x <- noaa_water_level(SF, "2023-01-01", "2024-02-01"), "from 2023-01-01 to 2023-12-31")
  expect_identical(nrow(x), 5L)
})

test_that("NOAA's reasons are shown, with what to do", {
  local_reply('{"error": {"message":" The station is not a valid station or there is system error."}}', 400L, "application/json")
  expect_error(noaa_tides("0000000", "2025-01-01", "2025-01-02"), "not a valid station.*noaa_tide_stations")
  local_reply("\n The supported Datum values are: MHHW, MHW, MTL, MSL, MLW, MLLW\n", 400L)
  expect_error(noaa_water_level(SF, "2025-01-01", "2025-01-02", datum = "FOO"), "one of those listed")
  local_reply("There is no MLLW for the station: 9087023", 400L, "application/json")
  expect_error(noaa_water_level("9087023", "2025-01-01", "2025-01-02"), "IGLD")
  local_reply("Date Time, Prediction\nNo Predictions data was found. Please make sure the Datum input is valid.")
  expect_error(noaa_tides("8674638", "2025-01-01", "2025-01-02", "h"), "Subordinate")
})

test_that("a reply that has changed is refused", {
  local_reply("Date Time, Height\n2025-01-01 00:00,1.2")
  expect_error(noaa_water_level(SF, "2025-01-01", "2025-01-02"), "something else in place of the data")
  local_reply("Date Time, Water Level\n01/01/2025,1.2")
  expect_error(noaa_water_level(SF, "2025-01-01", "2025-01-02"), "how it writes times")
  local_reply("Date Time, Water Level\n2025-01-01 00:00,high")
  expect_warning(noaa_water_level(SF, "2025-01-01", "2025-01-02"), 'water_level: 1 \\("high"\\)')
  local_reply(sub('"tidal"', '"has_tide"', fixture("coops_stations_waterlevels.json")), type = "application/json")
  expect_error(noaa_tide_stations(), "something else in place of the data")
})

test_that("tide stations are found by state, name and place", {
  local_noaa()
  x <- noaa_tide_stations()
  expect_identical(x$station, c("8665530", "9063020", SF))
  expect_identical(x$tidal, c(TRUE, FALSE, TRUE))
  expect_identical(noaa_tide_stations(state = "ca")$station, SF)
  expect_identical(noaa_tide_stations(text = "charles")$station, "8665530")
  expect_identical(noaa_tide_stations(bbox = c(30, -85, 35, -75))$station, "8665530")
  expect_identical(nrow(noaa_tide_stations(state = "TX")), 0L)
  expect_identical(noaa_tide_stations("watertemp", state = "AK")$name, c("Cordova", "Valdez"))
  x <- noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29, radius_km = 100)
  expect_identical(x$station, c("8674638", "8670870"))
  expect_identical(x$prediction_type, c("subordinate", "harmonic"))
  expect_identical(x$reference_station, c("8670870", NA))
})

test_that("JSON values are read with their escapes and nulls", {
  json <- '[{"id":"1","name":"A \\"q\\" \\u00e9 b\\/c","lat":1.5},{"id":"2","name":null,"lat":-2}]'
  expect_identical(json_values(json, "name"), c("A \"q\" \u00e9 b/c", NA))
  expect_identical(json_values(json, "lat"), c("1.5", "-2"))
})
