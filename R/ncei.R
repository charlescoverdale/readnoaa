# Requests to the NCEI Data Service, which has the weather and climate datasets.

# The text of one reply. `period` is what check_dates() returns.
ncei_text <- function(dataset, station = NULL, period = list(), datatypes = NULL,
                      units = "metric", bbox = NULL, include_flags = FALSE,
                      include_location = FALSE, cache = TRUE, refresh = FALSE) {
  # Without units, the service sends a dataset as published. The normals are
  # published in Fahrenheit and inches, and asking for those spoils the pressure: it
  # comes in atmospheres, as 1.0. The older normals are published in tenths.
  if (dataset %in% CONVERTED_HERE || grepl("^normals-.*-1991-2020$", dataset)) {
    units <- NULL
  } else if (startsWith(dataset, "normals-")) {
    units <- "standard"
  }
  list_of <- function(x) paste(x, collapse = ",")

  request <- paste(dataset, list_of(station), period$start, period$end, list_of(datatypes),
                   list_of(bbox), units, include_flags, include_location, sep = "|")
  more   <- if (length(station) > 1L) paste0("+", length(station) - 1L)
  prefix <- paste(c(dataset, paste0(station[1L], more), period$start, period$end), collapse = "_")

  if (!is.null(bbox)) {
    # The service wants north, west, south, east, and longitudes up to 180.
    if (bbox[4] - bbox[2] >= 360) bbox[c(2, 4)] <- c(-180, 180)
    east <- c(FALSE, TRUE, FALSE, TRUE) & bbox > 180
    bbox[east] <- bbox[east] - 360
    bbox <- bbox[c(3, 2, 1, 4)]
  }
  query <- list(
    dataset = dataset, format = "csv", units = units, includeStationName = "true",
    includeAttributes = if (include_flags) "true",
    includeStationLocation = if (include_location) "true",
    stations = list_of(station), startDate = period$start, endDate = period$end,
    dataTypes = list_of(datatypes), boundingBox = list_of(bbox)
  )

  # NCEI adds and corrects recent days for weeks, so a copy made in that time is
  # not used for long.
  max_age <- getOption("readnoaa.cache_days", 30)
  if (!is.null(period$end)) {
    settled <- as.numeric(Sys.Date() - as.Date(period$end)) - 35
    recent  <- getOption("readnoaa.cache_days_recent", 1)
    max_age <- if (settled < 0) recent else min(max_age, max(recent, settled))
  }
  noaa_download(
    NCEI_DATA, query[lengths(query) > 0L & query != ""], cache_name(prefix, request, ".csv"), max_age,
    check = function(reply) check_ncei(reply, dataset),
    what  = paste0(dataset, if (!is.null(period$start)) paste0(" (", period$start, " to ", period$end, ")")),
    cache = cache, refresh = refresh, keep = has_rows
  )
}

# Asked for every normal, the service leaves out some of those it has, the average
# temperature of a month among them. It sends them if they are named.
LEFT_OUT <- list(
  "normals-monthly-1991-2020" = c(
    "MLY-TAVG-NORMAL", "MLY-TMAX-AVGNDS-LSTH032",
    paste0("MLY-TMAX-AVGNDS-GRTH", c("032", "040", "050", "060", "070", "080", "090", "100"))
  ),
  "normals-annualseasonal-1991-2020" = paste0(c("ANN", "DJF", "MAM", "JJA", "SON"), "-TMAX-AVGNDS-GRTH032")
)

# The rows for one period, with the columns that the service leaves out.
ncei_rows <- function(dataset, station, period, datatypes, units, ...) {
  ask <- function(codes) {
    read_ncei(ncei_text(dataset, station, period, codes, units, ...), dataset, units)
  }
  x <- ask(datatypes)
  if (is.null(datatypes) && dataset %in% names(LEFT_OUT)) {
    more <- ask(LEFT_OUT[[dataset]])
    key  <- function(d) do.call(paste, d[names(d) %in% c("station", "date")])
    new  <- setdiff(names(more), names(x))
    x[new] <- more[match(key(x), key(more)), new]
  }
  if (dataset == "global-summary-of-the-month" && is.numeric(x$awbt) && !all(is.na(x$awbt))) {
    as_published <- read_ncei(ncei_text(dataset, station, period, "AWBT", units = NULL, ...), dataset)
    x$awbt <- wet_bulb(x, as_published, units)
  }
  x
}

