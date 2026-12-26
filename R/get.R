#' Fetch any NCEI dataset
#'
#' A generic fetcher for direct access to any NCEI dataset. Use
#' [noaa_datasets()] to see common dataset identifiers and the arguments
#' each one requires.
#'
#' @inheritParams noaa_monthly
#' @param dataset Character. The dataset identifier (e.g.
#'   `"daily-summaries"`, `"global-summary-of-the-month"`).
#' @param station Optional character vector of station IDs. Note that
#'   station identifiers are dataset-specific: the daily datasets use
#'   GHCN-Daily IDs such as `"USW00094728"`, while `global-hourly` and
#'   `global-summary-of-the-day` use ISD IDs such as `"72505394728"`.
#' @param start_date Optional start date in `"YYYY-MM-DD"` or
#'   `"YYYY-MM"` format. A month means its first day.
#' @param end_date Optional end date in the same format. A month means its
#'   last day.
#' @param bbox Optional numeric vector of length 4 defining a bounding box:
#'   `c(south_lat, west_lon, north_lat, east_lon)`. Required by
#'   `global-marine`. For a box across the 180 degree line, give a western
#'   longitude greater than the eastern one, or count up to 360.
#' @param units Character. `"metric"` (default) or `"standard"`. The normals
#'   datasets are always requested in their published US customary units:
#'   asked for metric, the API converts only some of their variables, and
#'   converts temperature ranges as if they were temperatures.
#'
#' @return A data frame. Columns vary by dataset. The `date` column is a
#'   `Date` for daily, monthly, and annual datasets, and a `POSIXct` in UTC
#'   for the hourly datasets, which publish ISO 8601 timestamps.
#'
#' @family data access
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Fetch daily data using the generic function
#'   noaa_get("daily-summaries", station = "USW00094728",
#'   start_date = "2024-01-01", end_date = "2024-01-31")
#' })
#' options(op)
#' }
noaa_get <- function(dataset, station = NULL, start_date = NULL,
                     end_date = NULL, datatypes = NULL, bbox = NULL,
                     units = "metric", include_flags = FALSE,
                     include_location = FALSE,
                     drop_empty = is.null(datatypes),
                     cache = TRUE, refresh = FALSE) {
  if (!is.null(start_date)) {
    start_date <- validate_date(start_date, "start_date")
  }
  if (!is.null(end_date)) {
    end_date <- validate_date(end_date, "end_date", end = TRUE)
  }
  validate_date_range(start_date, end_date)
  if (!is.null(bbox)) bbox <- validate_bbox(bbox)

  # A metric request converts only some normals, and turns temperature
  # ranges negative, so request them in the units they are published in.
  if (startsWith(dataset, "normals-")) units <- "standard"

  noaa_step("Fetching {dataset} data")
  df <- noaa_fetch(
    dataset = dataset,
    stations = station,
    start_date = start_date,
    end_date = end_date,
    datatypes = datatypes,
    units = units,
    bbox = bbox,
    include_flags = include_flags,
    include_location = include_location,
    cache = cache,
    refresh = refresh
  )
  noaa_step_done()

  if (drop_empty) df <- drop_empty_cols(df)
  df
}
