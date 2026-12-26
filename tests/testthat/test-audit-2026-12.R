# Regression tests for the faults found by the December 2026 audit. They run
# on short extracts of real NCEI responses, so they need no connection.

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
