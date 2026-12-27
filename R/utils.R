# Internal helpers for readnoaa

#' Validate and normalise a date string
#'
#' Accepts `"YYYY-MM-DD"` or `"YYYY-MM"` and returns `"YYYY-MM-DD"`. A
#' month becomes its first day, or its last when the date ends a window, so
#' that January to March includes March.
#'
#' @param x Character. A date string.
#' @param arg_name Character. Name of the argument (for error messages).
#' @param end Logical. Is this the end of a window?
#' @return Character. A date in `"YYYY-MM-DD"` format.
#' @noRd
validate_date <- function(x, arg_name = "date", end = FALSE) {
  if (is.null(x)) return(NULL)
  x <- as.character(x)
  if (length(x) != 1L) {
    cli::cli_abort(
      "{.arg {arg_name}} must be a single date, not {length(x)} values."
    )
  }
  if (grepl("^\\d{4}-\\d{2}-\\d{2}$", x)) {
    d <- as.Date(x, format = "%Y-%m-%d")
    if (is.na(d)) {
      cli::cli_abort("{.arg {arg_name}} is not a valid date: {.val {x}}.")
    }
    return(x)
  }
  if (grepl("^\\d{4}-\\d{2}$", x)) {
    d <- as.Date(paste0(x, "-01"), format = "%Y-%m-%d")
    if (is.na(d)) {
      cli::cli_abort("{.arg {arg_name}} is not a valid date: {.val {x}}.")
    }
    if (end) d <- seq(d, by = "month", length.out = 2L)[2L] - 1L
    return(format(d, "%Y-%m-%d"))
  }
  cli::cli_abort(
    paste(
      "{.arg {arg_name}} must be in {.val YYYY-MM-DD} or {.val YYYY-MM}",
      "format, not {.val {x}}."
    )
  )
}


#' Validate that start_date is before end_date
#'
#' @param start_date Character. Start date in YYYY-MM-DD format.
#' @param end_date Character. End date in YYYY-MM-DD format.
#' @noRd
validate_date_range <- function(start_date, end_date) {
  if (is.null(start_date) || is.null(end_date)) return(invisible(NULL))
  s <- as.Date(start_date)
  e <- as.Date(end_date)
  if (s > e) {
    cli::cli_abort(
      paste(
        "{.arg start_date} ({.val {start_date}}) must be before",
        "{.arg end_date} ({.val {end_date}})."
      )
    )
  }
  invisible(NULL)
}


#' Split a date range into yearly chunks
#'
#' Returns a list of 2-element character vectors, each covering at most
#' one year. Used to avoid API timeouts on large daily requests.
#'
#' @param start_date Character. Start date in YYYY-MM-DD format.
#' @param end_date Character. End date in YYYY-MM-DD format.
#' @return A list of `c(start, end)` character vectors.
#' @noRd
chunk_date_range <- function(start_date, end_date) {
  s <- as.Date(start_date)
  e <- as.Date(end_date)

  if (as.numeric(difftime(e, s, units = "days")) <= 365) {
    return(list(c(start_date, end_date)))
  }

  chunks <- list()
  current <- s
  while (current <= e) {
    chunk_end <- min(
      as.Date(paste0(format(current, "%Y"), "-12-31")),
      e
    )
    chunks <- c(chunks, list(c(
      format(current, "%Y-%m-%d"),
      format(chunk_end, "%Y-%m-%d")
    )))
    current <- chunk_end + 1L
  }
  chunks
}


#' Haversine distance between two points
#'
#' @param lat1,lon1 Numeric. Coordinates of point 1.
#' @param lat2,lon2 Numeric. Coordinates of point 2.
#' @return Numeric. Distance in kilometres.
#' @noRd
haversine <- function(lat1, lon1, lat2, lon2) {
  to_rad <- pi / 180
  dlat <- (lat2 - lat1) * to_rad
  dlon <- (lon2 - lon1) * to_rad
  a <- sin(dlat / 2)^2 +
    cos(lat1 * to_rad) * cos(lat2 * to_rad) * sin(dlon / 2)^2
  6371 * 2 * atan2(sqrt(a), sqrt(1 - a))
}


#' Columns that must never be coerced to numeric
#'
#' Station identifiers are digit strings in several NCEI datasets (ISD and
#' GSOD ids such as `"03772099999"` carry leading zeros), so they are held
#' as character throughout. So are the six yes/no digits of GSOD's `frshtt`,
#' whose meaning is in their position.
#'
#' @noRd
noaa_char_cols <- c(
  "station", "name", "date", "station_name", "station_info",
  "report_type", "source", "call_sign", "quality_control", "remarks",
  "backupname", "backupelements", "wban", "state", "frshtt",
  "report_type_1", "source_1"
)


