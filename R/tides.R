#' Find tide stations
#'
#' Search the stations of NOAA's Center for Operational Oceanographic Products and
#' Services (CO-OPS). They are not the weather stations of [noaa_stations()], and
#' have IDs of seven digits, such as `"9414290"` for San Francisco.
#'
#' There are three lists:
#' - `"waterlevels"`: stations with a gauge, for [noaa_water_level()].
#' - `"tidepredictions"`: places with a tide table, for [noaa_tides()]. There are
#'   many more of these, some of them in the Caribbean, Mexico and the Pacific. A `"harmonic"` station has predictions of its own. A
#'   `"subordinate"` one has high and low tides only, worked out from those of its
#'   `reference_station`.
#' - `"watertemp"`: stations with a thermometer in the water, for
#'   [noaa_water_temperature()].
#'
#' @inheritParams noaa_stations
#' @inheritParams noaa_nearby
#' @param type `"waterlevels"`, `"tidepredictions"` or `"watertemp"`.
#' @param state One or more codes of a state or territory, such as `c("CA", "OR")`.
#'   The list has no code for some, such as the gauge on Guam: find those by name or
#'   place.
#' @param lat,lon A point, in degrees, to find the stations within `radius_km` of it,
#'   nearest first.
#' @param limit The most stations to return.
#'
#' @return A data frame with one row for each station:
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{name, state}{Name, and code of the state or territory.}
#'   \item{latitude, longitude}{Position in degrees.}
#'   \item{utc_offset}{Hours between local standard time and UTC.}
#'   \item{tidal}{For `"waterlevels"` and `"watertemp"`: `FALSE` where there is no
#'     tide, as on the Great Lakes.}
#'   \item{prediction_type, reference_station}{For `"tidepredictions"`: see above.}
#'   \item{distance_km}{If you gave a point.}
#' }
#' If no station matches, it has no rows.
#' @source NOAA CO-OPS, [Metadata API](https://api.tidesandcurrents.noaa.gov/mdapi/prod/).
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_tide_stations(state = "CA"))
#' options(op)
#' }
noaa_tide_stations <- function(type = "waterlevels", text = NULL, state = NULL, bbox = NULL,
                               lat = NULL, lon = NULL, radius_km = 50, limit = Inf,
                               cache = TRUE, refresh = FALSE) {
  type  <- check_choice(type, c("waterlevels", "tidepredictions", "watertemp"), "type")
  text  <- check_text(text, "text", "Boston", several = FALSE, null_ok = TRUE)
  state <- check_text(state, "state", "CA", null_ok = TRUE)
  bbox  <- check_bbox(bbox)
  near  <- !is.null(lat) || !is.null(lon)
  if (near) check_point(lat, lon, radius_km)
  check_number(limit, "limit", 0, Inf)
  check_flags(cache = cache, refresh = refresh)

  x <- read_coops_stations(noaa_download(
    COOPS_LIST, list(type = type), paste0("coops_stations_", type, ".json"),
    getOption("readnoaa.cache_days", 30),
    check = function(reply) {
      if (reply$status != 200L) noaa_no_reply("the website answered with an error (HTTP {reply$status})")
      if (is.null(read_coops_stations(reply$text, type))) noaa_changed()
      reply$text
    },
    what = "the list of tide stations", cache = cache, refresh = refresh
  ), type)

  if (!is.null(state)) x <- x[toupper(x$state) %in% toupper(state), ]
  if (!is.null(text)) x <- x[name_matches(x$name, text, regex = FALSE), ]
  if (!is.null(bbox)) x <- x[in_box(x, bbox), ]
  if (near) {
    x$distance_km <- round(distance_km(lat, lon, x$latitude, x$longitude), 2)
    x <- x[x$distance_km <= radius_km, ]
    x <- x[order(x$distance_km), ]
  }
  first_rows(x, limit)
}


