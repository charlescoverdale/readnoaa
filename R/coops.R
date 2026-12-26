# NOAA CO-OPS tides and water levels
#
# CO-OPS (Center for Operational Oceanographic Products and Services) runs a
# separate API from NCEI: no key, CSV or JSON output, and a hard cap on the
# date range of each request that differs by product. Requests over the cap
# are refused outright rather than truncated, so every call is chunked.

coops_data_url <- "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter"
coops_meta_url <- "https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi"


#' Tide and water-level stations
#'
#' Lists NOAA CO-OPS stations, which are separate from the GHCN-Daily
#' weather stations returned by [noaa_stations()] and use seven-digit IDs
#' such as `"9414290"` (San Francisco). There are three lists:
#'
#' * `"waterlevels"`: around 300 stations with a tide gauge, for observed
#'   water levels from [noaa_water_level()].
#' * `"tidepredictions"`: around 3,500 locations with published tide
#'   predictions from [noaa_tides()]. Harmonic (reference) stations have
#'   their own predictions; subordinate stations derive theirs from a
#'   reference station by time and height offsets.
#' * `"watertemp"`: around 240 stations with a water temperature sensor,
#'   for [noaa_water_temperature()]. Most are also tide gauges.
#'
#' The station list is downloaded once and cached for 30 days.
#'
#' @param type Character. `"waterlevels"` (default), `"tidepredictions"`
#'   or `"watertemp"`.
#' @param text Optional character string to search station names
#'   (case-insensitive, matched literally).
#' @param state Optional character vector of two-letter state or territory
#'   codes, e.g. `c("CA", "OR")`.
#' @param lat,lon Optional numeric. A point to search around. When given,
#'   only stations within `radius_km` are returned, nearest first, with a
#'   `distance_km` column.
#' @param radius_km Numeric. Search radius around `lat`/`lon` in kilometres
#'   (default 50).
#' @param limit Integer. Maximum number of results (default `Inf`).
#' @inheritParams noaa_stations
#'
#' @return A data frame with columns:
#' \describe{
#'   \item{station}{Character. Seven-digit CO-OPS station identifier.}
#'   \item{name}{Character. Station name.}
#'   \item{state}{Character. State or territory code, where given.}
#'   \item{latitude, longitude}{Numeric. Decimal degrees.}
#'   \item{utc_offset}{Numeric. Offset of local standard time from UTC,
#'     in hours.}
#'   \item{tidal}{Logical. (`"waterlevels"` and `"watertemp"` only.)
#'     `FALSE` for Great Lakes gauges, which have no astronomical tide.}
#'   \item{prediction_type}{Character. (`"tidepredictions"` only.)
#'     `"harmonic"` or `"subordinate"`.}
#'   \item{reference_station}{Character. (`"tidepredictions"` only.) The
#'     harmonic station a subordinate station is derived from.}
#'   \item{distance_km}{Numeric. Only when `lat` and `lon` are given.}
#' }
#'
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Tide gauges in California
#'   noaa_tide_stations(state = "CA")
#'
#'   # Prediction stations within 20 km of Sapelo Island, Georgia
#'   noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29,
#'                      radius_km = 20)
#'
#'   # Water temperature sensors in Alaska
#'   noaa_tide_stations("watertemp", state = "AK")
#' })
#' options(op)
#' }
noaa_tide_stations <- function(type = c("waterlevels", "tidepredictions",
                                        "watertemp"),
                               text = NULL, state = NULL, bbox = NULL,
                               lat = NULL, lon = NULL, radius_km = 50,
                               limit = Inf, cache = TRUE, refresh = FALSE) {
  type <- match.arg(type)
  if (xor(is.null(lat), is.null(lon))) {
    cli::cli_abort("Give both {.arg lat} and {.arg lon}, or neither.")
  }
  if (!is.null(lat)) validate_point(lat, lon)

  noaa_step("Fetching CO-OPS station list")
  df <- coops_station_list(type, cache = cache, refresh = refresh)
  noaa_step_done()

  if (!is.null(state)) {
    df <- df[!is.na(df$state) & toupper(df$state) %in% toupper(state), ,
             drop = FALSE]
  }
  if (!is.null(text)) {
    df <- df[match_name(df$name, text, regex = FALSE), , drop = FALSE]
  }
  if (!is.null(bbox)) {
    df <- filter_bbox(df, bbox)
  }
  if (!is.null(lat)) {
    df$distance_km <- round(
      haversine(lat, lon, df$latitude, df$longitude), 2
    )
    df <- df[!is.na(df$distance_km) & df$distance_km <= radius_km, ,
             drop = FALSE]
    df <- df[order(df$distance_km), , drop = FALSE]
  }

  if (is.finite(limit) && nrow(df) > limit) {
    df <- df[seq_len(limit), , drop = FALSE]
  }
  rownames(df) <- NULL
  df
}


