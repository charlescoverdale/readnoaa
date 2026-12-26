#' Clear the readnoaa cache
#'
#' Deletes the data files readnoaa has cached. The next call to any data
#' function will download again. Anything else in the cache folder is left
#' alone.
#'
#' @return Invisible `NULL`.
#'
#' @family data access
#' @seealso [noaa_cache_info()] to inspect the cache before clearing it.
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' noaa_clear_cache()
#' options(op)
#' }
noaa_clear_cache <- function() {
  cache_dir <- noaa_cache_dir()
  if (dir.exists(cache_dir)) {
    files <- noaa_cache_files(cache_dir)
    unlink(files)
    noaa_inform("Cache cleared ({length(files)} file{?s}).", "success")
    left <- length(list.files(cache_dir))
    if (left > 0L) {
      noaa_inform(
        "Left {left} other item{?s} there that readnoaa did not write."
      )
    }
  } else {
    noaa_inform("No cache to clear.")
  }
  invisible(NULL)
}


#' Inspect the readnoaa cache
#'
#' Lists the cached responses currently on disk, with their size and age.
#' Useful for checking whether a result is being served from a stale copy.
#'
#' Cached responses expire automatically. Requests whose window ends within
#' the last five weeks are treated as provisional and expire after one day,
#' because NCEI publishes recent observations with a lag and continues to
#' revise them. Older windows are treated as settled and expire after 30
#' days. Both thresholds are configurable through the options
#' `readnoaa.cache_days_recent` and `readnoaa.cache_days`, and any single
#' call can bypass the cache entirely with `refresh = TRUE`.
#'
#' @return A data frame with columns `file`, `size_kb`, and `age_days`,
#'   returned invisibly if the cache is empty.
#'
#' @family data access
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' noaa_cache_info()
#' options(op)
#' }
noaa_cache_info <- function() {
  cache_dir <- noaa_cache_dir()
  if (!dir.exists(cache_dir)) {
    noaa_inform("No cache directory yet.")
    return(invisible(data.frame(
      file = character(), size_kb = numeric(), age_days = numeric(),
      stringsAsFactors = FALSE
    )))
  }

  files <- noaa_cache_files(cache_dir)
  if (!length(files)) {
    noaa_inform("Cache is empty.")
    return(invisible(data.frame(
      file = character(), size_kb = numeric(), age_days = numeric(),
      stringsAsFactors = FALSE
    )))
  }

  info <- file.info(files)
  out <- data.frame(
    file     = basename(files),
    size_kb  = round(info$size / 1024, 1),
    age_days = round(
      as.numeric(difftime(Sys.time(), info$mtime, units = "days")), 2
    ),
    stringsAsFactors = FALSE
  )
  out <- out[order(-out$size_kb), , drop = FALSE]
  rownames(out) <- NULL
  out
}


#' Full paths of the files readnoaa has written to its cache folder
#'
#' The folder is the user's choice and may hold their own work, so files are
#' matched by name: a data response starts with its dataset, or holds the two
#' dates of the request, and ends in a 12-digit hash. Version 0.1 ended them
#' in the units. Half-written files (`.tmp` and a process number) are included.
#' @noRd
noaa_cache_files <- function(cache_dir = noaa_cache_dir()) {
  known <- paste(noaa_datasets()$dataset, collapse = "|")
  date <- "_[0-9]{4}-[0-9]{2}-[0-9]{2}"
  names <- c(paste0("(coops|", known, ")(_.+)?_[0-9a-f]{12}\\.csv"),
             paste0(".+", date, date, "_[0-9a-f]{12}\\.csv"),
             paste0("(", known, ")(_.+)?_(metric|standard)(_flags)?(_loc)?",
                    "\\.csv"),
             "ghcnd_(stations|inventory)\\.rds",
             "coops_stations_[a-z]+\\.json")
  pattern <- paste0("^(", paste(names, collapse = "|"), ")(\\.tmp[0-9]+)?$")
  files <- list.files(cache_dir, pattern = pattern, full.names = TRUE)
  files[!dir.exists(files)]
}
