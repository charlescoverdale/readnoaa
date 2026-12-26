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
#' @param datatypes Optional character vector of data type codes. Codes are
#'   not case-sensitive, except for `local-climatological-data` and
#'   `coop-hourly-precipitation`, which use names such as
#'   `"HourlyDryBulbTemperature"`.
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
#'   `Date` for daily, monthly, and annual datasets, and a `POSIXct` for the
#'   hourly datasets. Its times are UTC, except for
#'   `local-climatological-data` (see below).
#'
#' @section Datasets with their own conventions:
#' `local-climatological-data` gives times in the station's local standard
#' time, without daylight saving. The `date` column holds those clock times
#' although R labels them UTC, so convert them before comparing them with
#' another dataset (Eastern Standard Time is five hours behind UTC). A trace
#' of rain or snow (`"T"`) is returned as 0, as in GHCN-Daily, and the
#' letters NCEI adds to a number (`"s"` for suspect, `"V"` for variable) are
#' removed. Asked for metric units, NCEI converts most columns but leaves
#' degree days, departures from normal and the short-duration rain maxima in
#' Fahrenheit and inches.
#'
#' `global-summary-of-the-day` is converted by readnoaa. Metric units are
#' degrees Celsius, metres per second, kilometres, hectopascals, and
#' millimetres for both rain and snow depth. Standard units are degrees
#' Fahrenheit, knots, miles, inches of mercury, and inches. `frshtt` is six
#' digits of text, 1 or 0 for fog, rain, snow, hail, thunder and tornado.
#' NCEI publishes station pressure, `stp`, without its thousands digit, and
#' readnoaa puts it back (11.1 becomes 1011.1). Its missing code then looks
#' like a pressure of 999.9 hPa, so 999.9 is returned as `NA`, unless
#' `include_flags = TRUE` shows that it was observed.
#'
#' `coop-hourly-precipitation` is published in hundredths of an inch and
#' returned in millimetres, or in inches for `units = "standard"`.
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
  datatypes <- fold_datatypes(datatypes, dataset)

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

  if (dataset == "local-climatological-data") {
    noaa_inform(paste(
      "Times are the station's local standard time, not UTC as {.field date}",
      "is labelled."
    ))
  }
  warn_if_empty(df, station, datatypes)
  if (drop_empty) df <- drop_empty_cols(df)
  df
}
