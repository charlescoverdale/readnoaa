test_that("stations are found by name, area and record", {
  log <- local_noaa()
  x <- noaa_stations(text = "heathrow")
  expect_identical(x$station, "UKM00003772")
  expect_identical(c(x$latitude, x$longitude, x$elevation), c(51.478, -0.461, 25.3))
  expect_identical(noaa_stations(text = "^NY CITY", regex = TRUE)$station, NY)
  new_york <- c(40, -75, 41, -73)
  expect_identical(noaa_stations(new_york)$station, c("USW00014732", NY, "USW00094789"))
  # Sydney has no average temperature (TAVG), and New York's ends in 2005.
  expect_false("ASN00066062" %in% noaa_stations(datatypes = c("TMAX", "TAVG"))$station)
  expect_identical(noaa_stations(datatypes = c("tmax", "tavg"), active_since = 2020)$station, "UKM00003772")
  expect_false("ASN00066062" %in% noaa_stations(active_since = 2024)$station)
  expect_identical(noaa_stations(active_since = "2024-06-01"), noaa_stations(active_since = as.Date("2024-06-01")))
  expect_identical(nrow(noaa_stations(text = "nowhere")), 0L)
  # Each of NOAA's two files was downloaded once.
  expect_length(log$urls, 2L)
})

test_that("a message says if there are more stations than shown", {
  local_noaa()
  withr::local_options(readnoaa.quiet = FALSE)
  suppressMessages(noaa_stations())
  expect_message(x <- noaa_stations(limit = 2), "first 2 of 5")
  expect_identical(nrow(x), 2L)
  expect_no_message(noaa_stations(limit = Inf))
})

test_that("the nearest stations come first", {
  local_noaa()
  x <- noaa_nearby(40.7789, -73.9692, 30)
  expect_identical(x$station, c(NY, "USW00014732", "USW00094789"))
  # Central Park to LaGuardia, by the spherical law of cosines
  r <- pi / 180
  d <- 6371 * acos(sin(40.7789 * r) * sin(40.7794 * r) +
                     cos(40.7789 * r) * cos(40.7794 * r) * cos((73.9692 - 73.8803) * r))
  expect_equal(x$distance_km[1:2], c(0, d), tolerance = 1e-6)
  none <- noaa_nearby(0, 0, 10)
  expect_identical(nrow(none), 0L)
  expect_identical(names(none), names(x))
})

test_that("searches work across the 180 degree line and near the poles", {
  local_reply(c("FJM00091652 -16.6900 -179.8770    3.0    VANUA BALAVU",
                "FJM00091659 -17.7430  178.4500    6.0    SUVA",
                "USW00094728  40.7789  -73.9692 -999.9 NY CENTRAL PARK",
                "XXM00000001  85.0000   60.0000    0.0    ICE STATION"), type = "text/plain")
  fiji <- c("FJM00091652", "FJM00091659")
  expect_setequal(noaa_nearby(-17, 179.9, 300)$station, fiji)
  expect_equal(noaa_nearby(-17, 179.9, 300)$distance_km, noaa_nearby(-17, -180.1 + 360, 300)$distance_km)
  expect_setequal(noaa_stations(bbox = c(-20, 177, -15, -178))$station, fiji)
  expect_setequal(noaa_stations(bbox = c(-20, 177, -15, 182))$station, fiji)
  expect_identical(nrow(noaa_stations(bbox = c(-90, -180, 90, 180))), 4L)
  expect_identical(noaa_nearby(85, 0, 560)$station, "XXM00000001")
  # -999.9 is a missing height.
  expect_identical(noaa_nearby(40.78, 286.03, 25)$elevation, NA_real_)
})

test_that("coverage gives the years, and names unknown stations", {
  local_noaa()
  expect_warning(x <- noaa_coverage(c("ASN00066062", "NOPE"), c("tmax", "PRCP")), "NOPE")
  expect_identical(x, data.frame(station = "ASN00066062", element = c("PRCP", "TMAX"),
                                 first_year = c(1858L, 1859L), last_year = 2020L, years = c(163L, 162L)))
})

test_that("the old name of `datatypes` still works", {
  local_noaa()
  expect_warning(x <- noaa_coverage("ASN00066062", element = "TMAX"), "now called")
  expect_identical(x$element, "TMAX")
})