#' Normalise NCEI column names to lowercase snake_case
#'
#' `read.csv()` turns the hyphens in normals codes such as
#' `MLY-PRCP-NORMAL` into dots, which then no longer resemble the code the
#' caller passed to `datatypes`. Underscores are used instead, so the column
#' name is the code lowercased.
#'
#' @param x Character vector of raw column names.
#' @return Character vector of cleaned names.
#' @noRd
clean_names <- function(x) {
  x <- tolower(x)
  x <- gsub("[^a-z0-9]+", "_", x)
  x <- gsub("_+", "_", x)
  sub("_$", "", x)
}


#' Parse NOAA CSV response into a data frame
#'
#' Every column is read as character so that the API's own types are never
#' guessed at, then numeric columns are coerced explicitly. Column names are
#' lowercased and the date column is converted to whatever type the dataset
#' actually warrants.
#'
#' Missing codes become `NA`, and text that has to be dropped from a numeric
#' column is counted in a warning.
#'
#' @param csv_text Character. Raw CSV text from the NCEI API.
#' @param dataset Character. Dataset the text came from, which decides the
#'   missing codes to look for.
#' @param units Character. Units to return, for the datasets readnoaa
#'   converts itself.
#' @param keep_codes Logical. Attach the service's own column names, which
#'   are the only spelling it accepts as data types?
#' @return A data frame.
#' @noRd
parse_noaa_csv <- function(csv_text, dataset = "", units = "metric",
                           keep_codes = FALSE) {
  df <- tryCatch(
    utils::read.csv(text = csv_text, colClasses = "character",
                    check.names = FALSE),
    error = function(e) NULL
  )

  if (is.null(df)) return(data.frame())

  codes <- names(df)
  # make.names() numbers repeated names, as LCD has.
  names(df) <- clean_names(make.names(codes, unique = TRUE))
  names(codes) <- names(df)

  # Lowercasing has to happen even for an empty result, otherwise callers
  # that sort on `station` or `date` see NULL and fail.
  if (nrow(df) == 0L) return(df)

  if ("date" %in% names(df)) {
    df <- convert_date_column(df)
  }

  attr_cols <- grep("_attributes$", names(df), value = TRUE)
  # Strings of one flag per position in the marine data, such as "1111FF".
  flag_cols <- if (dataset == "global-marine") {
    grep("trim_flag|qc_flags|qc_ind_for_fields", names(df), value = TRUE)
  }
  skip <- unique(c(noaa_char_cols, attr_cols, flag_cols,
                   "month", "day", "hour"))
  lost <- list()

  for (col in setdiff(names(df), skip)) {
    if (!is.character(df[[col]])) next
    vals <- trimws(df[[col]])
    vals[!nzchar(vals)] <- NA_character_
    read <- if (dataset == "local-climatological-data") {
      read_lcd_values(vals, col)
    } else {
      vals
    }
    nums <- suppressWarnings(as.numeric(read))
    # Only convert when at least one real value parses cleanly, so text
    # columns stay text.
    if (all(is.na(nums))) {
      df[[col]] <- vals
      next
    }
    df[[col]] <- nums
    lost[[col]] <- vals[is.na(nums) & !is.na(read)]
  }

  warn_lost_values(lost)
  df <- convert_units(blank_missing_codes(df, dataset), dataset, units)
  if (keep_codes) attr(df, "codes") <- codes
  df
}


#' Read NCEI's letters in a local climatological data column
#'
#' NCEI's LCD documentation: "T" is a trace, an amount too small to measure,
#' and "M" a missing value, both in place of a number; "s" after a number
#' marks it as suspect and "*" as the month's extreme. "V" after a visibility
#' means it was variable (ISD format document). A trace becomes 0, as in
#' GHCN-Daily, and the marked numbers are kept.
#' @noRd
read_lcd_values <- function(x, col) {
  if (grepl("precip|snow", col)) x[x %in% "T"] <- "0"
  x[x %in% "M"] <- NA_character_
  sub("^([-+]?[0-9.]+)[sV*]$", "\\1", x)
}