#' Tide predictions
#'
#' The height of the tide that the sun and the moon should cause, for any date, past
#' or future. This is what a tide table shows. Wind and air pressure also move the
#' water: [noaa_water_level()] gives the level that was measured.
#'
#' A long period is split into several requests, about one every two seconds: one for
#' each two years of high and low tides, and one for each year of the rest.
#'
#' @param station One station ID, such as `"9414290"` for San Francisco. Find it with
#'   [noaa_tide_stations()].
#' @param start_date,end_date First and last day **in UTC**, as `"2024-01-31"` or a
#'   `Date`. A month, such as `"2024-01"`, means its first day in `start_date` and
#'   its last in `end_date`.
#' @param interval `"hilo"` for the time and height of each high and low tide, `"h"`
#'   for every hour, or `"6"` for every six minutes.
#' @param datum The level that heights are measured from. The default is `"MLLW"`,
#'   mean lower low water, which NOAA's tide tables use. Others are `"MSL"` (mean sea
#'   level), `"MHHW"`, `"MHW"`, `"MLW"`, `"STND"` and `"NAVD"`. The Great Lakes use
#'   `"IGLD"` or `"LWD"`. Not every station has every one, and
#'   [NOAA explains them](https://tidesandcurrents.noaa.gov/datum_options.html).
#' @param units `"metric"` (metres, or degrees Celsius) or `"standard"` (feet, or
#'   degrees Fahrenheit).
#' @param tz Time zone in which to show the times, such as `"America/New_York"`. The
#'   default is UTC. It does not change which days are fetched. See [OlsonNames()].
#' @param cache If `TRUE` (the default), save each download and use it again. See
#'   [readnoaa-package] for how long.
#' @param refresh If `TRUE`, download again even if there is a saved copy.
#'
#' @return A data frame with one row for each prediction. The attributes `datum` and
#'   `units` say what the heights are.
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{datetime}{Time, a `POSIXct`.}
#'   \item{prediction}{Height.}
#'   \item{type}{`"H"` for a high tide or `"L"` for a low one, with
#'     `interval = "hilo"`.}
#' }
#' @source NOAA CO-OPS, [Data API](https://api.tidesandcurrents.noaa.gov/api/prod/).
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(
#'   noaa_tides("9414290", "2026-01-01", "2026-01-03", tz = "America/Los_Angeles")
#' )
#' options(op)
#' }
noaa_tides <- function(station, start_date, end_date, interval = "hilo", datum = "MLLW",
                       units = "metric", tz = "UTC", cache = TRUE, refresh = FALSE) {
  interval <- check_choice(interval, c("hilo", "h", "6"), "interval")
  # NOAA allows ten years of high and low tides at a time, but needs about a second
  # for each, and its server gives up after ten (HTTP 504).
  coops_table(
    station, start_date, end_date, list(product = "predictions", datum = datum),
    interval = if (interval != "6") interval, max_days = if (interval == "hilo") 730 else 365,
    column = "prediction", what = "tide predictions", units, tz, cache, refresh
  )
}


#' Measured water levels
#'
#' The height of the water at a tide gauge, including storm surges and everything
#' else that the tide table does not know about.
#'
#' A long period is split into several requests, about one every two seconds: one for
#' each year of hourly data, and one for each month of six-minute data.
#'
#' @section Which values to trust:
#' NOAA checks its measurements each month. The hourly and monthly levels have been
#' checked. Recent six-minute levels have not, and may change: they have `"p"`
#' (preliminary) in the column `quality` until NOAA has verified them (`"v"`). Values
#' that raised a flag are returned like the others. A missing reading is `NA`, or has
#' no row. If NOAA has nothing for a whole part of the period, a warning says which.
#'
#' @inheritParams noaa_tides
#' @param interval `"h"` for every hour, `"6"` for every six minutes, or `"monthly"`
#'   for the average and extreme levels of each month.
#'
#' @return A data frame with one row for each measurement. The attributes `datum` and
#'   `units` say what the heights are.
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{datetime}{Time, a `POSIXct`.}
#'   \item{water_level}{Height.}
#'   \item{sigma}{Standard deviation of the one-second readings behind the value.}
#'   \item{o_or_i}{For six-minute data, how many of those readings were more than
#'     three `sigma` from the average. For verified data, 1 if NOAA inferred the
#'     value.}
#'   \item{f, r, l}{1 if the water did not move at all for too long, changed too
#'     fast, or went beyond the expected highest or lowest level.}
#'   \item{quality}{`"p"` or `"v"`, for six-minute data.}
#' }
#' With `interval = "monthly"` there is one row for each month that NOAA has, with
#' `date` (its first day), the highest and lowest level, and averages such as `msl`
#' (mean sea level), `mhhw` and `mllw` (mean higher high and lower low water).
#' `inferred` is `TRUE` if NOAA inferred the values.
#' @inherit noaa_tides source
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_water_level("9414290", "2025-01-01", "2025-01-02"))
#' try(
#'   noaa_water_level("9414290", "2025-01", "2025-12", interval = "monthly", datum = "MSL")
#' )
#' options(op)
#' }
noaa_water_level <- function(station, start_date, end_date, interval = "h", datum = "MLLW",
                             units = "metric", tz = "UTC", cache = TRUE, refresh = FALSE) {
  interval <- check_choice(interval, c("h", "6", "monthly"), "interval")
  product  <- c(h = "hourly_height", "6" = "water_level", monthly = "monthly_mean")[[interval]]
  max_days <- c(h = 365, "6" = 31, monthly = 36500)[[interval]]
  coops_table(
    station, start_date, end_date, list(product = product, datum = datum), interval = NULL,
    max_days, column = if (interval == "monthly") "msl" else "water_level",
    what = "water levels", units, tz, cache, refresh
  )
}


