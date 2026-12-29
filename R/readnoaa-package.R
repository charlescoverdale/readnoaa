#' @section Saved copies:
#' Every download is saved, so asking again is quick and does not bother NOAA. If
#' NOAA's website is down, an old copy is used and a warning gives its date. A copy
#' is used for:
#'
#' * 30 days for weather data and lists of stations, or for one day if the data end
#'   in the last 35 days, which NOAA may still be adding to.
#' * 30 days for measured water levels and temperatures. Those of the last 60 days
#'   are always downloaded again, because NOAA has not checked them yet.
#' * For ever for tide predictions, which do not change.
#'
#' `refresh = TRUE` downloads again, `cache = FALSE` saves nothing, and
#' [noaa_clear_cache()] deletes every copy.
#'
#' @section Options:
#' Set these with [options()]:
#'
#' * `readnoaa.cache_dir`: the folder for saved copies. The default is
#'   `tools::R_user_dir("readnoaa", "cache")`.
#' * `readnoaa.cache_days`: use `7`, say, in place of the 30 days above.
#' * `readnoaa.cache_days_recent`: the same for the one day above.
#' * `readnoaa.quiet`: `TRUE` for no messages. Warnings and errors still show.
#'
#' @importFrom rlang abort
#' @keywords internal
"_PACKAGE"
