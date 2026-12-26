#' Climate normals (1991-2020)
#'
#' Returns 30-year climate normals from the NCEI Normals datasets. Normals
#' are the average conditions over the 1991-2020 reference period, and are
#' used as the baseline against which current weather is compared.
#'
#' Four periods are available, each backed by a different NCEI dataset:
#'
#' \describe{
#'   \item{`"monthly"`}{`normals-monthly-1991-2020`. Twelve rows per station.}
#'   \item{`"daily"`}{`normals-daily-1991-2020`. One row per day of the year.}
#'   \item{`"hourly"`}{`normals-hourly-1991-2020`. One row per hour of the
#'     year.}
#'   \item{`"annual"`}{`normals-annualseasonal-1991-2020`. One row per station,
#'     covering annual and seasonal statistics.}
#' }
#'
#' The daily and hourly datasets require a date window, which is supplied
#' automatically as a full calendar year unless you narrow it with
#' `start_date` and `end_date`. Because normals are climatological rather
#' than tied to a particular year, only the month and day of those arguments
#' are meaningful.
#'
#' Normals carry a climatological pseudo-date rather than a calendar date:
#' `"01"` for a month, `"01-31"` for a day of the year. These are returned
#' verbatim in `date`, with integer `month`, `day`, and `hour` columns added
#' alongside for filtering and joining. The annual and seasonal dataset has
#' no date column at all.
#'
#' A normal NCEI could not compute is `NA` (it publishes -9999).
#'
#' @section Units:
#' The NCEI normals datasets are published in United States customary units
#' (degrees Fahrenheit, inches). Asked for metric units, the API converts
#' them inconsistently: precipitation and monthly maximum and minimum
#' temperature are converted, monthly average temperature is not, and
#' temperature ranges are converted as if they were temperatures (giving
#' negative diurnal ranges). This function therefore always requests the
#' published units and, unlike the observational functions, has no metric
#' option. Convert after the fact if you need Celsius or millimetres.
#'
#' @inheritParams noaa_monthly
#' @param period Character. One of `"monthly"`, `"daily"`, `"hourly"`, or
#'   `"annual"`.
#' @param start_date,end_date Optional character dates bounding the window
#'   for the `"daily"` and `"hourly"` periods. Ignored for `"monthly"` and
#'   `"annual"`, which cover the whole year by construction.
#'
#' @return A data frame. Columns vary by period, but typically include
#'   `station`, a climatological `date` with derived `month`/`day`/`hour`
#'   columns, and normal values for temperature, precipitation, and other
#'   variables.
#'
#' @family weather data
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Monthly normals: twelve rows, values in Fahrenheit and inches
#'   noaa_normals("USW00094728", "monthly")
#'
#'   # Daily normals for January only
#'   noaa_normals("USW00094728", "daily",
#'   start_date = "2020-01-01", end_date = "2020-01-31")
#' })
#' options(op)
#' }
noaa_normals <- function(station, period = "monthly", datatypes = NULL,
                         start_date = NULL, end_date = NULL,
                         include_flags = FALSE, include_location = FALSE,
                         drop_empty = is.null(datatypes),
                         cache = TRUE, refresh = FALSE) {
  period <- match.arg(period, c("monthly", "daily", "hourly", "annual"))

  # The annual normals live under the "annualseasonal" identifier, not
  # "annual", and the daily and hourly datasets reject requests that carry
  # no date window.
  dataset <- switch(
    period,
    monthly = "normals-monthly-1991-2020",
    daily   = "normals-daily-1991-2020",
    hourly  = "normals-hourly-1991-2020",
    annual  = "normals-annualseasonal-1991-2020"
  )

  window <- normals_window(period, start_date, end_date)
  start_date <- window$start_date
  end_date <- window$end_date
  datatypes <- fold_datatypes(datatypes)

  noaa_step("Fetching {period} climate normals")
  # Standard units: a metric request converts some normals and not others
  # (monthly TAVG stays in Fahrenheit) and turns ranges such as DUTR
  # negative, by converting a difference as if it were a temperature.
  df <- noaa_fetch(
    dataset = dataset,
    stations = station,
    start_date = start_date,
    end_date = end_date,
    datatypes = datatypes,
    units = "standard",
    include_flags = include_flags,
    include_location = include_location,
    cache = cache,
    refresh = refresh
  )
  noaa_step_done()

  warn_if_empty(df, station, datatypes)
  if (drop_empty) df <- drop_empty_cols(df)

  if (nrow(df) > 0L && "station" %in% names(df)) {
    df <- df[order(df$station), , drop = FALSE]
    rownames(df) <- NULL
  }
  df
}


#' Date window for a normals request
#'
#' Daily and hourly normals need a window and default to the whole of
#' 2020 (a leap year, so 29 February is included). Monthly and annual
#' normals take none, so any window given is dropped with a warning.
#' @return A list with `start_date` and `end_date`.
#' @noRd
normals_window <- function(period, start_date, end_date) {
  if (!period %in% c("daily", "hourly")) {
    if (!is.null(start_date) || !is.null(end_date)) {
      cli::cli_warn(c(
        paste(
          "{.arg start_date} and {.arg end_date} are ignored for",
          "{.val {period}} normals."
        ),
        "i" = paste(
          "The {.val {period}} dataset covers the full year in one",
          "response."
        )
      ))
    }
    return(list(start_date = NULL, end_date = NULL))
  }

  start_date <- if (is.null(start_date)) {
    "2020-01-01"
  } else {
    validate_date(start_date, "start_date")
  }
  end_date <- if (is.null(end_date)) {
    "2020-12-31"
  } else {
    validate_date(end_date, "end_date", end = TRUE)
  }
  validate_date_range(start_date, end_date)
  list(start_date = start_date, end_date = end_date)
}
