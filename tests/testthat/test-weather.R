test_that("daily weather has one row per day, with numbers as NOAA publishes them", {
  log <- local_noaa()
  x <- noaa_daily(NY, "2024-01-01", "2024-01-07", c("PRCP", "TMAX", "TMIN"))
  expect_identical(x$date[1:2], as.Date(c("2024-01-01", "2024-01-02")))
  expect_identical(x$tmax[1:2], c(8.3, 5.6))
  expect_identical(x$station[1], NY)
  expect_match(log$urls, "dataset=daily-summaries")
  expect_match(log$urls, "startDate=2024-01-01&endDate=2024-01-07&dataTypes=PRCP,TMAX,TMIN")
  expect_match(log$urls, "units=metric")
})

test_that("monthly and annual dates are the first day", {
  local_noaa()
  expect_identical(noaa_monthly(NY, "2024-01", "2024-03")$date, as.Date(c("2024-01-01", "2024-02-01", "2024-03-01")))
  # Central Park's rain in 2020 and its average temperature, from the annual summary.
  x <- noaa_annual(NY, "2020-01-01", "2022-12-31")
  expect_identical(x$date[1], as.Date("2020-01-01"))
  expect_identical(c(x$prcp[1], x$tavg[1]), c(1152.8, 14.1))
})

test_that("the wet-bulb temperature of a month is the one NOAA publishes", {
  # Real replies for July and August 2024. Asked for units, the service sends a tenth of
  # the wet bulb.
  reply <- function(req) {
    q <- httr2::url_parse(req$url)$query
    wet <- if (is.null(q$units)) c("21.15", "19.32") else if (q$units == "metric") c("2.1", "1.9") else c("35.8", "35.5")
    dew <- if (is.null(q$units)) c("18.35", "16.61") else if (q$units == "metric") c("18.4", "16.6") else c("65.0", "61.9")
    if (identical(q$dataTypes, "ADPT")) return(respond(c("STATION,DATE,ADPT", sprintf("%s,2024-0%d,%s", NY, 7:8, dew))))
    respond(c("STATION,DATE,ADPT,AWBT", sprintf("%s,2024-0%d,%s,%s", NY, 7:8, dew, wet)))
  }
  log <- local_noaa(reply)
  x <- noaa_monthly(NY, "2024-07", "2024-08")
  expect_identical(x$awbt, c(21.15, 19.32))
  expect_identical(x$adpt, c(18.4, 16.6))
  expect_true(all(x$awbt > x$adpt))
  expect_match(log$urls[2], "dataTypes=AWBT")
  expect_no_match(log$urls[2], "units=")
  expect_equal(noaa_monthly(NY, "2024-07", "2024-08", "AWBT", units = "standard")$awbt, c(70.1, 66.8))
  expect_identical(noaa_get("global-summary-of-the-month", NY, "2024-07", "2024-08", "AWBT")$awbt, x$awbt)
  # Nothing more is asked for if the wet bulb is not wanted.
  before <- length(log$urls)
  noaa_monthly(NY, "2024-07", "2024-08", "ADPT")
  expect_length(log$urls, before + 1L)
})

test_that("a station without a wet bulb takes one request", {
  log <- local_noaa(function(req) respond(c("STATION,DATE,AWBT,TAVG", "A,2024-07,,20.1", "A,2024-08,,19.4")))
  x <- noaa_monthly("A", "2024-07", "2024-08")
  expect_true(all(is.na(x$awbt)))
  expect_identical(x$tavg, c(20.1, 19.4))
  expect_length(log$urls, 1L)
})