#' Water temperature
#'
#' The temperature of the water at a NOAA station, most often at a pier or in a
#' harbour, so it may differ from the open sea.
#'
#' A long period is split into several requests, about one every two seconds: one for
#' each year of hourly data, and one for each month of six-minute data. A missing reading is
#' `NA`, or has no row. If NOAA has nothing for a whole part of the period, a warning
#' says which.
#'
#' @inheritParams noaa_tides
#' @param interval `"h"` for the reading on each hour, or `"6"` for every six
#'   minutes.
#'
#' @return A data frame with one row for each reading. The attribute `units` says
#'   what the temperatures are.
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{datetime}{Time, a `POSIXct`.}
#'   \item{water_temperature}{Temperature.}
#'   \item{x, n, r}{1 if the value was above the highest or below the lowest that
#'     NOAA expects, or changed too fast. Such values are returned like the others.}
#' }
#' @inherit noaa_tides source
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_water_temperature("9454240", "2025-01-01", "2025-01-02"))
#' options(op)
#' }
noaa_water_temperature <- function(station, start_date, end_date, interval = "h",
                                   units = "metric", tz = "UTC", cache = TRUE,
                                   refresh = FALSE) {
  interval <- check_choice(interval, c("h", "6"), "interval")
  coops_table(
    station, start_date, end_date, list(product = "water_temperature"),
    interval = if (interval == "h") "h", max_days = if (interval == "h") 365 else 31,
    column = "water_temperature", what = "water temperatures", units, tz, cache, refresh
  )
}


# Requests ----------------------------------------------------------------------

# The three functions above in one. A request is for `max_days` at most.
# `column` is the one that must be in the reply.
coops_table <- function(station, start_date, end_date, params, interval, max_days, column,
                        what, units, tz, cache, refresh) {
  if (is.numeric(station)) station <- as.character(station)
  station <- check_text(station, "station", "9414290", several = FALSE)
  if (!grepl("^[0-9A-Za-z]{7}$", station)) {
    cli::cli_abort(c(
      "{.arg station} must be an ID of seven digits, such as {.val 9414290}.",
      "x" = "You gave {.val {station}}.", "i" = "Find one with {.fn noaa_tide_stations}."
    ), call = NULL)
  }
  period <- check_dates(start_date, end_date)
  units  <- check_units(units)
  check_flags(cache = cache, refresh = refresh)
  datum <- params$datum
  if ("datum" %in% names(params)) {
    datum <- params$datum <- toupper(check_text(datum, "datum", "MLLW", several = FALSE))
  }
  if (!is.character(tz) || length(tz) != 1L || !tz %in% c("UTC", OlsonNames())) {
    cli::cli_abort("{.arg tz} must be a time zone such as {.val America/New_York}. See {.run OlsonNames()}.", call = NULL)
  }

  starts <- seq(as.Date(period$start), as.Date(period$end), by = max_days)
  ends   <- pmin(starts + max_days - 1, as.Date(period$end))
  tables <- lapply(seq_along(starts), function(i) {
    query <- c(
      list(station = station, begin_date = format(starts[i], "%Y%m%d"),
           end_date = format(ends[i], "%Y%m%d"),
           units = if (units == "standard") "english" else "metric",
           time_zone = "gmt", format = "csv", application = "readnoaa"),
      params, if (!is.null(interval)) list(interval = interval)
    )
    read_coops(coops_text(query, ends[i], column, what, cache, refresh), station)
  })

  empty <- vapply(tables, nrow, 1L) == 0L
  if (all(empty)) {
    cli::cli_abort(c(
      "NOAA has no {what} for station {.val {station}} from {period$start} to {period$end}.",
      "i" = "Check the station with {.fn noaa_tide_stations}, and the dates."
    ), call = NULL)
  }
  if (any(empty)) {
    gaps <- paste(starts[empty], "to", ends[empty])
    cli::cli_warn("NOAA has no {what} for station {.val {station}} from {gaps}.", call = NULL)
  }

  x <- stack(tables)
  time <- if (is.null(x$datetime)) "date" else "datetime"
  x <- x[order(x[[time]]), ]
  x <- x[!duplicated(x[[time]]), ]
  rownames(x) <- NULL
  if (time == "datetime") attr(x$datetime, "tzone") <- tz
  attr(x, "datum") <- datum
  attr(x, "units") <- units
  x
}

