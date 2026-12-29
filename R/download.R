# Everything that fetches or saves a file from NOAA.

NOAA_ISSUES <- "https://github.com/charlescoverdale/readnoaa/issues"
NCEI_DATA   <- "https://www.ncei.noaa.gov/access/services/data/v1"
NCEI_GHCND  <- "https://www.ncei.noaa.gov/pub/data/ghcn/daily/"
COOPS_DATA  <- "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter"
COOPS_LIST  <- "https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json"

noaa_cache_dir <- function() {
  getOption("readnoaa.cache_dir", default = tools::R_user_dir("readnoaa", "cache"))
}

noaa_inform <- function(message, .envir = parent.frame()) {
  if (!isTRUE(getOption("readnoaa.quiet"))) cli::cli_inform(message, .envir = .envir)
}

# Ask NOAA for `url`, or use the saved copy if it is less than `max_age` days old.
#
# `file` is the name of the copy. `check` gets the reply (its status, type and
# text) and returns what to keep, or stops with noaa_no_reply() if it is not what
# NOAA should have sent, such as a web page. Only a checked reply replaces the
# saved copy, and one without data (`keep`) never does: NOAA may publish it later.
# If there is no good reply, an old copy is used with a warning.
noaa_download <- function(url, query, file, max_age, check, what,
                          cache = TRUE, refresh = FALSE, keep = function(x) TRUE) {
  path  <- file.path(noaa_cache_dir(), file)
  saved <- if (cache) read_saved(path)
  day   <- if (!is.null(saved)) format(file.mtime(path), "%Y-%m-%d")
  if (!is.null(saved) && !refresh &&
      difftime(Sys.time(), file.mtime(path), units = "days") < max_age) {
    return(saved)
  }

  noaa_inform("Downloading {what} from NOAA.")
  reply <- tryCatch(check(noaa_request(url, query)), noaa_no_reply = identity)
  if (!inherits(reply, "noaa_no_reply")) {
    if (cache && keep(reply)) save_copy(reply, path)
    return(reply)
  }

  reason <- conditionMessage(reply)
  if (!is.null(saved)) {
    cli::cli_warn(c(
      "No new answer from NOAA for {what}, so this is the copy saved on {day}.",
      "x" = "{reason}", "i" = "Address: {.url {url}}"
    ))
    return(saved)
  }
  cli::cli_abort(c(
    "Could not get {what} from NOAA: {.url {url}}", "x" = "{reason}", "i" = "{reply$advice}"
  ), class = "noaa_no_data", call = NULL)
}

# Stop inside noaa_download(), with the reason and what to do about it.
noaa_no_reply <- function(reason, advice = "Try again later.", .envir = parent.frame()) {
  rlang::abort(cli::format_inline(reason, .envir = .envir), advice = advice,
               class = "noaa_no_reply", call = NULL)
}

noaa_changed <- function() {
  noaa_no_reply("the website sent something else in place of the data, such as a web page",
                paste("Try again later. If it goes on, please report it at", NOAA_ISSUES))
}

# One request: about one every two seconds after the first five, three tries. A connection may take 20
# seconds to open and stall for 60. There is no limit on the whole, because one
# file is 36 MB and some connections are slow.
noaa_request <- function(url, query) {
  request <- httr2::request(url) |>
    httr2::req_url_query(!!!query) |>
    httr2::req_user_agent("readnoaa R package (https://github.com/charlescoverdale/readnoaa)") |>
    httr2::req_options(connecttimeout = 20L, low_speed_limit = 1L, low_speed_time = 60L) |>
    httr2::req_throttle(capacity = 5, fill_time_s = 10) |>
    httr2::req_retry(max_tries = 3, retry_on_failure = TRUE, backoff = function(i) 2,
                     is_transient = noaa_worth_a_wait) |>
    httr2::req_error(is_error = function(resp) FALSE)
  # httr2 announces every wait between requests, whatever `readnoaa.quiet` says.
  old <- options(httr2_progress = FALSE)
  on.exit(options(old))
  resp <- tryCatch(
    suppressMessages(httr2::req_perform(request)),
    error = function(e) {
      cause <- conditionMessage(if (is.null(e$parent)) e else e$parent)
      noaa_no_reply("the website could not be reached ({cause})",
                    "Check your internet connection, or try again later.")
    }
  )
  status <- httr2::resp_status(resp)
  if (status == 429L || status >= 500L) {
    noaa_no_reply("the website answered with an error (HTTP {status})")
  }
  list(status = status, type = httr2::resp_content_type(resp),
       text = if (httr2::resp_has_body(resp)) httr2::resp_body_string(resp) else "")
}