#' Warn about text dropped from numeric columns
#' @param lost Named list of the dropped values, by column.
#' @noRd
warn_lost_values <- function(lost) {
  lost <- lost[lengths(lost) > 0L]
  if (!length(lost)) return(invisible())
  items <- vapply(names(lost), function(col) {
    eg <- names(sort(table(lost[[col]]), decreasing = TRUE))
    paste0(col, ": ", length(lost[[col]]), " (",
           paste0('"', utils::head(eg, 3L), '"', collapse = ", "), ")")
  }, character(1), USE.NAMES = FALSE)
  names(items) <- rep("*", length(items))
  # Escape braces, which cli would otherwise run as code.
  items[] <- gsub("}", "}}", gsub("{", "{{", items, fixed = TRUE),
                  fixed = TRUE)
  cli::cli_warn(c(
    "Some text values in numeric columns were replaced by NA:",
    items
  ))
}


#' Turn a dataset's missing codes into NA
#'
#' The codes differ by dataset, and one dataset's code is another's data, so
#' each is matched only where NCEI documents it.
#' @noRd
blank_missing_codes <- function(df, dataset) {
  if (startsWith(dataset, "normals-")) {
    cols <- setdiff(names(df), c("month", "day", "hour"))
  } else if (dataset == "local-climatological-data") {
    cols <- grep("^normals", names(df), value = TRUE)
  } else if (dataset == "coop-hourly-precipitation") {
    # readme.csv.txt of the dataset: "missing = -9999".
    cols <- coop_value_cols(df)
  } else if (dataset == "global-summary-of-the-day") {
    for (col in intersect(names(df), names(gsod_missing))) {
      df[[col]][df[[col]] %in% gsod_missing[[col]]] <- NA
    }
    return(repair_gsod_pressure(df))
  } else {
    return(df)
  }
  for (col in cols[vapply(df[cols], is.numeric, logical(1))]) {
    x <- df[[col]]
    # The 1991-2020 normals use only -9999 (every monthly and annual file
    # checked, December 2026). The rest are the codes of the 1981-2010
    # normals ("normals-daily" and so on), also found in local
    # climatological data: -7777 is a nonzero value that rounds to zero, the
    # others are values that were not computed (NCEI, Calculation of the
    # 1991-2020 Normals, table 3).
    x[x %in% -7777] <- 0
    x[x %in% c(-9999, -8888, -6666, -5555, -4444)] <- NA
    df[[col]] <- x
  }
  df
}


#' Missing codes of the global summary of the day, by column
#'
#' From NCEI's readme for the dataset.
#' @noRd
gsod_missing <- list(
  temp = 9999.9, dewp = 9999.9, max = 9999.9, min = 9999.9,
  slp = 9999.9, stp = 9999.9,
  visib = 999.9, wdsp = 999.9, mxspd = 999.9, gust = 999.9,
  prcp = 99.99, sndp = 999.9
)


#' Restore the digit NCEI drops from station pressure
#'
#' The global summary of the day publishes station pressure in five
#' characters, without the thousands digit: 1011.1 hPa is "011.1" and the
#' missing code 9999.9 is "999.9". In 8,335 station-days at ten stations
#' (1995, 2010 and 2024), 999.9 came with no observations 3,925 times and
#' was a real pressure 4 times. `stp_attributes`, the number of observations,
#' tells them apart when flags were requested.
#' @noRd
repair_gsod_pressure <- function(df) {
  if (!is.numeric(df[["stp"]])) return(df)
  absent <- df$stp %in% 999.9
  n_obs <- df[["stp_attributes"]]
  if (!is.null(n_obs)) {
    absent <- absent & !suppressWarnings(as.numeric(n_obs)) %in% 1:24
  }
  df$stp[absent] <- NA
  low <- which(df$stp < 100)
  df$stp[low] <- df$stp[low] + 1000
  df
}


#' Value columns of the hourly precipitation dataset
#' @noRd
coop_value_cols <- function(df) {
  grep("^(hr[0-9]{2}val|dlysum)$", names(df), value = TRUE)
}


#' Datasets the Data Service does not convert properly
#'
#' Asked for metric, it converts wind and pressure in the global summary of
#' the day, missing codes included, but not temperature, rain, snow or
#' visibility. It converts nothing in the hourly precipitation. Both are
#' requested as published and converted here.
#' @noRd
converted_here <- c("global-summary-of-the-day", "coop-hourly-precipitation")