# The text of one reply, "" if NOAA has nothing for those dates.
coops_text <- function(query, end, column, what, cache, refresh) {
  # Predictions do not change. Measurements do until NOAA has checked them, so a
  # copy made within 60 days of the last day is only for when the site is down.
  max_age <- Inf
  if (query$product != "predictions") {
    max_age <- min(getOption("readnoaa.cache_days", 30), as.numeric(Sys.Date() - end) - 60)
  }
  request <- paste(names(query), unlist(query), sep = "=", collapse = "&")
  file    <- cache_name(paste("coops", query$product, query$station, query$begin_date, sep = "_"),
                        request, ".csv")
  noaa_download(COOPS_DATA, query, file, max_age,
                check = function(reply) check_coops(reply, column, query),
                what = what, cache = cache, refresh = refresh, keep = has_rows)
}

# CO-OPS says no in four ways: HTTP 400 with a message in JSON, or HTTP 200 with a
# sentence, with or without the header of a table above it.
check_coops <- function(reply, column, query) {
  lines  <- trimws(strsplit(reply$text, "\n", fixed = TRUE)[[1L]])
  lines  <- lines[nzchar(lines)]
  header <- length(lines) > 0L && grepl("^(Date Time|Year)\\s*,", lines[1L])
  if (reply$status == 200L && header && any(grepl("^[0-9]", lines[-1L]))) {
    if (!column %in% column_name(strsplit(lines[1L], ",")[[1L]])) noaa_changed()
    return(reply$text)
  }

  told <- regmatches(reply$text, regexpr('"message"\\s*:\\s*"[^"]*"', reply$text))
  if (length(told) == 1L) {
    told <- trimws(sub('"$', "", sub('^"message"\\s*:\\s*"', "", told)))
  } else {
    told <- paste(if (header) lines[-1L] else lines, collapse = " ")
  }
  if (!header && (!nzchar(told) || startsWith(told, "<"))) {
    if (reply$status == 200L) noaa_changed()
    noaa_no_reply("the website answered with an error (HTTP {reply$status})")
  }
  if (!nzchar(told) || grepl("No data was found", told, fixed = TRUE)) return("")

  advice <- if (grepl("^There is no .* for the station", told)) {
    "This station does not have that {.arg datum}. On the Great Lakes, use {.val IGLD} (height above sea level) or {.val LWD} (the level of the charts)."
  } else if (grepl("supported Datum", told, fixed = TRUE)) {
    "Set {.arg datum} to one of those listed."
  } else if (query$product == "predictions" && !identical(query$interval, "hilo")) {
    "Subordinate stations have only {.code interval = \"hilo\"}. Otherwise, check the station ID and {.arg datum}."
  } else if (grepl("Datum", told, fixed = TRUE)) {
    "Try again in a minute: NOAA sometimes gives this answer by mistake. Then try another {.arg datum}, or check the station ID with {.fn noaa_tide_stations}."
  } else {
    "Check the station ID with {.fn noaa_tide_stations}."
  }
  told <- substr(gsub("\\s+", " ", told), 1L, 300L)
  cli::cli_abort(c("NOAA refused this request for {.val {query$station}}.", "x" = "{told}", "i" = advice),
                 call = NULL)
}