# NCEI publishes a month's average wet-bulb temperature in Celsius. Asked for units,
# the service sends a tenth of it: 2.1 for the 21.15 of July 2024 at Central Park, and
# 35.8 F. So it is asked for once more as published, and converted here.
wet_bulb <- function(x, as_published, units) {
  key     <- function(d) paste(d$station, d$date)
  celsius <- as_published$awbt[match(key(x), key(as_published))]
  if (is.null(celsius)) celsius <- rep(NA_real_, nrow(x))
  if (units == "metric") celsius else round(celsius * 9 / 5 + 32, 1)
}

# NCEI explains a request it cannot answer in JSON, such as
# {"errorMessage":"...","errors":[{"field":"dataset","message":"Unsupported dataset."}]}
check_ncei <- function(reply, dataset) {
  if (reply$status == 200L && grepl('^"?STATION"?,', reply$text)) return(reply$text)
  # With no rows to give, the service sends the names of the columns. For this dataset
  # it sends an empty file.
  if (reply$status == 200L && dataset == "local-climatological-data-v2" &&
      identical(reply$type, "text/csv") && !nzchar(trimws(reply$text))) {
    return('"STATION","NAME","DATE"\n')
  }
  part <- function(name) {
    hits <- regmatches(reply$text, gregexpr(paste0('"', name, '"\\s*:\\s*"[^"]*"'), reply$text))[[1L]]
    sub('"$', "", sub('^[^:]*:\\s*"', "", hits))
  }
  why <- if (length(part("message"))) part("message") else part("errorMessage")
  if (length(why) == 0L) {
    if (reply$status == 200L) noaa_changed()
    noaa_no_reply("the website answered with an error (HTTP {reply$status})")
  }
  if (length(part("field")) == length(why)) why <- paste0(part("field"), ": ", why)
  names(why) <- rep("x", length(why))
  why[] <- gsub("([{}])", "\\1\\1", why)
  cli::cli_abort(c(
    "NOAA refused this request for {.val {dataset}}.", why,
    "i" = "Check the dataset, station IDs, dates and data types. {.fn noaa_datasets} lists the common datasets."
  ), call = NULL)
}


# Reading a reply -------------------------------------------------------------

# Always text: identifiers with leading zeros, names, and digits that are flags.
TEXT_COLUMNS <- c(
  "station", "name", "station_name", "station_info", "report_type", "source", "call_sign",
  "quality_control", "remarks", "backupname", "backupelements", "wban", "state", "frshtt",
  "report_type_1", "source_1"
)

# In these datasets every column is a number, apart from the ones above and flags.
NUMBER_DATASETS <- "^(daily-summaries|global-summary-of-the-(month|year)|normals-.*)$"

# "MLY-TMAX-NORMAL" becomes "mly_tmax_normal"
column_name <- function(code) {
  gsub("^_|_$", "", gsub("[^a-z0-9]+", "_", tolower(code)))
}

# A reply as a data frame. Everything is read as text first, so that R does not
# guess at types.
read_ncei <- function(text, dataset, units = "metric") {
  x <- utils::read.csv(text = text, colClasses = "character", check.names = FALSE)
  # make.unique() because the local climatological data repeat two names.
  names(x) <- column_name(make.names(names(x), unique = TRUE))
  is_flag <- grepl("_attributes$|^(comp|meas)_flag_", names(x))
  if (dataset == "global-marine") {
    is_flag <- is_flag | grepl("trim_flag|qc_flags|qc_ind_for_fields", names(x))
  }
  number <- !is_flag & !names(x) %in% c(TEXT_COLUMNS, "date")
  lost   <- list()
  for (column in setdiff(names(x), "date")) {
    if (!any(nzchar(trimws(x[[column]])))) x[[column]] <- rep(NA_character_, nrow(x))
    if (!column %in% names(x)[number]) next
    value <- trimws(x[[column]])
    value[!nzchar(value)] <- NA
    value  <- blank_missing(value, column, dataset)
    figure <- suppressWarnings(as.numeric(value))
    # A column with no figure in it holds text, such as "OVC:08 50", or nothing.
    if (!all(is.na(figure)) || (all(is.na(value)) && grepl(NUMBER_DATASETS, dataset))) {
      lost[[column]] <- value[is.na(figure) & !is.na(value)]
      value <- figure
    }
    x[[column]] <- value
  }
  warn_lost(lost)
  x <- read_dates(x, dataset)
  if (dataset == "global-summary-of-the-day") x <- fix_gsod_pressure(x)
  if (dataset %in% CONVERTED_HERE) x <- convert_units(x, dataset, units)
  if (dataset == "global-marine") x <- marine_heights(x, units)
  x
}

# Hourly, daily and monthly figures in one table. Version 2 replaced the first in 2025.
LOCAL_DATA <- c("local-climatological-data", "local-climatological-data-v2")

