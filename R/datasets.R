#' Common datasets
#'
#' The datasets that [noaa_get()] is most often used for. The list comes with the
#' package, so nothing is downloaded.
#'
#' @return A data frame with one row for each dataset:
#' \describe{
#'   \item{dataset}{The name to use in [noaa_get()].}
#'   \item{description}{What it holds.}
#'   \item{frequency}{How often.}
#'   \item{requires}{What NOAA needs besides a station: `"dates"`, or `"bbox"` for an
#'     area in place of a station.}
#' }
#' @family datasets
#' @export
#' @examples
#' noaa_datasets()
noaa_datasets <- function() {
  x <- matrix(c(
    "daily-summaries", "Daily weather observations (TMAX, TMIN, PRCP, SNOW, etc.)", "Daily", "dates",
    "global-summary-of-the-month", "Monthly aggregated summaries", "Monthly", "dates",
    "global-summary-of-the-year", "Annual aggregated summaries", "Annual", "dates",
    "normals-daily-1991-2020", "30-year daily climate normals (1991-2020)", "Daily", "dates",
    "normals-monthly-1991-2020", "30-year monthly climate normals (1991-2020)", "Monthly", "",
    "normals-annualseasonal-1991-2020", "30-year annual and seasonal climate normals (1991-2020)", "Annual", "",
    "normals-hourly-1991-2020", "30-year hourly climate normals (1991-2020)", "Hourly", "dates",
    "global-hourly", "Hourly weather observations (ISD), up to August 2025", "Hourly", "dates",
    "global-summary-of-the-day", "Daily summary of global observations (GSOD), up to August 2025", "Daily", "dates",
    "global-marine", "Marine surface observations", "Variable", "bbox",
    "local-climatological-data-v2", "Local climatological data (hourly, daily, monthly), in local time", "Hourly/Daily/Monthly", "dates",
    "local-climatological-data", "The older edition of the same, up to August 2025", "Hourly/Daily/Monthly", "dates",
    "coop-hourly-precipitation", "Cooperative observer hourly precipitation", "Hourly", "dates"
  ), ncol = 4L, byrow = TRUE)
  stats::setNames(as.data.frame(x), c("dataset", "description", "frequency", "requires"))
}


# NOAA replaced these on 29 August 2025, and adds nothing to them.
ENDED <- c("global-hourly", "global-summary-of-the-day", "local-climatological-data")


#' What a station measures
#'
#' The codes of the variables that a station has in one dataset, to use as
#' `datatypes`.
#'
#' For `daily-summaries` the codes come from NOAA's inventory, a file of 36 MB that
#' is downloaded the first time. Many stations stopped measuring some things long
#' ago: give `start_date` to leave those out. [noaa_coverage()] shows the years.
#'
#' For other datasets, a sample of the station's data is downloaded and the columns
#' with data in them are listed. The sample is the whole record for the monthly and
#' annual summaries, and otherwise the 31 days up to `end_date`. Without one, they are
#' the 31 days up to ten days ago, or up to 20 August 2025 for the datasets that
#' ended that month. Monthly, daily and hourly normals describe one year with no date,
#' so for them it is the whole year, or the part of it up to `end_date`.
#'
#' @inheritParams noaa_daily
#' @param dataset Name of the dataset, such as `"daily-summaries"`. See
#'   [noaa_datasets()].
#' @param station One station ID.
#' @param start_date,end_date Only list variables measured in this period.
#'
#' @return Codes in alphabetical order. If nothing is found, there are none, and a
#'   warning says so.
#' @source For daily data, NOAA's
#'   [inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).
#' @family datasets
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_datatypes("global-summary-of-the-month", "USW00094728"))
#' options(op)
#' }
noaa_datatypes <- function(dataset, station, start_date = NULL, end_date = NULL, cache = TRUE) {
  dataset <- check_text(dataset, "dataset", "daily-summaries", several = FALSE)
  station <- check_station(station, "USW00094728", several = FALSE)
  period  <- check_dates(start_date, end_date, null_ok = TRUE)
  check_flags(cache = cache)
  year <- function(date) as.integer(substr(date, 1L, 4L))

  if (dataset == "daily-summaries") {
    inventory <- station_inventory(cache)
    inventory <- inventory[inventory$station == station, ]
    if (!is.null(period$start)) inventory <- inventory[inventory$last_year >= year(period$start), ]
    if (!is.null(period$end)) inventory <- inventory[inventory$first_year <= year(period$end), ]
    codes <- sort(unique(inventory$element))
  } else {
    whole <- dataset %in% c("global-summary-of-the-month", "global-summary-of-the-year")
    # Normals have no year, and a range that runs past 31 December gets no rows
    if (grepl("^normals-(monthly|daily|hourly)", dataset)) {
      if (is.null(period$start) && is.null(period$end)) period <- list(start = "2020-01-01", end = "2020-12-31")
      if (is.null(period$start)) period$start <- paste0(year(period$end), "-01-01")
      if (is.null(period$end)) period$end <- paste0(year(period$start), "-12-31")
      if (year(period$start) != year(period$end)) {
        cli::cli_abort(c(
          "{.arg start_date} and {.arg end_date} must be in the same year.",
          "i" = "Normals have no year. Leave the dates out for the whole of it."
        ))
      }
    }
    if (is.null(period$end)) {
      last <- if (dataset %in% ENDED) as.Date("2025-08-20") else Sys.Date() - 10
      period$end <- max(format(last), period$start)
    }
    # The earliest daily records are from the 18th century.
    if (is.null(period$start)) period$start <- if (whole) "1750-01-01" else format(as.Date(period$end) - 30)
    found <- function(datatypes) {
      text   <- ncei_text(dataset, station, period, datatypes, cache = cache)
      # What it warns of is lost from the values, and only the names are used here.
      x      <- suppressWarnings(read_ncei(text, dataset))
      header <- names(utils::read.csv(text = text, nrows = 1L, check.names = FALSE))
      names(header) <- column_name(make.names(header, unique = TRUE))
      filled <- names(x)[!vapply(x, is_empty, NA)]
      filled <- setdiff(filled, c("station", "date", "name", "month", "day", "hour", "latitude", "longitude", "elevation"))
      unname(header[filled])
    }
    codes <- found(NULL)
    if (dataset %in% names(LEFT_OUT)) codes <- c(codes, found(LEFT_OUT[[dataset]]))
    codes <- sort(unique(codes))
  }
  if (length(codes) == 0L) {
    cli::cli_warn(c(
      "Nothing found for station {.val {station}} in {.val {dataset}}.",
      "i" = "Check the ID and the dates."
    ))
  }
  codes
}
