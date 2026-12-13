#' @section Package options:
#' readnoaa reads these options, set with [options()]:
#'
#' * `readnoaa.quiet`: `TRUE` suppresses progress and status messages.
#'   Warnings and errors are still shown. Defaults to `FALSE`.
#' * `readnoaa.cache_dir`: the directory used for the local cache. Defaults
#'   to `tools::R_user_dir("readnoaa", "cache")`.
#' * `readnoaa.cache_days`: how many days a cached response is reused
#'   (default 30).
#' * `readnoaa.cache_days_recent`: the same for requests ending within the
#'   last 35 days, which NCEI may still be filling in (default 1).
#' * `readnoaa.timeout`: a hard limit, in seconds, on each request. By
#'   default a request is abandoned only if the connection takes over 20
#'   seconds to open or the transfer stalls for 60 seconds.
#'
#' @keywords internal
#' @concept NOAA
#' @concept weather
#' @concept climate
#' @concept temperature
#' @concept precipitation
#' @concept climate normals
#' @concept weather stations
#' @concept NCEI
#' @concept tides
#' @concept sea level
"_PACKAGE"
