# Central Park, 1 and 4 January 2024, as NCEI publishes them.
gsod <- c(
  '"STATION","DATE","FRSHTT","GUST","MAX","PRCP","SLP","SNDP","STP","TEMP","VISIB","WDSP"',
  '"72505394728","2024-01-01","010000","999.9","  46.9"," 0.01","1016.1","999.9","011.1","  42.5","  9.8","  3.0"',
  '"72505394728","2024-01-04","000000"," 22.9","9999.9","99.99","9999.9","999.9","9999.9","  40.0","999.9","  6.0"'
)
get_gsod <- function(...) noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01", "2024-01-04", ...)

test_that("the summary of the day is metric, without missing codes", {
  log <- local_reply(gsod)
  x <- get_gsod(drop_empty = FALSE)
  # By hand: (42.5 - 32) * 5/9 = 5.8; 22.9 knots * 0.51444 = 11.8 m/s; 9.8 miles = 15.8 km.
  expect_identical(x$temp, c(5.8, 4.4))
  expect_identical(x$gust, c(NA, 11.8))
  expect_identical(x$prcp, c(0.25, NA))
  expect_identical(x$max, c(8.3, NA))
  expect_identical(x$visib, c(15.8, NA))
  expect_identical(x$slp, c(1016.1, NA))
  expect_true(all(is.na(x$sndp)))
  expect_identical(x$frshtt, c("010000", "000000"))
  # Asked for as published, because the service converts the missing codes too.
  expect_no_match(log$urls, "units=")
  x <- get_gsod(units = "standard")
  expect_identical(x$temp, c(42.5, 40))
  expect_identical(x$slp, c(30.01, NA))
})

test_that("station pressure has its thousands digit back", {
  # The last is a real 999.9, which only its count of observations shows.
  rows <- c('"STATION","DATE","STP","STP_ATTRIBUTES"', '"72505394728","2024-01-01","011.1","24"',
            '"72505394728","2024-01-02","832.0","24"', '"72505394728","2024-01-03","999.9"," 0"',
            '"72505394728","2024-01-04","999.9","14"')
  local_reply(rows)
  expect_identical(get_gsod(include_flags = TRUE)$stp, c(1011.1, 832, NA, 999.9))
  local_reply(sub(',"[^"]*"$', "", rows))
  expect_identical(get_gsod()$stp, c(1011.1, 832, NA, NA))
  expect_identical(get_gsod(units = "standard")$stp[1:2], c(29.86, 24.57))
})

test_that("hourly rain is in millimetres", {
  local_reply(c('"STATION","DATE","DlySum","HR01Val"', '"USC00087851","2012-01-18","31","-9999"'))
  get <- function(...) noaa_get("coop-hourly-precipitation", "USC00087851", "2012-01-18", "2012-01-18", drop_empty = FALSE, ...)
  # 31 hundredths of an inch
  expect_identical(get()$dlysum, 7.87)
  expect_identical(get(units = "standard")$dlysum, 0.31)
  expect_identical(get()$hr01val, NA_character_)
})

test_that("letters in the local climatological data are read as NCEI documents them", {
  local_reply(c(
    '"STATION","DATE","SOURCE","HourlyPrecipitation","HourlyVisibility","HourlyWindDirection","HourlySkyConditions","DailySnowfall"',
    '"72505394728","2024-01-01T00:51:00","7","T","2.82V","VRB","OVC:08 50","T"',
    '"72505394728","2024-01-01T01:51:00","O","0.25","16.09","040","CLR:00","9.9s"',
    '"72505394728","2024-01-01T02:51:00","7","","M","VRB","CLR:00",""'
  ))
  withr::local_options(readnoaa.quiet = FALSE)
  for (dataset in c("local-climatological-data", "local-climatological-data-v2")) {
  get <- function(...) noaa_get(dataset, "72505394728", "2024-01-01", "2024-01-01", ...)
  # What is lost is counted. What is documented as missing is not.
  expect_message(expect_warning(x <- get(), 'hourlywinddirection: 2 \\("VRB"\\)'), "local standard time")
  expect_identical(x$hourlyprecipitation, c(0, 0.25, NA))
  expect_identical(x$dailysnowfall, c(0, 9.9, NA))
  expect_identical(x$hourlyvisibility, c(2.82, 16.09, NA))
  expect_identical(x$hourlywinddirection, c(NA, 40, NA))
  expect_identical(x$hourlyskyconditions[1], "OVC:08 50")
  expect_identical(x$date[1], as.POSIXct("2024-01-01 00:51", tz = "UTC"))
  }
})

test_that("a station that version 2 of the local data does not have is named", {
  # NOAA's answer for Heathrow on 29 December 2026: status 200, text/csv, and nothing in it
  local_reply("")
  get <- function(...) noaa_get("local-climatological-data-v2", "UKM00003772", "2026-06-01", "2026-06-02", ...)
  expect_warning(x <- get(), "No data for station \"UKM00003772\".*mostly for stations in the United States")
  expect_identical(dim(x), c(0L, 3L))
  expect_identical(names(x), c("station", "name", "date"))
  expect_warning(x <- get(datatypes = "HourlyDryBulbTemperature"), "No data for station")
  expect_identical(nrow(x), 0L)
  expect_warning(x <- noaa_datatypes("local-climatological-data-v2", "UKM00003772"), "Nothing found")
  expect_identical(x, character())
  expect_length(list.files(getOption("readnoaa.cache_dir")), 0L)
  # An empty web page is still a fault, and so is an empty reply for the other datasets,
  # which send the names of the columns
  expect_error(noaa_get("local-climatological-data", "72505394728", "2024-01-01", "2024-01-02"), "something else in place of the data")
  local_reply("", type = "text/html")
  expect_error(get(), "something else in place of the data")
})

