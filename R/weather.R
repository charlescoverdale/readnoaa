#' Daily weather
#'
#' Temperature, rain, snow and wind for each day at one or more weather stations,
#' from NOAA's Global Historical Climatology Network daily (GHCN-Daily).
#'
#' Many stations closed long ago, and some report months late. Check with
#' [noaa_coverage()] before you rely on one.
#'
#' A period of more than a year is fetched one calendar year at a time, which takes
#' about two seconds a year. For long series, [noaa_monthly()] and [noaa_annual()]
#' need one request.
#'
#' @section Missing days:
#' A day on which the station reported nothing has no row. A day with some readings
#' has `NA` for the others. Count the rows before you add up a year of rain.
#'
#' A trace, too little rain or snow to measure, is 0. With `include_flags = TRUE` its
#' first mark is `T`. Central Park had 44 such days of rain in 2024.
#'
#' @section Values that failed a quality check:
#' NOAA runs automatic checks on every value and marks the ones that fail, but
#' still publishes them. This function returns them like any other value. To find
#' them, ask for `include_flags = TRUE`. Each variable then has a second column,
#' such as `tmax_attributes`, with marks separated by commas: the measurement flag,
#' the quality flag and the source. Anything in the second place means that the
#' value failed a check, such as `I` for one that does not agree with the other
#' readings. To remove them:
#'
#' ```r
#' failed <- grepl("^[^,]*,[^,]", x$tmax_attributes)
#' x$tmax[failed] <- NA
#' ```
#'
#' The [GHCN-Daily readme](https://www.ncei.noaa.gov/pub/data/ghcn/daily/readme.txt)
#' lists the flags. Monthly and annual summaries leave these values out.
#'
#' @section What a day is:
#' A day is 24 hours in local time, up to midnight or to the hour at which the
#' station is read. Outside the United States many values come from the Global
#' Summary of the Day (source flag `S`, or `2` for its successor), which is made from
#' hourly reports, generally for a day that ends at midnight UTC. NOAA says that
#' values with the flag `S` may differ a lot from the true daily value, above all for
#' rain.
#'
#' @section Records from other countries:
#' For places outside the United States,
#' [NOAA's documentation](https://www.ncei.noaa.gov/data/daily-summaries/doc/GHCND_documentation.pdf)
#' says that the data are for research, education and other non-commercial use, and
#' that neither they nor anything derived from them may be provided to other users.
#'
#' @param station One or more station IDs, such as `"USW00094728"` for Central Park
#'   in New York. NOAA allows 100 at a time. Find them with [noaa_stations()] or
#'   [noaa_nearby()].
#' @param start_date,end_date First and last day, as `"2024-01-31"` or a `Date`. A
#'   month, such as `"2024-01"`, means its first day in `start_date` and its last
#'   in `end_date`.
#' @param datatypes Codes of the variables you want, such as `c("TMAX", "PRCP")`. The
#'   default, `NULL`, gives everything the station has. A code without data gives a
#'   column of `NA` and a warning. See [noaa_datatypes()].
#' @param units `"metric"` (the default: degrees Celsius, millimetres, metres per
#'   second) or `"standard"` (degrees Fahrenheit, inches, miles per hour).
#' @param include_flags If `TRUE`, add NOAA's flags for each variable.
#' @param include_location If `TRUE`, add the station's latitude, longitude and
#'   elevation in metres.
#' @param drop_empty If `TRUE`, leave out variables without any data. This is the
#'   default unless you name `datatypes`.
#' @param cache If `TRUE` (the default), save each download and use it again. See
#'   [readnoaa-package] for how long.
#' @param refresh If `TRUE`, download again even if there is a saved copy.
#'
#' @return A data frame with one row for each station and day, sorted by both:
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{name}{Name of the station.}
#'   \item{date}{The day, a `Date`.}
#'   \item{prcp, tmax, tmin, ...}{One column of numbers for each variable, named
#'     after its code in lower case.}
#' }
#' If nothing matches, it has no rows, and a warning names the stations.
#' @source NOAA National Centers for Environmental Information,
#'   [GHCN-Daily](https://www.ncei.noaa.gov/products/land-based-station/global-historical-climatology-network-daily).
#' @family weather
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_daily("USW00094728", "2024-01-01", "2024-01-07", c("TMAX", "TMIN"))
#' )
#' options(op)
#' }
noaa_daily <- function(station, start_date, end_date, datatypes = NULL, units = "metric",
                       include_flags = FALSE, include_location = FALSE,
                       drop_empty = is.null(datatypes), cache = TRUE, refresh = FALSE) {
  station <- check_station(station, "USW00094728")
  period  <- check_dates(start_date, end_date)
  ncei_table("daily-summaries", station, calendar_years(period), check_datatypes(datatypes), units,
             include_flags = include_flags, include_location = include_location,
             drop_empty = drop_empty, cache = cache, refresh = refresh)
}