test_that("a month without a published wet bulb is NA, and rows are matched by station and month", {
  local_noaa(function(req) {
    if (is.null(httr2::url_parse(req$url)$query$units)) {
      respond(c("STATION,DATE,AWBT", "B,2024-07,10.04", "A,2024-08,", "A,2024-07,20.06"))
    } else {
      respond(c("STATION,DATE,AWBT", "A,2024-07,2.0", "A,2024-08,1.0", "A,2024-09,1.0", "B,2024-07,1.0"))
    }
  })
  expect_equal(noaa_monthly(c("A", "B"), "2024-07", "2024-09")$awbt, c(20.06, NA, NA, 10.04))
})

test_that("a month as the end of a period means its last day", {
  log <- local_noaa()
  noaa_daily(NY, "2024-01", "2024-02")
  noaa_monthly(NY, "2023-01", "2023-12")
  expect_match(log$urls[1], "startDate=2024-01-01&endDate=2024-02-29")
  expect_match(log$urls[2], "endDate=2023-12-31")
})

test_that("a column is of numbers even if one year has none", {
  # Central Park had no average wind speed (AWND) before 1984.
  log <- local_noaa(function(req) {
    q <- httr2::url_parse(req$url)$query
    respond(c('"STATION","DATE","AWND","TMAX"',
              sprintf('"%s","%s","%s","5.0"', NY, q$startDate, if (q$startDate < "1984") "" else "3.1")))
  })
  x <- noaa_daily(NY, "1982-12-30", "1984-01-05", c("AWND", "TMAX"))
  expect_identical(x$awnd, c(NA, NA, 3.1))
  expect_identical(x$date, as.Date(c("1982-12-30", "1983-01-01", "1984-01-01")))
  expect_length(log$urls, 3L)
  expect_match(log$urls[3], "startDate=1984-01-01&endDate=1984-01-05")
})

test_that("nothing found gives the same columns, no rows, and a warning", {
  local_reply('"STATION","NAME","DATE","TMAX"')
  expect_warning(x <- noaa_daily("USW00099999", "2024-01-01", "2024-01-05", "TMAX"), "USW00099999")
  expect_identical(x, data.frame(station = character(), name = character(),
                                 date = as.Date(character()), tmax = numeric()))
  local_reply('"STATION","DATE","MLY-TAVG-NORMAL"')
  expect_warning(x <- noaa_normals("USW00099999", datatypes = "MLY-TAVG-NORMAL"), "USW00099999")
  expect_identical(x, data.frame(station = character(), date = character(), month = integer(),
                                 mly_tavg_normal = numeric()))
})

test_that("a station or a code without data is named in a warning", {
  local_reply(c('"STATION","DATE","TMAX","TMXA"', '"USW00094728","2024-01-01","8.3",""'))
  expect_warning(noaa_daily(c(NY, "USW00099999"), "2024-01-01", "2024-01-01"), "USW00099999")
  expect_warning(x <- noaa_daily(NY, "2024-01-01", "2024-01-01", c("tmax", "tmxa")), "TMXA")
  expect_identical(c(x$tmax, x$tmxa), c(8.3, NA))
  expect_no_warning(noaa_daily(NY, "2024-01-01", "2024-01-01"))
})

test_that("values that failed a check are returned, with NOAA's mark", {
  # Central Park, 13 December 1951: marked I, for internal consistency.
  local_reply(c('"STATION","DATE","TMAX","TMAX_ATTRIBUTES"',
                '"USW00094728","1951-12-12","5.0",",,Z"', '"USW00094728","1951-12-13","-1.1",",I,Z"'))
  x <- noaa_daily(NY, "1951-12-12", "1951-12-13", include_flags = TRUE)
  expect_identical(x$tmax, c(5, -1.1))
  # The line in the help page that finds them.
  expect_identical(grepl("^[^,]*,[^,]", x$tmax_attributes), c(FALSE, TRUE))
})

