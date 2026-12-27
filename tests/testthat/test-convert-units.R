test_that("convert_units() converts the hourly precipitation columns only", {
  df <- data.frame(station = "A", hr01val = c(100, NA), dlysum = c(200, 50),
                   other = c(1, 2))
  metric <- convert_units(df, "coop-hourly-precipitation", "metric")
  expect_equal(metric$hr01val, c(25.4, NA))
  expect_equal(metric$dlysum, c(50.8, 12.7))
  standard <- convert_units(df, "coop-hourly-precipitation", "standard")
  expect_equal(standard$hr01val, c(1, NA))
  expect_equal(standard$dlysum, c(2, 0.5))
  expect_equal(metric[c("station", "other")], df[c("station", "other")])
})

test_that("convert_units() converts the global summary of the day", {
  df <- data.frame(temp = 212, max = 32, visib = 10, wdsp = 10, prcp = 1,
                   sndp = 2, slp = 1013.2)
  metric <- convert_units(df, "global-summary-of-the-day", "metric")
  expect_equal(metric$temp, 100)
  expect_equal(metric$max, 0)
  expect_equal(metric$visib, 16.1)
  expect_equal(metric$wdsp, 5.1)
  expect_equal(metric$prcp, 25.4)
  expect_equal(metric$sndp, 50.8)
  expect_equal(metric$slp, 1013.2)
  standard <- convert_units(df, "global-summary-of-the-day", "standard")
  expect_equal(standard$slp, 29.92)
  expect_equal(standard$temp, 212)
})

test_that("convert_units() leaves other datasets and text columns alone", {
  df <- data.frame(temp = 50)
  expect_identical(convert_units(df, "daily-summaries", "metric"), df)
  txt <- data.frame(temp = "50")
  expect_identical(
    convert_units(txt, "global-summary-of-the-day", "metric"), txt
  )
})