#' Convert the datasets in `converted_here`
#' @noRd
convert_units <- function(df, dataset, units) {
  if (!dataset %in% converted_here) return(df)
  apply_to <- function(df, cols, f) {
    for (col in intersect(cols, names(df))) {
      if (is.numeric(df[[col]])) df[[col]] <- f(df[[col]])
    }
    df
  }
  metric <- units == "metric"
  if (dataset == "coop-hourly-precipitation") {
    # Published in hundredths of an inch.
    df <- apply_to(df, coop_value_cols(df), function(x) {
      if (metric) round(x * 0.254, 2) else x / 100
    })
  } else if (metric) {
    df <- apply_to(df, c("temp", "dewp", "max", "min"),
                   function(x) round((x - 32) * 5 / 9, 1))
    df <- apply_to(df, "visib", function(x) round(x * 1.609344, 1))
    df <- apply_to(df, c("wdsp", "mxspd", "gust"),
                   function(x) round(x * 1852 / 3600, 1))
    df <- apply_to(df, "prcp", function(x) round(x * 25.4, 2))
    df <- apply_to(df, "sndp", function(x) round(x * 25.4, 1))
  } else {
    df <- apply_to(df, c("slp", "stp"), function(x) round(x / 33.86389, 2))
  }
  df
}


#' Warn about stations and data types that came back empty
#'
#' The Data Service answers a request for an unknown station with no rows,
#' and for an unknown data type with an empty column, without saying so.
#' @noRd
warn_if_empty <- function(df, station = NULL, datatypes = NULL) {
  absent <- station[!toupper(trimws(station)) %in% toupper(df$station)]
  if (length(absent)) {
    cli::cli_warn(c(
      "No data for station{?s} {.val {absent}}.",
      "i" = paste(
        "Check the ID and the dates. {.fn noaa_coverage} shows what a",
        "GHCN-Daily station has recorded."
      )
    ))
  }
  if (nrow(df) == 0L) return(invisible())
  empty <- vapply(clean_names(datatypes), function(col) {
    is.null(df[[col]]) || all(is.na(df[[col]]))
  }, logical(1))
  if (any(empty)) {
    cli::cli_warn(c(
      "No values for data type{?s} {.val {datatypes[empty]}}.",
      "i" = "See {.fn noaa_datatypes} for the codes a station reports."
    ))
  }
  invisible()
}


#' Fold data type codes to the case the Data Service expects
#'
#' Codes are matched exactly and are upper case, except in two datasets that
#' use names such as `HourlyDryBulbTemperature`.
#' @noRd
fold_datatypes <- function(datatypes, dataset = "") {
  if (is.null(datatypes) ||
      dataset %in% c("local-climatological-data",
                     "coop-hourly-precipitation")) {
    return(datatypes)
  }
  toupper(trimws(datatypes))
}


#' Validate a bounding box given as `c(south, west, north, east)`
#'
#' Longitudes may run from -180 to 180 or 0 to 360, and west may be greater
#' than east for a box across the 180 degree line.
#' @noRd
validate_bbox <- function(bbox) {
  if (!is.numeric(bbox) || length(bbox) != 4L || anyNA(bbox)) {
    cli::cli_abort(
      paste(
        "{.arg bbox} must be a numeric vector of length 4:",
        "{.code c(south, west, north, east)}."
      )
    )
  }
  if (bbox[1] > bbox[3] || any(abs(bbox[c(1, 3)]) > 90) ||
      any(bbox[c(2, 4)] < -180 | bbox[c(2, 4)] > 360)) {
    cli::cli_abort(c(
      "{.arg bbox} must be {.code c(south, west, north, east)} in degrees.",
      "x" = "Got {.code c({paste(bbox, collapse = ', ')})}."
    ))
  }
  bbox
}


#' Which longitudes lie between `west` and `east`, going east?
#' @noRd
lon_between <- function(lon, west, east) {
  if (east - west >= 360) return(rep(TRUE, length(lon)))
  (lon - west) %% 360 <= (east - west) %% 360
}


#' Validate the centre of a station search
#' @noRd
validate_point <- function(lat, lon) {
  ok <- function(x, lo, hi) {
    is.numeric(x) && length(x) == 1L && !is.na(x) && x >= lo && x <= hi
  }
  if (!ok(lat, -90, 90)) {
    cli::cli_abort("{.arg lat} must be a single number from -90 to 90.")
  }
  if (!ok(lon, -180, 360)) {
    cli::cli_abort("{.arg lon} must be a single number from -180 to 360.")
  }
}