# httr2 sleeps for as long as the server asks, which can be an hour.
noaa_worth_a_wait <- function(resp) {
  wait <- httr2::resp_retry_after(resp)
  httr2::resp_status(resp) %in% c(429L, 500L, 502L, 503L, 504L) && (is.na(wait) || wait <= 20)
}

# The rows of a reply, without its header.
has_rows <- function(text) {
  !is.null(text) && grepl("\n[^\n]", text)
}

# Tables of stations are kept as .rds, which is small and quick to read. Anything
# else is kept as NOAA sent it. NULL if there is no copy, or it cannot be read.
read_saved <- function(path) {
  if (!file.exists(path)) return(NULL)
  tryCatch({
    if (endsWith(path, ".rds")) {
      x <- readRDS(path)
      return(if (is.data.frame(x)) x)
    }
    text <- rawToChar(readBin(path, "raw", file.size(path)))
    Encoding(text) <- "UTF-8"
    # save_copy() ends every copy with a new line, so one without it was cut short.
    if (nzchar(trimws(text)) && endsWith(text, "\n")) text
  }, error = function(e) NULL)
}

# Written under another name and then renamed, so that a copy is always complete.
save_copy <- function(x, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  part <- paste0(path, ".part")
  on.exit(unlink(part))
  ok <- tryCatch({
    if (endsWith(path, ".rds")) {
      saveRDS(x, part)
    } else {
      writeBin(charToRaw(if (endsWith(x, "\n")) x else paste0(x, "\n")), part)
    }
    file.rename(part, path)
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!ok) {
    cli::cli_warn(c(
      "Could not save a copy in {.path {dirname(path)}}.",
      "i" = "Choose another folder with {.code options(readnoaa.cache_dir = )}."
    ))
  }
}

# A file name for one request: a part people can read, and 12 digits that depend
# on everything asked for.
cache_name <- function(prefix, request, extension) {
  file <- tempfile()
  on.exit(unlink(file))
  writeBin(charToRaw(request), file)
  prefix <- substr(gsub("[^A-Za-z0-9._+-]", "_", prefix), 1L, 80L)
  paste0(prefix, "_", substr(tools::md5sum(file), 1L, 12L), extension)
}


#' Delete the saved copies of NOAA data
#'
#' Every download is saved in `tools::R_user_dir("readnoaa", "cache")`, or in the
#' folder set with `options(readnoaa.cache_dir = )`. Only files that readnoaa saved
#' are deleted. Anything else in the folder is left alone.
#'
#' @return The number of files deleted, invisibly.
#' @seealso [readnoaa-package] for how long copies are used.
#' @export
#' @examples
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' noaa_clear_cache()
#' options(op)
noaa_clear_cache <- function() {
  dir   <- noaa_cache_dir()
  known <- paste(noaa_datasets()$dataset, collapse = "|")
  day   <- "_[0-9]{4}-[0-9]{2}-[0-9]{2}"
  # The names given by this version, and by those from 0.1.0 on.
  ours  <- c(paste0("(coops|", known, ")(_.+)?_[0-9a-f]{12}\\.csv"),
             paste0(".+", day, day, "_[0-9a-f]{12}\\.csv"),
             paste0("(", known, ")(_.+)?_(metric|standard)(_flags)?(_loc)?\\.csv"),
             "ghcnd_(stations|inventory)\\.rds", "coops_stations_[a-z]+\\.json")
  files <- list.files(dir, paste0("^(", paste(ours, collapse = "|"), ")(\\.part|\\.tmp[0-9]+)?$"),
                      full.names = TRUE)
  files <- files[!dir.exists(files)]
  unlink(files)
  noaa_inform("Deleted {length(files)} saved file{?s} from {.path {dir}}.")
  invisible(length(files))
}