# A reply as a data frame. Times were asked for in UTC.
read_coops <- function(text, station) {
  if (!nzchar(text)) return(data.frame())
  x <- utils::read.csv(text = text, colClasses = "character", strip.white = TRUE, check.names = FALSE)
  names(x) <- column_name(names(x))
  names(x)[names(x) %in% c("i", "o_or_i_for_verified")] <- "o_or_i"

  lost <- list()
  for (column in setdiff(names(x), c("date_time", "type", "quality"))) {
    figure <- suppressWarnings(as.numeric(x[[column]]))
    lost[[column]] <- x[[column]][is.na(figure) & !is.na(x[[column]]) & nzchar(x[[column]])]
    x[[column]] <- figure
  }
  warn_lost(lost)

  if (is.null(x$date_time)) {
    time <- data.frame(date = as.Date(sprintf("%04.0f-%02.0f-01", x$year, x$month), format = "%Y-%m-%d"))
    if (!is.null(x$inferred)) x$inferred <- x$inferred != 0  # 1, and 11 in a few months
  } else {
    time <- data.frame(datetime = as.POSIXct(x$date_time, format = "%Y-%m-%d %H:%M", tz = "UTC"))
  }
  if (anyNA(time)) {
    cli::cli_abort(c(
      "NOAA has changed how it writes times, and readnoaa cannot read them.",
      "i" = "Please report it at {.url {NOAA_ISSUES}}."
    ), call = NULL)
  }
  cbind(station = station, time, x[setdiff(names(x), c("date_time", "year", "month"))])
}


# The list of stations ----------------------------------------------------------

# Every station in the JSON has each key once, so the values of a key line up station
# by station. NULL if the number of any of them is not the number of stations that
# NOAA gives at the top.
read_coops_stations <- function(text, type) {
  count <- regmatches(text, regexpr('"count"\\s*:\\s*[0-9]+', text))
  count <- as.integer(sub(".*:", "", count))
  keys  <- c(station = "id", name = "name", state = "state", latitude = "lat", longitude = "lng",
             utc_offset = "timezonecorr")
  keys  <- c(keys, if (type == "tidepredictions") {
    c(prediction_type = "type", reference_station = "reference_id")
  } else {
    c(tidal = "tidal")
  })
  x <- lapply(keys, function(key) json_values(text, key))
  if (length(count) != 1L || count == 0L || any(lengths(x) != count)) return(NULL)

  x <- as.data.frame(x)
  for (column in c("latitude", "longitude", "utc_offset")) {
    x[[column]] <- suppressWarnings(as.numeric(x[[column]]))
  }
  if (anyNA(x[c("latitude", "longitude")])) return(NULL)
  x$state[!nzchar(x$state)] <- NA
  if (type == "tidepredictions") {
    x$prediction_type <- unname(c(R = "harmonic", S = "subordinate")[x$prediction_type])
    x$reference_station[!nzchar(x$reference_station)] <- NA
  } else {
    x$tidal <- x$tidal == "true"
  }
  x[order(x$station), ]
}

# Every value of a key in a JSON text, in order. null is NA.
json_values <- function(text, key) {
  value <- '("(?:[^"\\\\]|\\\\.)*"|-?[0-9.eE+-]+|true|false|null)'
  found <- regmatches(text, gregexpr(paste0('"', key, '"\\s*:\\s*', value), text, perl = TRUE))[[1L]]
  found <- sub(paste0('^"', key, '"\\s*:\\s*'), "", found, perl = TRUE)
  found[found == "null"] <- NA
  vapply(gsub('^"|"$', "", found), json_unescape, "", USE.NAMES = FALSE)
}

json_unescape <- function(x) {
  if (is.na(x) || !grepl("\\", x, fixed = TRUE)) return(x)
  codes <- regmatches(x, gregexpr("\\\\u[0-9A-Fa-f]{4}", x))[[1L]]
  for (code in unique(codes)) {
    x <- gsub(code, intToUtf8(strtoi(substr(code, 3L, 6L), 16L)), x, fixed = TRUE)
  }
  gsub("\\\\(.)", "\\1", x)
}
