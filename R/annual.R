#' Annual weather summaries
#'
#' Returns annual summary data from the NCEI Global Summary of the Year
#' dataset.
#'
#'
#' @inheritParams noaa_monthly
#' @return A data frame with columns including:
#' \describe{
#'   \item{station}{Character. Station identifier.}
#'   \item{date}{Date. First day of the year.}
#'   \item{name}{Character. Station name.}
#'   \item{...}{Numeric. Data columns vary by station and request.}
#' }
#'
#' @family weather data
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   noaa_annual("USW00094728", "2020-01-01", "2024-01-01")
#' })
#' options(op)
#' }
noaa_annual <- function(station, start_date, end_date, datatypes = NULL,
                        units = "metric", include_flags = FALSE,
                        include_location = FALSE,
                        drop_empty = is.null(datatypes),
                        cache = TRUE, refresh = FALSE) {
  start_date <- validate_date(start_date, "start_date")
  end_date   <- validate_date(end_date, "end_date", end = TRUE)
  validate_date_range(start_date, end_date)
  datatypes <- fold_datatypes(datatypes)

  noaa_step("Fetching annual summaries")
  df <- noaa_fetch(
    dataset = "global-summary-of-the-year",
    stations = station,
    start_date = start_date,
    end_date = end_date,
    datatypes = datatypes,
    units = units,
    include_flags = include_flags,
    include_location = include_location,
    cache = cache,
    refresh = refresh
  )
  noaa_step_done()

  warn_if_empty(df, station, datatypes)
  if (drop_empty) df <- drop_empty_cols(df)
  order_by_station_date(df)
}