# A period of more than 366 days, cut at the end of each calendar year.
calendar_years <- function(period) {
  start <- as.Date(period$start)
  end   <- as.Date(period$end)
  if (end - start <= 365) return(list(period))
  years  <- as.integer(format(start, "%Y")):as.integer(format(end, "%Y"))
  starts <- pmax(as.Date(paste0(years, "-01-01")), start)
  ends   <- pmin(as.Date(paste0(years, "-12-31")), end)
  Map(function(a, b) list(start = a, end = b), format(starts), format(ends))
}


#' Monthly weather
#'
#' Average temperature, total rain and more than 40 other summaries for each month,
#' from NOAA's Global Summary of the Month.
#'
#' NOAA works these out from [noaa_daily()]. It leaves out values that failed a
#' quality check, and gives no average temperature for a month with more than five
#' days missing, or more than three in a row. A total, such as rain, can leave out up
#' to five days. With `include_flags = TRUE`, the columns ending in `_attributes` show
#' how many days were missing.
#'
#' @inheritSection noaa_daily Records from other countries
#' @inheritParams noaa_daily
#' @return A data frame like that of [noaa_daily()], with one row for each station
#'   and month. `date` is the first day of the month. A month that NOAA has nothing
#'   for has no row. A month that is only partly in the period you ask for is given
#'   whole.
#' @source NOAA National Centers for Environmental Information, Global Summary of the
#'   Month and Global Summary of the Year. How they are made is in the
#'   [description](https://www.ncei.noaa.gov/data/global-summary-of-the-month/doc/GSOM_GSOY_Description_Document_v1.0.2_20200219.pdf).
#' @family weather
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_monthly("USW00094728", "2024-01", "2024-12", c("TAVG", "PRCP"))
#' )
#' options(op)
#' }
noaa_monthly <- function(station, start_date, end_date, datatypes = NULL, units = "metric",
                         include_flags = FALSE, include_location = FALSE,
                         drop_empty = is.null(datatypes), cache = TRUE, refresh = FALSE) {
  station <- check_station(station, "USW00094728")
  period  <- check_dates(start_date, end_date)
  ncei_table("global-summary-of-the-month", station, list(period), check_datatypes(datatypes), units,
             include_flags = include_flags, include_location = include_location,
             drop_empty = drop_empty, cache = cache, refresh = refresh)
}


#' Annual weather
#'
#' Average temperature, total rain and other summaries for each year, from NOAA's
#' Global Summary of the Year.
#'
#' NOAA works these out from the months in [noaa_monthly()]. The average for a year
#' gives every month the same weight, and is missing if a month is missing. Values
#' that failed a quality check are left out.
#'
#' @section Years that do not start in January:
#' Heating degree days (`htdd`) are for a heating season. North of the equator the
#' figure for 2025 is for July 2024 to June 2025, and at Central Park that is 2,387
#' degree days, against 2,567 for the calendar year. South of the equator it is cooling
#' degree days (`cldd`) that run from July to June. For degree days in a calendar year,
#' add up [noaa_monthly()].
#'
#' The columns for the first and last freeze (`fzf0` to `fzf9`) are for a year that
#' starts on 1 August, and hold the temperature on the day, not the date. The date is in
#' the flags: with `include_flags = TRUE`, `"W,1125"` in `fzf0_attributes` means 25
#' November.
#'
#' @section Changes at the station:
#' The figures are not adjusted for changes at the station, such as a new
#' thermometer, a move, or a city that grew around it. A trend can come from any of
#' these.
#'
#' @inheritSection noaa_daily Records from other countries
#' @inheritParams noaa_daily
#' @return A data frame like that of [noaa_daily()], with one row for each station
#'   and year. `date` is 1 January, also for the figures of a year that starts in
#'   another month. A year that NOAA has nothing for has no row. A year that is only
#'   partly in the period you ask for is given whole.
#' @inherit noaa_monthly source
#' @family weather
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_annual("USW00094728", "2015-01-01", "2024-12-31", "TAVG")
#' )
#' options(op)
#' }
noaa_annual <- function(station, start_date, end_date, datatypes = NULL, units = "metric",
                        include_flags = FALSE, include_location = FALSE,
                        drop_empty = is.null(datatypes), cache = TRUE, refresh = FALSE) {
  station <- check_station(station, "USW00094728")
  period  <- check_dates(start_date, end_date)
  ncei_table("global-summary-of-the-year", station, list(period), check_datatypes(datatypes), units,
             include_flags = include_flags, include_location = include_location,
             drop_empty = drop_empty, cache = cache, refresh = refresh)
}