test_that("waves and swell are in metres or feet, not in NOAA's half metres", {
  local_reply(c("STATION,DATE,WAVE_HGT,SWELL_HGT,WAVE_DIR,WIND_SPEED",
                "4400013,2024-01-10T00:20:00,4,,18,12.0", "4400013,2024-01-10T04:20:00,6,,,12.0"))
  get <- function(...) noaa_get("global-marine", bbox = c(42, -71, 43, -70), start_date = "2024-01-10", end_date = "2024-01-10", drop_empty = FALSE, ...)
  # NOAA's own file for this buoy has 1.91 and 3.25 metres
  expect_identical(get()$wave_hgt, c(2, 3))
  expect_identical(get(units = "standard")$wave_hgt, c(6.6, 9.8))
  expect_true(all(is.na(get()$swell_hgt)))
  expect_identical(get()$wave_dir, c(18, NA))
})

test_that("identifiers and flags stay text", {
  local_reply(c("STATION,DATE,TRIM_FLAG,AIR_TEMP", "03772099999,2010-01-01T00:00:00,111111,13.6"))
  x <- noaa_get("global-marine", bbox = c(30, -80, 40, -70), start_date = "2010-01-01", end_date = "2010-01-01")
  expect_identical(x$station, "03772099999")
  expect_identical(x$trim_flag, "111111")
  expect_identical(x$air_temp, 13.6)
})

test_that("an area is sent as north, west, south, east", {
  log <- local_reply(c('"STATION","DATE","LATITUDE"', '"A","2024-01-01T00:00:00","35"'))
  for (box in list(c(30, -80, 40, -70), c(10, 170, 20, 190))) {
    noaa_get("global-marine", bbox = box, start_date = "2024-01-01", end_date = "2024-01-01")
  }
  expect_match(log$urls[1], "boundingBox=40,-80,30,-70")
  expect_match(log$urls[2], "boundingBox=20,170,10,-170")
})

test_that("codes in mixed case are sent as given", {
  log <- local_reply(c('"STATION","DATE","HourlyDryBulbTemperature"', '"72505394728","2024-01-01T00:51:00","5.6"'))
  for (dataset in c("local-climatological-data", "local-climatological-data-v2")) {
    noaa_get(dataset, "72505394728", "2024-01-01", "2024-01-01", "HourlyDryBulbTemperature")
  }
  expect_match(log$urls, "dataTypes=HourlyDryBulbTemperature")
})

test_that("NOAA's own explanation of a bad request is shown", {
  local_reply('{"errorMessage":"An error occurred","errors":[{"field":"dataset","message":"Unsupported {dataset}."}]}',
              status = 400L, type = "application/json")
  expect_error(noaa_get("does-not-exist", NY, "2024-01-01", "2024-01-02"), "dataset: Unsupported \\{dataset\\}")
})

test_that("every dataset in the list needs what it says", {
  x <- noaa_datasets()
  expect_identical(dim(x), c(13L, 4L))
  expect_true(all(x$requires %in% c("", "dates", "bbox")))
})

test_that("data types come from the inventory, or from a sample", {
  local_noaa()
  expect_identical(noaa_datatypes("daily-summaries", "ASN00066062"), c("PRCP", "TMAX", "TMIN"))
  expect_warning(none <- noaa_datatypes("daily-summaries", "ASN00066062", start_date = "2024-01-01"), "Nothing found")
  expect_identical(none, character())
  expect_identical(noaa_datatypes("global-summary-of-the-month", NY), c("PRCP", "TAVG"))
  # NOAA stopped updating three datasets in August 2025: the sample is from before.
  log <- local_reply(c('"STATION","DATE","TMP"', '"72505394728","2025-08-20T00:51:00","+0200,5"'))
  expect_identical(noaa_datatypes("global-hourly", "72505394728"), "TMP")
  expect_match(log$urls, "startDate=2025-07-21&endDate=2025-08-20")
  local_noaa()
  # In the spelling that the service accepts
  expect_identical(noaa_datatypes("normals-monthly-1991-2020", NY), c("MLY-TMAX-NORMAL", "MLY-TMIN-NORMAL"))
})

test_that("monthly, daily and hourly normals are never asked for across a New Year", {
  # NOAA answers a range that runs past 31 December with no rows
  for (dataset in paste0("normals-", c("monthly", "daily", "hourly"), "-1991-2020")) {
    log <- local_reply(c('"STATION","DATE","DLY-TMAX-NORMAL"', '"USW00094728","01-01","39.7"'))
    expect_identical(noaa_datatypes(dataset, NY), "DLY-TMAX-NORMAL")
    noaa_datatypes(dataset, NY, end_date = "2026-01-09")
    noaa_datatypes(dataset, NY, start_date = "2025-12-20")
    asked <- sub(".*startDate=([0-9-]+)&endDate=([0-9-]+).*", "\\1 to \\2", log$urls)
    expect_identical(unique(asked), c("2020-01-01 to 2020-12-31", "2026-01-01 to 2026-01-09", "2025-12-20 to 2025-12-31"))
    expect_error(noaa_datatypes(dataset, NY, "2025-12-20", "2026-01-09"), "must be in the same year")
  }
})