# Turn a dataset's missing codes into NA. One dataset's code is another's data, so
# each is matched only where NCEI documents it.
blank_missing <- function(value, column, dataset) {
  lcd <- dataset %in% LOCAL_DATA
  if (startsWith(dataset, "normals-") || (lcd && startsWith(column, "normals")) ||
      (dataset == "coop-hourly-precipitation" && column %in% hourly_rain(column))) {
    # The 1991-2020 normals use only -9999. The others are in the 1981-2010
    # normals: -7777 is a value that rounds to zero, and the rest were not
    # computed (NCEI, Calculation of the 1991-2020 Normals, table 3).
    figure <- suppressWarnings(as.numeric(value))
    value[figure %in% -7777] <- "0"
    value[figure %in% c(-9999, -8888, -6666, -5555, -4444)] <- NA
  } else if (dataset == "global-summary-of-the-day") {
    missing <- c(temp = 9999.9, dewp = 9999.9, max = 9999.9, min = 9999.9, slp = 9999.9,
                 stp = 9999.9, visib = 999.9, wdsp = 999.9, mxspd = 999.9, gust = 999.9,
                 prcp = 99.99, sndp = 999.9)
    if (column %in% names(missing)) {
      value[suppressWarnings(as.numeric(value)) %in% missing[[column]]] <- NA
    }
  }
  if (lcd) {
    # NCEI's documentation: "T" is an amount too small to measure (0, as in
    # GHCN-Daily) and "M" is missing. "s" after a number means suspect, "*" the
    # month's extreme and "V" variable.
    if (grepl("precip|snow", column)) value[value %in% "T"] <- "0"
    value[value %in% "M"] <- NA
    value <- sub("^([-+]?[0-9.]+)[sV*]$", "\\1", value)
  }
  value
}

warn_lost <- function(lost) {
  lost <- lost[lengths(lost) > 0L]
  if (length(lost) == 0L) return(invisible())
  items <- vapply(names(lost), function(column) {
    most <- names(sort(table(lost[[column]]), decreasing = TRUE))
    paste0(column, ": ", length(lost[[column]]), " (", paste0('"', utils::head(most, 3L), '"', collapse = ", "), ")")
  }, "", USE.NAMES = FALSE)
  names(items) <- rep("*", length(items))
  items[] <- gsub("([{}])", "\\1\\1", items)
  cli::cli_warn(c("Some text in columns of numbers was replaced by NA:", items), call = NULL)
}

