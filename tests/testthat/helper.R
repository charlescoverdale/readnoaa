# Nothing here uses the internet. Requests are answered with the short extracts of
# real NOAA replies in fixtures/, or with the text a test gives.

NY <- "USW00094728"
SF <- "9414290"

fixture <- function(name) {
  paste(readLines(test_path("fixtures", name), warn = FALSE), collapse = "\n")
}

# Answer every request with `reply(req)`, or with the fixture for its address. The
# result keeps the addresses in `urls`. The folder for saved copies is a new one.
local_noaa <- function(reply = fixture_for, .env = parent.frame()) {
  log <- new.env()
  log$urls <- character()
  withr::local_options(readnoaa.cache_dir = withr::local_tempdir(.local_envir = .env),
                       readnoaa.quiet = TRUE, .local_envir = .env)
  httr2::local_mocked_responses(function(req) {
    log$urls <- c(log$urls, utils::URLdecode(req$url))
    reply(req)
  }, env = .env)
  log
}

respond <- function(text, status = 200L, type = "text/csv") {
  httr2::response(status, headers = list(`Content-Type` = type),
                  body = charToRaw(paste(text, collapse = "\n")))
}

# The same reply to everything.
local_reply <- function(text, status = 200L, type = "text/csv", .env = parent.frame()) {
  local_noaa(function(req) respond(text, status, type), .env = .env)
}

fixture_for <- function(req) {
  query <- httr2::url_parse(req$url)$query
  file  <- if (grepl("ghcnd-stations", req$url)) {
    "stations.txt"
  } else if (grepl("ghcnd-inventory", req$url)) {
    "inventory.txt"
  } else if (grepl("stations.json", req$url)) {
    paste0("coops_stations_", query$type, ".json")
  } else if (!is.null(query$product)) {
    paste0("coops_", c(predictions = "hilo", hourly_height = "hourly", water_level = "water_level",
                       monthly_mean = "monthly", water_temperature = "water_temperature")[[query$product]], ".csv")
  } else {
    c("daily-summaries" = "daily.csv", "global-summary-of-the-month" = "monthly.csv",
      "global-summary-of-the-year" = "annual.csv", "normals-monthly-1991-2020" = "normals_monthly.csv")[[query$dataset]]
  }
  respond(fixture(file))
}