#' Convert the date column and add any derived calendar parts
#'
#' NCEI uses several shapes in a single `DATE` field:
#' calendar dates (`2024-01-31`), month or year stamps (`2024-01`, `2024`),
#' ISO 8601 timestamps for hourly datasets (`2024-01-31T00:51:00`), and
#' climatological pseudo-dates for the normals datasets (`01-31` for daily
#' normals, `01` for monthly normals). Only the first four are real points
#' in time; the normals pseudo-dates are kept verbatim and supplemented with
#' integer `month`, `day`, and `hour` columns.
#'
#' @param df A data frame with a character `date` column.
#' @return The data frame with `date` converted.
#' @noRd
convert_date_column <- function(df) {
  x <- trimws(as.character(df$date))
  x[!nzchar(x)] <- NA_character_
  present <- x[!is.na(x)]

  if (!length(present)) {
    df$date <- as.Date(rep(NA, length(x)))
    return(df)
  }

  for (fmt in date_formats) {
    if (all(grepl(fmt$pattern, present))) return(fmt$convert(df, x))
  }

  # Anything unrecognised is left exactly as the API sent it rather than
  # being silently turned into NA.
  df$date <- x
  df
}


#' Date layouts returned by NCEI, tried in order
#'
#' Observations become `Date` (or `POSIXct` for hourly data, in UTC, the
#' timescale NCEI publishes on). Normals have no year, so they keep the
#' text and gain `month`, `day` and `hour` columns as appropriate.
#' @noRd
date_formats <- list(
  hourly = list(
    pattern = "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}(:\\d{2})?$",
    convert = function(df, x) {
      df$date <- as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
      df
    }
  ),
  daily = list(
    pattern = "^\\d{4}-\\d{2}-\\d{2}$",
    convert = function(df, x) {
      df$date <- as.Date(x, format = "%Y-%m-%d")
      df
    }
  ),
  monthly = list(
    pattern = "^\\d{4}-\\d{2}$",
    convert = function(df, x) {
      df$date <- as.Date(paste0(x, "-01"), format = "%Y-%m-%d")
      df
    }
  ),
  annual = list(
    pattern = "^\\d{4}$",
    convert = function(df, x) {
      df$date <- as.Date(paste0(x, "-01-01"), format = "%Y-%m-%d")
      df
    }
  ),
  hourly_normals = list(
    pattern = "^\\d{2}-\\d{2}T\\d{2}:\\d{2}(:\\d{2})?$",
    convert = function(df, x) {
      df$date <- x
      insert_after_date(df, list(
        month = as.integer(substr(x, 1, 2)),
        day   = as.integer(substr(x, 4, 5)),
        hour  = as.integer(substr(x, 7, 8))
      ))
    }
  ),
  daily_normals = list(
    pattern = "^\\d{2}-\\d{2}$",
    convert = function(df, x) {
      df$date <- x
      insert_after_date(df, list(
        month = as.integer(substr(x, 1, 2)),
        day   = as.integer(substr(x, 4, 5))
      ))
    }
  ),
  monthly_normals = list(
    pattern = "^\\d{1,2}$",
    convert = function(df, x) {
      df$date <- x
      insert_after_date(df, list(month = as.integer(x)))
    }
  )
)


#' Insert derived columns immediately after `date`
#' @noRd
insert_after_date <- function(df, new_cols) {
  pos   <- match("date", names(df))
  left  <- df[, seq_len(pos), drop = FALSE]
  right <- if (pos < ncol(df)) {
    df[, seq(pos + 1L, ncol(df)), drop = FALSE]
  } else {
    NULL
  }

  add <- as.data.frame(new_cols, stringsAsFactors = FALSE)
  out <- if (is.null(right)) cbind(left, add) else cbind(left, add, right)
  out
}


#' Row-bind fetched chunks, tolerating differing column sets
#'
#' Chunks are fetched a year at a time and a station's reported elements can
#' change between years, so the column sets are unioned rather than assumed
#' identical.
#'
#' @param dfs A list of data frames.
#' @return A single data frame.
#' @noRd
rbind_chunks <- function(dfs) {
  dfs <- Filter(function(d) !is.null(d) && ncol(d) > 0L, dfs)
  if (!length(dfs)) return(data.frame())

  dfs <- Filter(function(d) nrow(d) > 0L, dfs)
  if (!length(dfs)) return(data.frame())
  if (length(dfs) == 1L) return(dfs[[1]])

  all_names <- unique(unlist(lapply(dfs, names)))
  dfs <- lapply(dfs, function(d) {
    missing <- setdiff(all_names, names(d))
    for (m in missing) d[[m]] <- NA
    d[, all_names, drop = FALSE]
  })

  do.call(rbind, dfs)
}


