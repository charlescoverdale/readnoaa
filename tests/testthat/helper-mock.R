# Offline test harness.
#
# `local_noaa_mock()` routes every httr2 request to small recorded NCEI
# responses in tests/testthat/fixtures/ and points the cache at a fresh
# temporary directory, so the full request, parse and cache path runs
# without the network. Pass `respond` to override the response for a test
# (for example to simulate an HTTP error).

fixture_path <- function(name) {
  testthat::test_path("fixtures", name)
}

fixture_text <- function(name) {
  paste(readLines(fixture_path(name), warn = FALSE), collapse = "\n")
}

mock_response <- function(body, status = 200L, type = "text/csv") {
  httr2::response(
    status_code = status,
    headers = list(`Content-Type` = type),
    body = charToRaw(body)
  )
}

noaa_fixture_router <- function(req) {
  url <- req$url
  if (grepl("ghcnd-stations.txt", url, fixed = TRUE)) {
    return(mock_response(fixture_text("stations.txt"), type = "text/plain"))
  }
  if (grepl("ghcnd-inventory.txt", url, fixed = TRUE)) {
    return(mock_response(fixture_text("inventory.txt"), type = "text/plain"))
  }
  dataset <- httr2::url_parse(url)$query$dataset
  file <- switch(dataset,
    "daily-summaries" = "daily.csv",
    "global-summary-of-the-month" = "monthly.csv",
    "global-summary-of-the-year" = "annual.csv",
    "normals-monthly-1991-2020" = "normals_monthly.csv",
    NULL
  )
  if (is.null(file)) {
    return(mock_response(
      '{"errorMessage":"Invalid dataset"}',
      status = 400L,
      type = "application/json"
    ))
  }
  mock_response(fixture_text(file))
}

local_noaa_mock <- function(respond = noaa_fixture_router,
                            .env = parent.frame()) {
  old <- options(readnoaa.cache_dir = tempfile("readnoaa_test_"))
  withr::defer(options(old), envir = .env)
  httr2::local_mocked_responses(respond, env = .env)
  invisible()
}