#' Normal weather, 1991 to 2020
#'
#' What is usual at a station for each hour, day or month: NOAA's averages for the
#' thirty years from 1991 to 2020. Most of the stations are in the United States.
#'
#' **Normals are in degrees Fahrenheit and inches**, as NOAA publishes them, with
#' wind in miles per hour and pressure in hectopascals. There is no metric option,
#' because NOAA's service gets some columns wrong: it turns temperature ranges
#' negative. Celsius is `(x - 32) * 5 / 9`, and millimetres are `x * 25.4`.
#'
#' A normal has no year, so `date` is text, such as `"01-31"`. Use the columns
#' `month`, `day` and `hour` to match normals to observations. A normal that NOAA
#' could not work out is `NA`.
#'
#' @inheritParams noaa_daily
#' @param period `"monthly"` (12 rows), `"daily"` (366), `"hourly"` (8,760) or
#'   `"annual"` (one row, with figures for the year and the seasons).
#' @param datatypes Codes of the normals you want, such as `"MLY-TAVG-NORMAL"`. The
#'   default, `NULL`, gives everything the station has.
#' @param start_date,end_date For daily and hourly normals, the part of the year you
#'   want, as dates in any one year. The default is the whole year. For December to
#'   February, ask for the whole year and keep the rows you need.
#' @param include_flags If `TRUE`, add columns that say how complete the record
#'   behind each normal is, and how many years it has.
#'
#' @return A data frame with `station`, `name`, `date`, `month`, `day` and `hour` (as
#'   far as the period has them), and a column for each normal, such as
#'   `mly_tavg_normal`.
#' @source NOAA National Centers for Environmental Information,
#'   [U.S. Climate Normals](https://www.ncei.noaa.gov/products/land-based-station/us-climate-normals).
#' @family weather
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_normals("USW00094728", "monthly", c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
#' )
#' options(op)
#' }
noaa_normals <- function(station, period = "monthly", datatypes = NULL, start_date = NULL,
                         end_date = NULL, include_flags = FALSE, include_location = FALSE,
                         drop_empty = is.null(datatypes), cache = TRUE, refresh = FALSE) {
  station <- check_station(station, "USW00094728")
  period  <- check_choice(period, c("monthly", "daily", "hourly", "annual"), "period")
  if (period %in% c("daily", "hourly")) {
    # 2020 was a leap year, so the daily normals include 29 February.
    dates <- check_dates(start_date, end_date, null_ok = TRUE)
    year  <- unique(substr(unlist(dates), 1L, 4L))
    if (length(year) > 1L) {
      cli::cli_abort(c(
        "{.arg start_date} and {.arg end_date} must be in the same year.",
        "i" = "Normals have no year. For December to February, leave out the dates and keep the rows with
               {.field month} 12, 1 and 2."
      ), call = NULL)
    }
    if (length(year) == 0L) year <- "2020"
    dates <- check_dates(if (is.null(dates$start)) paste0(year, "-01-01") else dates$start,
                         if (is.null(dates$end)) paste0(year, "-12-31") else dates$end)
  } else {
    dates <- list()
    if (!is.null(start_date) || !is.null(end_date)) {
      cli::cli_warn("{.arg start_date} and {.arg end_date} are ignored for {period} normals, which cover the whole year.")
    }
  }
  dataset <- paste0("normals-", if (period == "annual") "annualseasonal" else period, "-1991-2020")
  ncei_table(dataset, station, list(dates), check_datatypes(datatypes), "standard",
             include_flags = include_flags, include_location = include_location,
             drop_empty = drop_empty, cache = cache, refresh = refresh)
}


#' Any dataset from NOAA's data service
#'
#' For datasets without a function of their own, such as hourly weather or
#' observations from ships. [noaa_datasets()] lists the common ones, and what each
#' needs.
#'
#' **Three of them have ended.** NOAA stopped adding to `global-hourly`,
#' `global-summary-of-the-day` and `local-climatological-data` on 29 August 2025. For
#' hourly weather since then use `local-climatological-data-v2`, which is mostly for
#' stations in the United States. For the rest of the world there is the
#' [worldmet](https://CRAN.R-project.org/package=worldmet) package: from this service,
#' NOAA's newest hourly dataset comes without its dates and stations.
#'
#' Station IDs differ between datasets. The daily, monthly and annual summaries, the
#' normals and `local-climatological-data-v2` use IDs such as `"USW00094728"`. The
#' three that have ended use IDs such as `"72505394728"`.
#'
#' @section Times and units:
#' - **`global-hourly` and `global-marine`** have times in UTC. Both editions of
#'   `local-climatological-data` give the station's local standard time, without
#'   daylight saving. R labels it UTC, and a message reminds you. New York is five
#'   hours behind UTC.
#' - **`local-climatological-data`**, both editions: a trace of rain or snow (`T`) is 0,
#'   as in GHCN-Daily. Letters that NOAA adds to a number, such as `s` for suspect, are
#'   removed. In the older edition, metric units are not metric throughout. NOAA leaves
#'   degree days, departures from normal and the heaviest short bursts of rain in
#'   Fahrenheit and inches, and the month's average wind (`awnd`) in miles per hour. Snow
#'   is in centimetres there, and in millimetres in version 2 and [noaa_daily()].
#' - **`global-marine`**: heights of waves and swell are in metres, or feet in standard
#'   units, to the nearest half metre. NOAA sends them as a number of half metres in
#'   both, and readnoaa converts them. Their directions are in tens of degrees, from 1
#'   to 36, with 0 for calm and 37 or 38 for a confused sea. Wind in standard units is in
#'   knots. Other columns, such as `visibility` and `ship_spd`, hold codes that are
#'   explained in the [guide to the format](https://www.ncei.noaa.gov/data/international-comprehensive-ocean-atmosphere/v3/doc/R3.0-imma1_short.pdf).
#' - **`global-summary-of-the-day`**: days are UTC. Metric units are degrees Celsius,
#'   metres per second, kilometres, hectopascals and millimetres. Standard units are
#'   degrees Fahrenheit, knots, miles, inches of mercury and inches. `frshtt` is six
#'   digits, 1 or 0 for fog, rain, snow, hail, thunder and tornado. NOAA leaves out
#'   the thousands digit of station pressure (`stp`), and readnoaa puts it back. A
#'   pressure of exactly 999.9 looks like the missing code and is `NA`, unless
#'   `include_flags = TRUE` shows that it was measured.
#' - **`coop-hourly-precipitation`** is in millimetres, or inches in standard units.
#' - **Normals** are always in degrees Fahrenheit and inches. See [noaa_normals()].
#'   Avoid the older `normals-hourly` (1981 to 2010): NOAA's service sends its
#'   pressure as 1.0 and its percentages ten times too high.
#'
#' @inheritSection noaa_daily Records from other countries
#' @inheritParams noaa_daily
#' @param dataset Name of the dataset, such as `"global-hourly"`.
#' @param station One or more station IDs, or `NULL` for datasets that go by area.
#' @param start_date,end_date First and last day, as in [noaa_daily()]. Most datasets
#'   need them.
#' @param datatypes Codes of the variables you want. `local-climatological-data` (both
#'   editions) and `coop-hourly-precipitation` have codes in mixed case, such as
#'   `"HourlyDryBulbTemperature"`, which must be spelt exactly.
#' @param bbox An area, as `c(south, west, north, east)` in degrees. For an area
#'   across the 180 degree line, west is greater than east, as in
#'   `c(-20, 177, -15, -178)`.
#'
#' @return A data frame with the columns of the dataset, in lower case. `date` is a
#'   `Date`, or a date and time for hourly datasets. Some columns hold NOAA's own
#'   codes as text, such as `tmp` in `global-hourly`, where `"+0228,5"` is 22.8
#'   degrees Celsius with quality code 5.
#' @source NOAA National Centers for Environmental Information,
#'   [Access Data Service](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation).
#' @family weather
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01", "2024-01-07",
#'            datatypes = c("TEMP", "GUST"))
#' )
#' options(op)
#' }
noaa_get <- function(dataset, station = NULL, start_date = NULL, end_date = NULL, datatypes = NULL,
                     bbox = NULL, units = "metric", include_flags = FALSE, include_location = FALSE,
                     drop_empty = is.null(datatypes), cache = TRUE, refresh = FALSE) {
  dataset <- check_text(dataset, "dataset", "global-hourly", several = FALSE)
  station <- check_station(station, "72505394728", null_ok = TRUE)
  period  <- check_dates(start_date, end_date, null_ok = TRUE)
  x <- ncei_table(dataset, station, list(period), check_datatypes(datatypes, dataset), units,
                  check_bbox(bbox), include_flags, include_location, drop_empty, cache, refresh,
                  sorted = FALSE)
  if (dataset %in% LOCAL_DATA) {
    noaa_inform("Times are the station's local standard time, although {.field date} is labelled UTC.")
  }
  x
}
