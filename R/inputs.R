# Checks of what the user typed. Each stops with a message that names the
# argument and says what is allowed.

check_text <- function(x, arg, example, several = TRUE, null_ok = FALSE) {
  if (null_ok && is.null(x)) return(NULL)
  ok <- is.character(x) && length(x) > 0L && !anyNA(x) &&
    all(nzchar(trimws(x))) && (several || length(x) == 1L)
  if (!ok) {
    cli::cli_abort(
      "{.arg {arg}} must be {if (several) 'one or more pieces' else 'a single piece'} of text, such as {.val {example}}.",
      call = NULL
    )
  }
  trimws(x)
}

# Station IDs of the weather datasets: in capitals, and each one once.
check_station <- function(station, example, several = TRUE, null_ok = FALSE) {
  station <- check_text(station, "station", example, several, null_ok)
  if (is.null(station)) NULL else unique(toupper(station))
}

check_choice <- function(x, choices, arg) {
  hit <- if (length(x) == 1L) match(tolower(as.character(x)), choices) else NA
  if (is.na(hit)) {
    cli::cli_abort(c(
      "{.arg {arg}} must be one of {.or {.val {choices}}}.",
      "x" = "You gave {.val {x}}."
    ), call = NULL)
  }
  choices[[hit]]
}

check_units <- function(units) {
  check_choice(units, c("metric", "standard"), "units")
}

# Each argument must be TRUE or FALSE: check_flags(cache = cache).
check_flags <- function(...) {
  flags <- list(...)
  for (arg in names(flags)) {
    if (!isTRUE(flags[[arg]]) && !isFALSE(flags[[arg]])) {
      cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = NULL)
    }
  }
}

check_number <- function(x, arg, from, to) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < from || x > to) {
    range <- if (is.finite(to)) paste(" from", from, "to", to) else paste0(", ", from, " or more")
    cli::cli_abort("{.arg {arg}} must be a single number{range}.", call = NULL)
  }
}

# A date as "YYYY-MM-DD". A month means its first day, or its last where it ends
# a period, so that January to March includes March.
check_date <- function(x, arg, end = FALSE) {
  day <- as.Date(NA)
  if (length(x) == 1L && inherits(x, c("Date", "POSIXt"))) {
    # The day that the time shows, not the day in UTC.
    day <- as.Date(format(x, "%Y-%m-%d"))
  } else if (is.character(x) && length(x) == 1L) {
    x <- trimws(x)
    if (grepl("^\\d{4}-\\d{2}-\\d{2}$", x)) {
      day <- as.Date(x, format = "%Y-%m-%d")
    } else if (grepl("^\\d{4}-\\d{2}$", x)) {
      day <- as.Date(paste0(x, "-01"), format = "%Y-%m-%d")
      if (end && !is.na(day)) day <- seq(day, by = "month", length.out = 2L)[2L] - 1L
    }
  }
  if (is.na(day)) {
    cli::cli_abort(
      "{.arg {arg}} must be a single date, such as {.val 2024-01-31}, or month, such as {.val 2024-01}.",
      call = NULL
    )
  }
  format(day, "%Y-%m-%d")
}

# Both ends of a period. With null_ok, either may be left out.
check_dates <- function(start_date, end_date, null_ok = FALSE) {
  start <- if (!(null_ok && is.null(start_date))) check_date(start_date, "start_date")
  end   <- if (!(null_ok && is.null(end_date))) check_date(end_date, "end_date", end = TRUE)
  if (!is.null(start) && !is.null(end) && start > end) {
    cli::cli_abort(
      "{.arg start_date} ({start}) must not be after {.arg end_date} ({end}).",
      call = NULL
    )
  }
  list(start = start, end = end)
}

# The year of a year (2024) or a date. NOAA's inventory has years only.
check_year <- function(x, arg) {
  if (is.null(x)) return(NULL)
  year <- NA
  if (length(x) == 1L && !is.na(x)) {
    if (inherits(x, c("Date", "POSIXt")) || grepl("^\\d{4}-", x)) {
      year <- as.integer(substr(check_date(x, arg), 1L, 4L))
    } else if (grepl("^\\d{4}$", x)) {
      year <- as.integer(x)
    }
  }
  if (is.na(year) || year < 1700L || year > 2100L) {
    cli::cli_abort(
      "{.arg {arg}} must be a single year or date, such as {.code 2024} or {.val 2024-06-01}.",
      call = NULL
    )
  }
  year
}

# Longitudes may run from -180 to 180 or 0 to 360, and west may be greater than
# east for a box across the 180 degree line.
check_bbox <- function(bbox) {
  if (is.null(bbox)) return(NULL)
  ok <- is.numeric(bbox) && length(bbox) == 4L && !anyNA(bbox)
  ok <- ok && bbox[1] <= bbox[3] && all(abs(bbox[c(1, 3)]) <= 90) &&
    all(bbox[c(2, 4)] >= -180 & bbox[c(2, 4)] <= 360)
  if (!ok) {
    cli::cli_abort(c(
      "{.arg bbox} must be four numbers in degrees: {.code c(south, west, north, east)}.",
      "x" = "You gave {.val {bbox}}."
    ), call = NULL)
  }
  bbox
}

check_point <- function(lat, lon, radius_km) {
  check_number(lat, "lat", -90, 90)
  check_number(lon, "lon", -180, 360)
  check_number(radius_km, "radius_km", 0, Inf)
}

# Codes are upper case, except in the datasets with names such as
# HourlyDryBulbTemperature.
check_datatypes <- function(datatypes, dataset = "") {
  datatypes <- check_text(datatypes, "datatypes", "TMAX", null_ok = TRUE)
  mixed <- c(LOCAL_DATA, "coop-hourly-precipitation")
  if (is.null(datatypes) || dataset %in% mixed) datatypes else toupper(datatypes)
}
