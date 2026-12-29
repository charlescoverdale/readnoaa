week <- function(...) noaa_daily(NY, "2024-01-01", "2024-01-07", ...)
down <- function(req) stop("Could not resolve host")
make_old <- function(days) {
  files <- list.files(getOption("readnoaa.cache_dir"), full.names = TRUE)
  Sys.setFileTime(files, Sys.time() - days * 86400)
}

test_that("a download is saved and used again", {
  log <- local_noaa()
  x <- week()
  expect_identical(week(), x)
  expect_length(log$urls, 1L)
  week(refresh = TRUE)
  week(cache = FALSE)
  expect_length(log$urls, 3L)
  make_old(31)
  week()
  expect_length(log$urls, 4L)
  # Other options are other requests.
  week(units = "standard")
  expect_length(log$urls, 5L)
  expect_length(list.files(getOption("readnoaa.cache_dir")), 2L)
})

test_that("recent data are not kept for as long", {
  log  <- local_noaa()
  days <- function(ago) format(Sys.Date() - ago)
  noaa_daily(NY, days(20), days(10))
  make_old(2)
  noaa_daily(NY, days(20), days(10))
  expect_length(log$urls, 2L)
  # Measured water levels of the last 60 days are always asked for again, and a copy
  # made before NOAA checked them is not used afterwards.
  for (end in c(3, 62)) {
    noaa_water_level(SF, days(end), days(end))
    make_old(3)
    noaa_water_level(SF, days(end), days(end))
  }
  expect_length(log$urls, 6L)
  noaa_tides(SF, days(3), days(3))
  make_old(5000)
  noaa_tides(SF, days(3), days(3))
  expect_length(log$urls, 7L)
})

test_that("if the website is down, an old copy is used with a warning", {
  local_noaa()
  x <- week()
  stations <- noaa_stations()
  make_old(100)
  httr2::local_mocked_responses(down)
  expect_warning(y <- week(), paste("copy saved on", Sys.Date() - 100))
  expect_identical(y, x)
  expect_warning(expect_identical(noaa_stations(), stations), "Could not resolve host")
})

test_that("without a copy, one message says what, where and why", {
  local_noaa(down)
  expect_error(week(), "daily-summaries \\(2024-01-01 to 2024-01-07\\).*ncei.noaa.gov.*Could not resolve host.*internet connection")
  expect_error(noaa_stations(), "list of weather stations")
  expect_error(noaa_coverage(NY), "inventory of weather stations")
  expect_error(noaa_tides(SF, "2024-01-01", "2024-01-02"), "tide predictions")
  expect_error(noaa_tide_stations(), "list of tide stations")
  local_reply("Service Unavailable", 503L, "text/html")
  expect_error(week(), "HTTP 503")
})

test_that("a web page or an empty reply is never taken for data, nor saved", {
  for (page in c("<!DOCTYPE html><html><body>Moved</body></html>", "")) {
    local_reply(page, type = "text/html")
    expect_error(week(), "something else in place of the data.*report it")
    expect_error(noaa_stations(), "something else in place of the data")
    expect_error(noaa_coverage(NY), "something else in place of the data")
    expect_error(noaa_tides(SF, "2024-01-01", "2024-01-02"), "something else in place of the data")
    expect_error(noaa_tide_stations(), "something else in place of the data")
    expect_length(list.files(getOption("readnoaa.cache_dir")), 0L)
  }
  local_reply("Not Found", 404L, "text/html")
  expect_error(noaa_stations(), "HTTP 404")
})

test_that("a reply without data is not saved, because NOAA may publish it later", {
  log <- local_reply('"STATION","DATE","TMAX"')
  expect_warning(week())
  expect_warning(week())
  expect_length(log$urls, 2L)
})

test_that("a damaged copy is replaced, and a folder that cannot be used is reported", {
  log <- local_noaa()
  writeLines("not a table", file.path(getOption("readnoaa.cache_dir"), "ghcnd_stations.rds"))
  expect_identical(nrow(noaa_stations()), 5L)
  expect_length(log$urls, 1L)
  # Cut short in the middle of a line, or blank
  x <- week()
  copy <- list.files(getOption("readnoaa.cache_dir"), "^daily", full.names = TRUE)
  for (text in c(substr(fixture("daily.csv"), 1, 200), "\n")) {
    writeBin(charToRaw(text), copy)
    expect_identical(week(), x)
  }
  expect_length(log$urls, 4L)
  file <- withr::local_tempfile(lines = "a file, not a folder")
  withr::local_options(readnoaa.cache_dir = file)
  expect_warning(x <- week(), "Could not save a copy")
  expect_identical(nrow(x), 7L)
})

test_that("noaa_clear_cache() deletes only what readnoaa saved", {
  local_noaa()
  dir <- getOption("readnoaa.cache_dir")
  week()
  noaa_get("daily-summaries", c(NY, "B"), "2024-01-01", "2024-01-02") |> suppressWarnings()
  noaa_normals(NY)
  noaa_nearby(51, 0, 100, "TMAX")
  noaa_tides(SF, "2025-01-01", "2025-01-02")
  noaa_tide_stations()
  file.create(file.path(dir, "daily-summaries_USW00094728_2024-01-01_2024-01-31_metric.csv"))  # by version 0.1.0
  mine <- file.path(dir, c("thesis.csv", "coops_notes.csv", "stations.rds"))
  file.create(mine)
  withr::local_options(readnoaa.quiet = FALSE)
  expect_message(n <- noaa_clear_cache(), "Deleted 9 saved files")
  expect_identical(n, 9L)
  expect_setequal(list.files(dir), basename(mine))
})

test_that("a long wait asked for by the server is not slept through", {
  wait <- function(seconds) httr2::response(429L, headers = list(`Retry-After` = seconds))
  expect_true(noaa_worth_a_wait(wait("5")))
  expect_false(noaa_worth_a_wait(wait("3600")))
  expect_false(noaa_worth_a_wait(httr2::response(404L)))
})
