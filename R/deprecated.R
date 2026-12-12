#' Deprecated functions in readnoaa
#'
#' These functions were renamed in readnoaa 0.3.0 so that every export
#' carries the `noaa_` prefix and no longer clashes with functions of the
#' same name in other packages. The old names still work but warn, and will
#' be removed in a future release.
#'
#' * `cache_info()` is now [noaa_cache_info()].
#' * `clear_cache()` is now [noaa_clear_cache()].
#' * `list_datasets()` is now [noaa_datasets()].
#' * `list_datatypes()` is now [noaa_datatypes()].
#'
#' @param ... Arguments passed to the replacement function.
#' @return The value of the replacement function.
#' @examples
#' # Use the new names instead:
#' noaa_datasets()
#' @name readnoaa-deprecated
#' @keywords internal
NULL

#' @rdname readnoaa-deprecated
#' @export
cache_info <- function() {
  .Deprecated("noaa_cache_info", package = "readnoaa")
  noaa_cache_info()
}

#' @rdname readnoaa-deprecated
#' @export
clear_cache <- function() {
  .Deprecated("noaa_clear_cache", package = "readnoaa")
  noaa_clear_cache()
}

#' @rdname readnoaa-deprecated
#' @export
list_datasets <- function() {
  .Deprecated("noaa_datasets", package = "readnoaa")
  noaa_datasets()
}

#' @rdname readnoaa-deprecated
#' @export
list_datatypes <- function(...) {
  .Deprecated("noaa_datatypes", package = "readnoaa")
  noaa_datatypes(...)
}