#' Tide predictions
#'
#' Returns NOAA's astronomical tide predictions for a CO-OPS station: the
#' height of the tide from the harmonic constituents, with no weather
#' effects. Predictions are available for past and future dates, so this is
#' the function for tide tables and for flagging spring tides ahead of time.
#' For what the water actually did, use [noaa_water_level()].
#'
#' Requests longer than NOAA's per-request limit (one year for 6-minute and
#' hourly predictions, ten years for high/low) are split automatically.
#'
#' Subordinate stations (see `prediction_type` in [noaa_tide_stations()])
#' have high/low predictions only; ask for `"h"` or `"6"` at one of their
#' `reference_station`s instead.
#'
#' Dates are interpreted, and times returned, in UTC. Set `tz` to show the
#' times in local clock time instead: the instants are unchanged, so this is
#' safe across daylight saving changes.
#'
#' @param station Character. A seven-digit CO-OPS station ID (see
#'   [noaa_tide_stations()] with `type = "tidepredictions"`).
#' @param start_date,end_date Character. Start and end dates in
#'   `"YYYY-MM-DD"` or `"YYYY-MM"` format, inclusive. A month means its first
#'   day as a start and its last day as an end.
#' @param interval Character. `"hilo"` (default) for the times and heights
#'   of each high and low tide, `"h"` for hourly, or `"6"` for every six
#'   minutes.
#' @param datum Character. Vertical datum the heights are measured from.
#'   Default `"MLLW"` (mean lower low water, the chart datum in the United
#'   States). Others include `"MSL"`, `"MHHW"`, `"MLW"`, `"MHW"`, `"STND"`
#'   and `"NAVD"`; not every station supports every datum.
#' @param units Character. `"metric"` (default, metres) or `"standard"`
#'   (feet).
#' @param tz Character. Time zone for the `datetime` column, as an Olson
#'   name such as `"America/New_York"`. Default `"UTC"`.
#' @param cache Logical. Cache results locally (default `TRUE`). Predictions
#'   never change, so cached copies do not expire.
#' @inheritParams noaa_monthly
#'
#' @return A data frame with columns:
#' \describe{
#'   \item{station}{Character. Station identifier.}
#'   \item{datetime}{POSIXct. Time of the prediction.}
#'   \item{prediction}{Numeric. Predicted height above `datum`.}
#'   \item{type}{Character. `"H"` or `"L"`, for high or low tide
#'     (`interval = "hilo"` only).}
#' }
#' The `datum` and `units` are stored as attributes.
#'
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # High and low tides at San Francisco for a week
#'   noaa_tides("9414290", "2026-01-01", "2026-01-07")
#'
#'   # Hourly predictions shown in local time
#'   noaa_tides("9414290", "2026-01-01", "2026-01-02", interval = "h",
#'              tz = "America/Los_Angeles")
#' })
#' options(op)
#' }
noaa_tides <- function(station, start_date, end_date,
                       interval = c("hilo", "h", "6"), datum = "MLLW",
                       units = "metric", tz = "UTC", cache = TRUE,
                       refresh = FALSE) {
  interval <- match.arg(interval)
  max_days <- if (interval == "hilo") 3650L else 365L
  params   <- list(product = "predictions", datum = datum)
  if (interval != "6") params$interval <- interval

  df <- coops_fetch_range(
    station, start_date, end_date, params, units,
    max_days = max_days, settled = TRUE, label = "tide predictions",
    cache = cache, refresh = refresh
  )

  coops_finish(df, tz, datum, units)
}