test_that("rows are sorted, and columns without data left out", {
  local_reply(c('"STATION","NAME","STATION_NAME","DATE","TMAX","SN01"',
                '"B","b","","2024-01-01","1",""', '"A","a","","2024-01-02","2",""', '"A","a","","2024-01-01","3",""'))
  x <- noaa_daily(c("A", "B"), "2024-01-01", "2024-01-02")
  expect_identical(x$tmax, c(3, 2, 1))
  expect_named(x, c("station", "name", "date", "tmax"))
  expect_true("sn01" %in% names(noaa_daily(c("A", "B"), "2024-01-01", "2024-01-02", drop_empty = FALSE)))
})

test_that("normals are asked for as published, and have a month", {
  log <- local_noaa()
  x <- noaa_normals(NY)
  expect_identical(x$month, 1:12)
  expect_identical(x$mly_tmax_normal[1:2], c(39.5, 42.2))
  # NOAA sends pressure in atmospheres if asked for units.
  expect_no_match(log$urls, "units=")
  expect_warning(noaa_normals(NY, "monthly", start_date = "2020-01-01"), "ignored")
})

test_that("one date is enough for a part of the normals, and both must be in one year", {
  log <- local_reply(c("STATION,DATE,DLY-TAVG-NORMAL", "USW00094728,06-01,68.1"))
  noaa_normals(NY, "daily", start_date = "2024-06")
  noaa_normals(NY, "daily", end_date = "2023-03-31")
  noaa_normals(NY, "daily")
  expect_match(log$urls[1], "startDate=2024-06-01&endDate=2024-12-31")
  expect_match(log$urls[2], "startDate=2023-01-01&endDate=2023-03-31")
  expect_match(log$urls[3], "startDate=2020-01-01&endDate=2020-12-31")
  expect_error(noaa_normals(NY, "daily", start_date = "2020-12-01", end_date = "2021-02-28"), "same year.*December to\\s+February")
})

test_that("a station in lower case or given twice is asked for once", {
  log <- local_noaa()
  x <- noaa_daily(c("usw00094728", NY), "2024-01-01", "2024-01-02")
  expect_match(log$urls, "stations=USW00094728(&|$)")
  expect_false(anyDuplicated(x$date) > 0)
})

test_that("normals that the service leaves out are asked for by name", {
  # Central Park: January and February, with a gap to test the match by month.
  log <- local_noaa(function(req) {
    respond(if (grepl("TAVG", req$url)) {
      c('"STATION","DATE","MLY-TAVG-NORMAL"', '"USW00094728","02","    35.9"')
    } else {
      c('"STATION","DATE","MLY-TMAX-NORMAL"', '"USW00094728","01","    39.5"', '"USW00094728","02","    42.2"')
    })
  })
  x <- noaa_normals(NY)
  expect_identical(x$mly_tmax_normal, c(39.5, 42.2))
  expect_identical(x$mly_tavg_normal, c(NA, 35.9))
  expect_length(log$urls, 2L)
  expect_match(log$urls[2], "MLY-TAVG-NORMAL")
  expect_identical(noaa_datatypes("normals-monthly-1991-2020", NY), c("MLY-TAVG-NORMAL", "MLY-TMAX-NORMAL"))
  # Asked for by name, one request is enough.
  before <- length(log$urls)
  expect_identical(noaa_normals(NY, datatypes = "MLY-TMAX-NORMAL")$mly_tmax_normal, c(39.5, 42.2))
  expect_length(log$urls, before + 1L)
})

test_that("missing codes in the normals are NA, and 'rounds to zero' is 0", {
  local_reply(c('"STATION","DATE","DLY-SNOW-50PCTL","YTD-PRCP-NORMAL"',
                '"USW00094789","02-28","   1.4","   5.99"', '"USW00094789","02-29","-9999.0","-9999.00"',
                '"USW00094789","03-01","-7777","   6.11"'))
  x <- noaa_normals("USW00094789", "daily")
  expect_identical(x$ytd_prcp_normal, c(5.99, NA, 6.11))
  expect_identical(x$dly_snow_50pctl, c(1.4, NA, 0))
  expect_identical(x$day, c(28L, 29L, 1L))
})