# NCEI writes dates in many ways. The normals have no year ("01-31"), so they keep
# the text and get columns `month`, `day` and `hour`.
read_dates <- function(x, dataset) {
  if (!"date" %in% names(x)) return(x)
  text <- trimws(x$date)
  text[!nzchar(text)] <- NA
  all_like <- function(pattern) all(grepl(pattern, text) | is.na(text))
  if (startsWith(dataset, "normals-")) {
    x$date <- text
    parts  <- if (grepl("monthly", dataset)) "month" else if (grepl("daily", dataset)) c("month", "day") else c("month", "day", "hour")
    first  <- c(month = 1L, day = 4L, hour = 7L)[parts]
    new    <- lapply(first, function(i) as.integer(substr(text, i, i + 1L)))
    at     <- match("date", names(x))
    x <- cbind(x[seq_len(at)], as.data.frame(new), x[-seq_len(at)])
  } else if (all_like("^\\d{4}(-\\d{2}(-\\d{2})?)?$")) {
    # "2024", "2024-03" or "2024-03-31"
    x$date <- as.Date(ifelse(is.na(text), NA, paste0(text, substr("0000-01-01", nchar(text) + 1L, 10L))),
                      format = "%Y-%m-%d")
  } else if (all_like("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}$")) {
    x$date <- as.POSIXct(text, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  } else {
    cli::cli_warn("Could not read the dates in {.val {dataset}}, so {.field date} is text.", call = NULL)
  }
  x
}

# The global summary of the day leaves out the thousands digit of station pressure:
# 1011.1 hPa is "011.1", and the missing code 9999.9 is "999.9". Of the 999.9s in
# 8,335 station-days, 3,925 came with no observations and 4 were real.
# `stp_attributes`, the number of observations, tells them apart if it was asked for.
fix_gsod_pressure <- function(x) {
  if (!is.numeric(x$stp)) return(x)
  seen <- if (is.null(x$stp_attributes)) FALSE else suppressWarnings(as.numeric(x$stp_attributes)) %in% 1:24
  x$stp[x$stp %in% 999.9 & !seen] <- NA
  low <- which(x$stp < 100)
  x$stp[low] <- x$stp[low] + 1000
  x
}

# Asked for metric, the service converts wind and pressure in the global summary of
# the day, missing codes too, but not temperature or rain. It converts nothing in
# the hourly precipitation. So both are asked for as published and converted here.
CONVERTED_HERE <- c("global-summary-of-the-day", "coop-hourly-precipitation")

hourly_rain <- function(columns) grep("^(hr[0-9]{2}val|dlysum)$", columns, value = TRUE)

convert_units <- function(x, dataset, units) {
  metric  <- units == "metric"
  convert <- function(columns, f) {
    for (column in intersect(columns, names(x))) {
      if (is.numeric(x[[column]])) x[[column]] <<- f(x[[column]])
    }
  }
  if (dataset == "coop-hourly-precipitation") {
    # Published in hundredths of an inch
    convert(hourly_rain(names(x)), function(v) if (metric) round(v * 0.254, 2) else v / 100)
  } else if (metric) {
    convert(c("temp", "dewp", "max", "min"), function(v) round((v - 32) * 5 / 9, 1))
    convert("visib", function(v) round(v * 1.609344, 1))
    convert(c("wdsp", "mxspd", "gust"), function(v) round(v * 1852 / 3600, 1))
    convert("prcp", function(v) round(v * 25.4, 2))
    convert("sndp", function(v) round(v * 25.4, 1))
  } else {
    convert(c("slp", "stp"), function(v) round(v / 33.86389, 2))
  }
  x
}

# The marine archive has the heights of waves and swell as whole numbers of half
# metres (IMMA format, field WH). The service sends that number whatever the units.
marine_heights <- function(x, units) {
  for (column in intersect(c("wave_hgt", "swell_hgt", "hgt_of_swell2"), names(x))) {
    if (!is.numeric(x[[column]])) next
    metres <- x[[column]] / 2
    x[[column]] <- if (units == "metric") metres else round(metres / 0.3048, 1)
  }
  x
}


# Putting the result together --------------------------------------------------

# Replies for several periods, as one table with every column that any of them has.
stack <- function(tables) {
  full <- tables[vapply(tables, nrow, 1L) > 0L]
  if (length(full) == 0L) return(tables[[1L]])
  columns <- unique(unlist(lapply(full, names)))
  do.call(rbind, lapply(full, function(x) {
    x[setdiff(columns, names(x))] <- NA
    x[columns]
  }))
}

# Leave out columns with no data at all. The service sends one for every element of
# the dataset, about 150, and most stations have a few.
drop_empty_columns <- function(x) {
  id <- names(x) %in% c("station", "name", "date", "month", "day", "hour")
  x[id | !vapply(x, is_empty, NA)]
}

is_empty <- function(column) all(is.na(column))

# The service answers a request for an unknown station with no rows, and for an
# unknown data type with an empty column, and says nothing about it.
warn_if_empty <- function(x, station, datatypes, dataset) {
  absent <- station[!toupper(station) %in% toupper(x$station)]
  if (length(absent) > 0L) {
    cli::cli_warn(c(
      "No data for station{?s} {.val {absent}}.",
      "i" = if (dataset == "local-climatological-data-v2") {
        "Check the ID and the dates. This dataset is mostly for stations in the United States, with IDs such as {.val USW00094728}."
      } else {
        "Check the ID and the dates. {.fn noaa_coverage} shows what a weather station has recorded. If it has these dates, try again later: NOAA's service can leave out a station for a while."
      }
    ), call = NULL)
  }
  if (nrow(x) == 0L) return(invisible())
  empty <- vapply(column_name(datatypes), function(column) is_empty(x[[column]]), NA)
  if (any(empty)) {
    cli::cli_warn(c(
      "No values for data type{?s} {.val {datatypes[empty]}}.",
      "i" = "{.fn noaa_datatypes} lists the codes that a station reports."
    ), call = NULL)
  }
}

# What noaa_daily(), noaa_monthly(), noaa_annual(), noaa_normals() and noaa_get()
# share. `periods` is a list of one or more results of check_dates().
ncei_table <- function(dataset, station, periods, datatypes, units, bbox = NULL, include_flags,
                       include_location, drop_empty, cache, refresh, sorted = TRUE) {
  units <- check_units(units)
  check_flags(include_flags = include_flags, include_location = include_location,
              drop_empty = drop_empty, cache = cache, refresh = refresh)
  x <- stack(lapply(periods, function(period) {
    ncei_rows(dataset, station, period, datatypes, units, bbox, include_flags,
              include_location, cache, refresh)
  }))
  warn_if_empty(x, station, datatypes, dataset)
  if (drop_empty) x <- drop_empty_columns(x)
  if (sorted) x <- x[do.call(order, unname(as.list(x[intersect(c("station", "date"), names(x))]))), ]
  rownames(x) <- NULL
  x
}