#' Observed water levels
#'
#' Returns water levels measured at a NOAA CO-OPS tide gauge: the actual
#' height of the water, including storm surge and other weather effects.
#' Compare with [noaa_tides()] for the astronomical prediction.
#'
#' Requests longer than NOAA's per-request limit (31 days for 6-minute
#' data, one year for hourly) are split automatically, so a multi-year
#' 6-minute request makes many calls.
#'
#' Recent 6-minute data are preliminary (`quality = "p"`) until NOAA
#' verifies them, usually within a few weeks. Hourly and monthly data are
#' verified products and lag accordingly. Responses whose window ends in the
#' last 60 days are never cached, so preliminary values are not frozen.
#'
#' Dates are interpreted, and times returned, in UTC. Set `tz` to show the
#' times in local clock time instead.
#'
#' @inheritParams noaa_tides
#' @param station Character. A seven-digit CO-OPS station ID (see
#'   [noaa_tide_stations()]).
#' @param interval Character. `"h"` (default) for verified hourly heights,
#'   `"6"` for six-minute observations, or `"monthly"` for monthly means
#'   and tidal datums.
#' @param cache Logical. Cache results locally (default `TRUE`). Cached
#'   copies expire after 30 days (option `readnoaa.cache_days`).
#'
#' @return For `interval = "6"` or `"h"`, a data frame with columns:
#' \describe{
#'   \item{station}{Character. Station identifier.}
#'   \item{datetime}{POSIXct. Time of the observation.}
#'   \item{water_level}{Numeric. Observed height above `datum`.}
#'   \item{sigma}{Numeric. Standard deviation of the 1-second samples used
#'     to compute the value.}
#'   \item{...}{NOAA's data flags: `o_or_i` (count of outliers, or inferred
#'     value), `f` (flat tolerance exceeded), `r` (rate of change
#'     exceeded), `l` (limits exceeded), and for 6-minute data `quality`
#'     (`"v"` verified, `"p"` preliminary).}
#' }
#' For `interval = "monthly"`, one row per month with `station`, `date`
#' (first of the month), and the monthly extremes and tidal datums
#' (`highest`, `mhhw`, `mhw`, `msl`, `mtl`, `mlw`, `mllw`, `lowest`, and
#' others) measured from `datum`.
#'
#' The `datum` and `units` are stored as attributes.
#'
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Hourly water level at San Francisco for January 2025
#'   noaa_water_level("9414290", "2025-01-01", "2025-01-31")
#'
#'   # Monthly mean sea level since 2000
#'   noaa_water_level("9414290", "2000-01-01", "2024-12-31",
#'                    interval = "monthly", datum = "MSL")
#' })
#' options(op)
#' }
noaa_water_level <- function(station, start_date, end_date,
                             interval = c("h", "6", "monthly"),
                             datum = "MLLW", units = "metric", tz = "UTC",
                             cache = TRUE, refresh = FALSE) {
  interval <- match.arg(interval)
  spec <- switch(interval,
    "6"       = list(product = "water_level",   max_days = 31L),
    "h"       = list(product = "hourly_height", max_days = 365L),
    "monthly" = list(product = "monthly_mean",  max_days = 36500L)
  )

  df <- coops_fetch_range(
    station, start_date, end_date,
    params = list(product = spec$product, datum = datum), units = units,
    max_days = spec$max_days, settled = FALSE, label = "water levels",
    cache = cache, refresh = refresh
  )

  coops_finish(df, tz, datum, units)
}


