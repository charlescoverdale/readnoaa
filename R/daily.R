#' Daily weather observations
#'
#' Returns daily weather data from the NCEI Daily Summaries dataset
#' (GHCN-Daily). Common data types include TMAX (maximum temperature),
#' TMIN (minimum temperature), PRCP (precipitation), SNOW (snowfall),
#' and SNWD (snow depth).
#'
#' Requests spanning more than one year are automatically split into
#' yearly chunks to avoid API timeouts.
#'
#' Station records vary enormously in how current they are. United States
#' stations are typically complete to within a few days, while many
#' international stations lag by months or have stopped reporting
#' altogether. Use [noaa_coverage()] to check a station's record before
#' relying on it.
#'
#' @inheritParams noaa_monthly
#' @param station Character. One or more station IDs (e.g.
#'   `"USW00094728"` for Central Park, NYC).
#' @param datatypes Optional character vector of data type codes to retrieve
#'   (e.g. `c("TMAX", "TMIN")`), in upper or lower case. If `NULL`, all
#'   available types are returned. A code with no data gives a column of `NA`
#'   and a warning.
#' @param units Character. `"metric"` (default, Celsius/mm) or `"standard"`
#'   (Fahrenheit/inches).
#' @param drop_empty Logical. Drop columns that contain no data at all.
#'   Defaults to `TRUE` when `datatypes` is `NULL`, because an unfiltered
#'   request returns the whole GHCN-Daily element set as columns and few
#'   stations report more than a handful of them. When you name `datatypes`
#'   explicitly, every requested column is kept.
#'
#' @return A data frame with columns including:
#' \describe{
#'   \item{station}{Character. Station identifier.}
#'   \item{date}{Date. Observation date.}
#'   \item{name}{Character. Station name.}
#'   \item{...}{Numeric. Data columns vary by station and request (e.g.
#'     `tmax`, `tmin`, `prcp`).}
#' }
#'
#' @family weather data
#' @seealso [noaa_coverage()] to check which elements a station reports
#'   and how current its record is.
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Daily temperatures for Central Park, NYC
#'   noaa_daily("USW00094728", "2024-01-01", "2024-01-31",
#'   datatypes = c("TMAX", "TMIN"))
#' })
#' options(op)
#' }
noaa_daily <- function(station, start_date, end_date, datatypes = NULL,
                       units = "metric", include_flags = FALSE,
                       include_location = FALSE,
                       drop_empty = is.null(datatypes),
                       cache = TRUE, refresh = FALSE) {
  start_date <- validate_date(start_date, "start_date")
  end_date   <- validate_date(end_date, "end_date", end = TRUE)
  validate_date_range(start_date, end_date)
  datatypes <- fold_datatypes(datatypes)

  chunks <- chunk_date_range(start_date, end_date)

  noaa_step("Fetching daily summaries")
  dfs <- lapply(chunks, function(ch) {
    noaa_fetch(
      dataset = "daily-summaries",
      stations = station,
      start_date = ch[1],
      end_date = ch[2],
      datatypes = datatypes,
      units = units,
      include_flags = include_flags,
      include_location = include_location,
      cache = cache,
      refresh = refresh
    )
  })
  noaa_step_done()

  df <- rbind_chunks(dfs)
  warn_if_empty(df, station, datatypes)
  if (drop_empty) df <- drop_empty_cols(df)
  order_by_station_date(df)
}