#' Order a data frame by station then date, if those columns exist
#' @noRd
order_by_station_date <- function(df) {
  if (nrow(df) == 0L) return(df)
  keys <- list()
  if ("station" %in% names(df)) keys <- c(keys, list(df$station))
  if ("date"    %in% names(df)) keys <- c(keys, list(df$date))
  if (!length(keys)) return(df)

  df <- df[do.call(order, keys), , drop = FALSE]
  rownames(df) <- NULL
  df
}


#' Drop columns that are entirely missing
#'
#' A bare `daily-summaries` request returns the full GHCN-Daily element set
#' as columns, the large majority of which no individual station reports.
#'
#' @param df A data frame.
#' @param keep Character vector of columns to retain regardless.
#' @return The data frame without all-NA columns.
#' @noRd
drop_empty_cols <- function(df, keep = c("station", "name", "date",
                                         "month", "day", "hour")) {
  if (nrow(df) == 0L) return(df)
  has_data <- vapply(df, function(x) !all(is.na(x)), logical(1))
  has_data[names(df) %in% keep] <- TRUE
  df[, has_data, drop = FALSE]
}


# ---- messages ----------------------------------------------------------------

#' Is readnoaa set to run quietly?
#' @noRd
noaa_is_quiet <- function() {
  isTRUE(getOption("readnoaa.quiet", default = FALSE))
}

#' Start a progress step unless `readnoaa.quiet` is set
#'
#' The step is tied to the caller's frame, so it closes automatically when
#' the calling function returns, as `cli::cli_progress_step()` does.
#' @noRd
noaa_step <- function(msg, .envir = parent.frame()) {
  if (!noaa_is_quiet()) cli::cli_progress_step(msg, .envir = .envir)
  invisible()
}

#' Close the current progress step unless `readnoaa.quiet` is set
#' @noRd
noaa_step_done <- function(.envir = parent.frame()) {
  if (!noaa_is_quiet()) cli::cli_progress_done(.envir = .envir)
  invisible()
}

#' Emit an informational or success message unless `readnoaa.quiet` is set
#' @noRd
noaa_inform <- function(msg, type = c("info", "success"),
                        .envir = parent.frame()) {
  if (noaa_is_quiet()) return(invisible())
  type <- match.arg(type)
  if (type == "success") {
    cli::cli_alert_success(msg, .envir = .envir)
  } else {
    cli::cli_alert_info(msg, .envir = .envir)
  }
  invisible()
}


#' Accept the deprecated `element` argument as an alias for `datatypes`
#' @noRd
resolve_datatypes <- function(datatypes, element) {
  if (is.null(element)) return(datatypes)
  cli::cli_warn(c(
    "The {.arg element} argument is deprecated.",
    "i" = "Use {.arg datatypes} instead."
  ))
  if (is.null(datatypes)) element else datatypes
}


#' Normalise `active_since` to an integer year
#'
#' Accepts a whole-number year, a `Date`, or a `"YYYY"`, `"YYYY-MM"` or
#' `"YYYY-MM-DD"` string. The GHCN-D inventory only records years, so dates
#' are reduced to their year. Anything else is an error rather than a silent
#' NA, which used to filter out every station.
#'
#' @param x The `active_since` argument.
#' @return An integer year, or `NULL`.
#' @noRd
validate_active_since <- function(x) {
  if (is.null(x)) return(NULL)
  bad <- function() {
    cli::cli_abort(c(
      "{.arg active_since} must be a single year or date.",
      "i" = "Use e.g. {.code 2024}, {.code \"2024-06-01\"} or {.code Sys.Date() - 365}.",
      "x" = "Got {.val {format(x)}}."
    ), call = NULL)
  }
  if (length(x) != 1L || is.na(x)) bad()
  if (inherits(x, "Date") || inherits(x, "POSIXt")) {
    return(as.integer(format(x, "%Y")))
  }
  if (is.numeric(x)) {
    if (x != round(x)) bad()
    year <- as.integer(x)
  } else if (is.character(x)) {
    x <- trimws(x)
    if (grepl("^\\d{4}$", x)) {
      year <- as.integer(x)
    } else if (grepl("^\\d{4}-\\d{2}(-\\d{2})?$", x)) {
      year <- as.integer(substr(validate_date(x, "active_since"), 1L, 4L))
    } else {
      bad()
    }
  } else {
    bad()
  }
  if (year < 1700L || year > 2100L) bad()
  year
}