#' Water temperature
#'
#' Returns water temperature measured at a NOAA CO-OPS station. Most
#' sensors sit on tide gauges, near the surface at a pier or dock, so the
#' readings describe nearshore water rather than the open ocean. Find
#' stations with [noaa_tide_stations()] and `type = "watertemp"`.
#'
#' These are the only water temperature data in readnoaa: the GHCN-Daily
#' network behind [noaa_daily()] records air temperature on land.
#'
#' Requests longer than NOAA's per-request limit (31 days for 6-minute
#' data, one year for hourly) are split automatically. The data are not
#' quality-controlled to the standard of verified water levels, so check
#' the flag columns. Missing readings are returned as `NA`. Responses whose
#' window ends in the last 60 days are never cached.
#'
#' @inheritParams noaa_water_level
#' @param station Character. A seven-digit CO-OPS station ID (see
#'   [noaa_tide_stations()] with `type = "watertemp"`).
#' @param interval Character. `"h"` (default) for hourly values or `"6"`
#'   for every six minutes.
#' @param units Character. `"metric"` (default, degrees Celsius) or
#'   `"standard"` (degrees Fahrenheit).
#'
#' @return A data frame with columns:
#' \describe{
#'   \item{station}{Character. Station identifier.}
#'   \item{datetime}{POSIXct. Time of the observation.}
#'   \item{water_temperature}{Numeric. Water temperature.}
#'   \item{x, n, r}{Numeric. NOAA's data flags: 1 if the value exceeded the
#'     sensor's maximum (`x`) or minimum (`n`) limit, or its rate-of-change
#'     tolerance (`r`), otherwise 0.}
#' }
#' The `units` are stored as an attribute.
#'
#' @family tides
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try({
#'   # Hourly water temperature at Valdez, Alaska, for January 2025
#'   noaa_water_temperature("9454240", "2025-01-01", "2025-01-31")
#'
#'   # Six-minute readings in Fahrenheit, shown in local time
#'   noaa_water_temperature("9413450", "2025-07-01", "2025-07-02",
#'                          interval = "6", units = "standard",
#'                          tz = "America/Los_Angeles")
#' })
#' options(op)
#' }
noaa_water_temperature <- function(station, start_date, end_date,
                                   interval = c("h", "6"),
                                   units = "metric", tz = "UTC",
                                   cache = TRUE, refresh = FALSE) {
  interval <- match.arg(interval)
  params <- list(product = "water_temperature")
  if (interval == "h") params$interval <- "h"

  df <- coops_fetch_range(
    station, start_date, end_date, params, units,
    max_days = if (interval == "h") 365L else 31L, settled = FALSE,
    label = "water temperature", cache = cache, refresh = refresh
  )

  coops_finish(df, tz, datum = NULL, units = units)
}


# ---- internals ---------------------------------------------------------------

#' Validate a CO-OPS station ID
#' @noRd
coops_validate_station <- function(station) {
  if (!is.character(station) && !is.numeric(station)) {
    cli::cli_abort("{.arg station} must be a single CO-OPS station ID.")
  }
  station <- trimws(as.character(station))
  if (length(station) != 1L || is.na(station) ||
      !grepl("^[0-9A-Za-z]{7}$", station)) {
    cli::cli_abort(c(
      "{.arg station} must be a single seven-character CO-OPS station ID.",
      "i" = "Find one with {.fn noaa_tide_stations}."
    ))
  }
  station
}


#' Translate readnoaa's units vocabulary to CO-OPS's
#' @noRd
coops_units <- function(units) {
  units <- match.arg(units, c("metric", "standard"))
  if (units == "standard") "english" else "metric"
}


#' Split a date range into consecutive windows of at most `max_days` days
#' @return A list of `c(start, end)` Date pairs.
#' @noRd
coops_chunks <- function(start, end, max_days) {
  starts <- seq(start, end, by = max_days)
  ends   <- pmin(starts + (max_days - 1L), end)
  Map(c, starts, ends)
}


#' Fetch a date range from the data API, chunked to the product's limit
#'
#' @param settled Logical. `TRUE` for products that never change once
#'   published (predictions), which are then cached indefinitely.
#' @return A data frame, possibly empty.
#' @noRd
coops_fetch_range <- function(station, start_date, end_date, params, units,
                              max_days, settled, label, cache, refresh) {
  station    <- coops_validate_station(station)
  start_date <- validate_date(start_date, "start_date")
  end_date   <- validate_date(end_date, "end_date", end = TRUE)
  validate_date_range(start_date, end_date)
  if ("datum" %in% names(params)) {
    if (!is.character(params$datum) || length(params$datum) != 1L ||
        !nzchar(params$datum)) {
      cli::cli_abort(
        "{.arg datum} must be a single string, such as {.val MLLW}."
      )
    }
    params$datum <- toupper(params$datum)
  }
  units_api <- coops_units(units)

  chunks <- coops_chunks(as.Date(start_date), as.Date(end_date), max_days)

  noaa_step("Fetching {label} for station {station}")
  dfs <- lapply(chunks, function(ch) {
    coops_fetch(
      station, ch[1], ch[2], params, units_api,
      settled = settled, cache = cache, refresh = refresh
    )
  })
  noaa_step_done()

  df <- rbind_chunks(dfs)
  if (!nrow(df)) {
    cli::cli_abort(c(
      paste(
        "NOAA CO-OPS returned no {label} for station {.val {station}}",
        "between {start_date} and {end_date}."
      ),
      "i" = paste(
        "The station may not offer this product, or not for these dates.",
        "Check {.fn noaa_tide_stations}."
      )
    ))
  }
  df
}


#' Fetch one window from the CO-OPS data API, with caching
#' @return A parsed data frame. Empty if NOAA reports no data for the window.
#' @noRd
coops_fetch <- function(station, begin, end, params, units_api, settled,
                        cache, refresh) {
  query <- c(
    list(
      station = station,
      begin_date = format(begin, "%Y%m%d"),
      end_date = format(end, "%Y%m%d"),
      units = units_api,
      time_zone = "gmt",
      format = "csv",
      application = "readnoaa"
    ),
    params
  )
  cache_file <- coops_cache_file(query)

  max_age   <- coops_cache_max_age(settled, end)
  cacheable <- cache && max_age > 0

  if (cacheable && !refresh && cache_younger_than(cache_file, max_age)) {
    return(parse_coops_csv(read_cache(cache_file), station))
  }

  resp <- coops_perform(coops_data_url, query)
  body <- coops_check_response(resp, coops_hint(params))
  if (is.null(body)) return(data.frame())

  df <- parse_coops_csv(body, station)
  if (cacheable && nrow(df) > 0L) write_cache(body, cache_file)
  df
}


#' How long a CO-OPS response may be reused, in days
#'
#' Predictions are fixed and never expire. Observations are revised from
#' preliminary to verified for weeks after publication, so a window reaching
#' into the last 60 days is not cached at all (age 0).
#' @noRd
coops_cache_max_age <- function(settled, end) {
  if (settled) return(Inf)
  if (as.numeric(Sys.Date() - end) <= 60) return(0)
  getOption("readnoaa.cache_days", 30)
}


#' Cache path for a CO-OPS data query
#' @noRd
coops_cache_file <- function(query) {
  key <- paste(names(query), unlist(query), sep = "=", collapse = "&")
  file.path(
    noaa_cache_dir(),
    paste0("coops_", query$product, "_", query$station, "_",
           query$begin_date, "_", substr(str_md5(key), 1L, 12L), ".csv")
  )
}


#' Extra advice for a failed request, by product
#'
#' NOAA answers an hourly or six-minute request at a subordinate prediction
#' station with "not a valid station", which sends users looking for the
#' wrong problem.
#' @noRd
coops_hint <- function(params) {
  if (identical(params$product, "predictions") &&
      !identical(params$interval, "hilo")) {
    paste(
      "Subordinate prediction stations offer only",
      "{.code interval = \"hilo\"}. Otherwise check the station ID",
      "and {.arg datum}."
    )
  }
}


#' Send a CO-OPS request with throttling and retries
#' @return An httr2 response. HTTP error statuses are returned, not raised.
#' @noRd
coops_perform <- function(url, query = list()) {
  req <- noaa_request(url)
  if (length(query)) req <- httr2::req_url_query(req, !!!query)
  req <- httr2::req_throttle(req, rate = 5 / 10)
  req <- httr2::req_retry(
    req, max_tries = 3L, backoff = ~ 5,
    is_transient = function(resp) {
      httr2::resp_status(resp) %in% c(429L, 500L, 502L, 503L, 504L)
    }
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  tryCatch(
    httr2::req_perform(req),
    error = function(e) {
      cli::cli_abort(c(
        "Failed to connect to the NOAA CO-OPS API.",
        "i" = "Check your internet connection or try again later.",
        "x" = "Original error: {conditionMessage(e)}"
      ))
    }
  )
}


#' Is a cached file present and no older than `max_age` days?
#' @noRd
cache_younger_than <- function(path, max_age) {
  if (!file.exists(path)) return(FALSE)
  age <- as.numeric(difftime(Sys.time(), file.info(path)$mtime,
                             units = "days"))
  !is.na(age) && age <= max_age
}


#' Validate a CO-OPS data response
#'
#' CO-OPS reports problems four ways, all verified against the live API:
#'
#' * HTTP 400 with a JSON body: unknown station, or a product the station
#'   does not offer (subordinate stations have only high/low predictions).
#' * HTTP 200 with a bare sentence and no header: bad datum, range too long.
#' * HTTP 200 with a CSV header then a sentence: "No data was found" for the
#'   window, or "No Predictions data was found ... Datum" for a bad datum on
#'   predictions.
#'
#' "No data was found" is not an error for a single chunk, because a long
#' request can start before a station opened or cross a gap.
#'
#' @param hint Character. Extra advice for an HTTP 400.
#' @return Character CSV body, or `NULL` if NOAA reports no data.
#' @noRd
coops_check_response <- function(resp, hint = NULL) {
  status <- httr2::resp_status(resp)
  body   <- tryCatch(httr2::resp_body_string(resp), error = function(e) "")
  if (status >= 400L) coops_abort_http(status, body, hint)

  lines <- trimws(strsplit(body, "\n", fixed = TRUE)[[1]])
  lines <- lines[nzchar(lines)]
  if (!length(lines)) return(NULL)

  has_header <- grepl("^(Date Time|Year)", lines[1])
  if (has_header && any(grepl("^[0-9]", lines[-1]))) return(body)

  msg <- paste(if (has_header) lines[-1] else lines, collapse = " ")
  if (!nzchar(msg) || grepl("No data was found", msg, fixed = TRUE)) {
    return(NULL)
  }
  cli::cli_abort(c(
    "NOAA CO-OPS rejected the request.",
    "x" = coops_error_detail(msg),
    if (!is.null(hint)) c("i" = hint)
  ))
}


#' Raise an error for an HTTP error status from CO-OPS
#' @noRd
coops_abort_http <- function(status, body, hint = NULL) {
  detail <- coops_error_detail(body)
  if (grepl("Datum", detail, fixed = TRUE)) {
    hint <- "Set {.arg datum} to one of the values listed."
  } else if (grepl("^There is no .* for the station", detail)) {
    hint <- paste(
      "The station does not use this {.arg datum}. Great Lakes gauges use",
      "{.val IGLD} (height above sea level) or {.val LWD} (chart datum)."
    )
  }
  if (is.null(hint)) {
    hint <- "Check the station ID with {.fn noaa_tide_stations}."
  }
  cli::cli_abort(
    c("NOAA CO-OPS API returned HTTP {status}.", "x" = detail, "i" = hint),
    call = NULL
  )
}


#' Pull a readable message out of a CO-OPS error body
#' @noRd
coops_error_detail <- function(body) {
  m <- regmatches(body, regexpr('"message"\\s*:\\s*"[^"]*"', body))
  if (length(m)) {
    return(trimws(sub('"$', "", sub('^"message"\\s*:\\s*"', "", m))))
  }
  msg <- trimws(gsub("\\s+", " ", body))
  if (nzchar(msg)) substr(msg, 1L, 300L) else "No detail given."
}


#' Parse a CO-OPS CSV body
#'
#' Columns are read as character, then the timestamp becomes POSIXct (UTC)
#' or, for monthly means, a Date, and every other column except the flag
#' and type columns becomes numeric.
#' @noRd
parse_coops_csv <- function(csv_text, station) {
  df <- tryCatch(
    utils::read.csv(text = csv_text, colClasses = "character",
                    strip.white = TRUE),
    error = function(e) NULL
  )
  if (is.null(df) || !nrow(df)) return(data.frame())

  names(df) <- clean_names(names(df))
  names(df)[names(df) == "o_or_i_for_verified"] <- "o_or_i"
  names(df)[names(df) == "i"] <- "o_or_i"

  raw_time <- if ("date_time" %in% names(df)) df$date_time
  df$date_time <- NULL

  keep_chr <- c("type", "quality")
  for (col in setdiff(names(df), keep_chr)) {
    df[[col]] <- suppressWarnings(as.numeric(df[[col]]))
  }

  if (!is.null(raw_time)) {
    # Times were requested in GMT.
    when <- as.POSIXct(raw_time, format = "%Y-%m-%d %H:%M", tz = "UTC")
    df <- cbind(data.frame(station = station, datetime = when,
                           stringsAsFactors = FALSE), df)
  } else if (all(c("year", "month") %in% names(df))) {
    date <- as.Date(sprintf("%04d-%02d-01", as.integer(df$year),
                            as.integer(df$month)))
    df$year <- NULL
    df$month <- NULL
    if ("inferred" %in% names(df)) df$inferred <- df$inferred == 1
    df <- cbind(data.frame(station = station, date = date,
                           stringsAsFactors = FALSE), df)
  }
  df
}


#' Order, set the display time zone, and attach datum and units
#' @param datum Character, or `NULL` for products with no vertical datum.
#' @noRd
coops_finish <- function(df, tz, datum, units) {
  time_col <- if ("datetime" %in% names(df)) "datetime" else "date"
  df <- df[order(df[[time_col]]), , drop = FALSE]
  df <- df[!duplicated(df[[time_col]]), , drop = FALSE]
  rownames(df) <- NULL

  if (time_col == "datetime") {
    if (!is.character(tz) || length(tz) != 1L ||
        !(tz %in% c("UTC", OlsonNames()))) {
      cli::cli_abort(c(
        "{.arg tz} must be a time zone name such as {.val America/New_York}.",
        "i" = "See {.fn OlsonNames}."
      ))
    }
    attr(df$datetime, "tzone") <- tz
  }

  if (!is.null(datum)) attr(df, "datum") <- toupper(datum)
  attr(df, "units") <- units
  df
}


# ---- station metadata --------------------------------------------------------

#' Download (or read from cache) the CO-OPS station list
#' @noRd
coops_station_list <- function(type, cache = TRUE, refresh = FALSE) {
  cache_file <- file.path(noaa_cache_dir(), paste0("coops_stations_", type,
                                                   ".json"))
  max_age <- getOption("readnoaa.cache_days", 30)

  body <- NULL
  if (cache && !refresh && cache_younger_than(cache_file, max_age)) {
    body <- read_cache(cache_file)
  }

  if (is.null(body)) {
    resp <- coops_perform(
      file.path(coops_meta_url, "stations.json"), list(type = type)
    )
    status <- httr2::resp_status(resp)
    body <- tryCatch(httr2::resp_body_string(resp), error = function(e) "")
    if (status >= 400L || !grepl('"stations"', body, fixed = TRUE)) {
      cli::cli_abort(c(
        "Could not download the CO-OPS station list (HTTP {status}).",
        "i" = "Try again later."
      ))
    }
    df <- parse_coops_stations(body, type)
    if (cache) write_cache(body, cache_file)
    return(df)
  }

  parse_coops_stations(body, type)
}


#' Parse the CO-OPS station list without a JSON dependency
#'
#' Every station object carries each top-level key exactly once, and the
#' nested objects inside a station hold only a `self` link, so pulling each
#' key's values in document order lines them up station by station. The
#' counts are checked against the advertised total before anything is
#' returned, so a format change fails loudly rather than misaligning rows.
#' @noRd
parse_coops_stations <- function(body, type) {
  n <- as.integer(sub('.*"count"\\s*:\\s*([0-9]+).*', "\\1",
                      substr(body, 1L, 200L)))

  ids <- json_values(body, "id")
  if (is.na(n) || length(ids) != n) {
    cli::cli_abort(c(
      "Could not read the CO-OPS station list.",
      "i" = paste(
        "The format may have changed. Please report it at",
        "{.url https://github.com/charlescoverdale/readnoaa/issues}."
      )
    ))
  }

  get <- function(key) {
    v <- json_values(body, key)
    if (length(v) != n) return(rep(NA_character_, n))
    v
  }

  df <- data.frame(
    station    = ids,
    name       = get("name"),
    state      = get("state"),
    latitude   = suppressWarnings(as.numeric(get("lat"))),
    longitude  = suppressWarnings(as.numeric(get("lng"))),
    utc_offset = suppressWarnings(as.numeric(get("timezonecorr"))),
    stringsAsFactors = FALSE
  )
  df$state[!is.na(df$state) & !nzchar(df$state)] <- NA_character_

  if (type %in% c("waterlevels", "watertemp")) {
    df$tidal <- get("tidal") == "true"
  } else {
    kind <- get("type")
    df$prediction_type <- unname(
      c(R = "harmonic", S = "subordinate")[kind]
    )
    ref <- get("reference_id")
    ref[!is.na(ref) & !nzchar(ref)] <- NA_character_
    df$reference_station <- ref
  }

  df[order(df$station), , drop = FALSE]
}


#' Extract every scalar value of a key from a JSON text, in document order
#'
#' Handles string, number, boolean and null values. Strings are unescaped
#' for the common JSON escapes. `null` becomes `NA`.
#' @noRd
json_values <- function(body, key) {
  pattern <- paste0(
    '"', key, '"\\s*:\\s*("(?:[^"\\\\]|\\\\.)*"|-?[0-9.eE+-]+|true|false|null)'
  )
  m <- regmatches(body, gregexpr(pattern, body, perl = TRUE))[[1]]
  v <- sub(paste0('^"', key, '"\\s*:\\s*'), "", m, perl = TRUE)
  v[v == "null"] <- NA_character_
  is_str <- !is.na(v) & startsWith(v, '"')
  s <- substr(v[is_str], 2L, nchar(v[is_str]) - 1L)
  s <- vapply(s, json_unescape, character(1), USE.NAMES = FALSE)
  v[is_str] <- s
  v
}


#' Unescape one JSON string body (without its surrounding quotes)
#' @noRd
json_unescape <- function(x) {
  if (!grepl("\\", x, fixed = TRUE)) return(x)
  u <- gregexpr("\\\\u[0-9A-Fa-f]{4}", x)
  regmatches(x, u) <- list(vapply(
    regmatches(x, u)[[1]],
    function(code) intToUtf8(strtoi(substr(code, 3L, 6L), 16L)),
    character(1)
  ))
  x <- gsub('\\\\(["/])', "\\1", x)
  gsub("\\\\", "\\", x, fixed = TRUE)
}
