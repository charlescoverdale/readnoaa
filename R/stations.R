#' Find weather stations
#'
#' Search NOAA's list of the stations in GHCN-Daily, by name, area, what they
#' measure and how recent their record is.
#'
#' The list is downloaded once and saved. `datatypes` and `active_since` also need
#' NOAA's inventory, a file of 36 MB.
#'
#' @param bbox An area, as `c(south, west, north, east)` in degrees. For an area
#'   across the 180 degree line, west is greater than east, as in
#'   `c(-20, 177, -15, -178)`.
#' @param text Part of a station's name, in upper or lower case.
#' @param datatypes Codes such as `"TMAX"`. Only stations that measure all of them are
#'   returned.
#' @param active_since A year such as `2024`, or a date. Only stations with data in
#'   that year or later are returned. NOAA's inventory has years only, so the rest
#'   of a date is ignored. With `datatypes`, this applies to those variables.
#' @param regex If `TRUE`, `text` is a regular expression.
#' @param limit The most stations to return. A message says if there were more. Use
#'   `Inf` for all.
#' @param cache If `TRUE` (the default), use the saved list if there is one. See
#'   [readnoaa-package] for how long.
#' @param refresh If `TRUE`, download the list again.
#' @param element An old name for `datatypes`, which still works, with a warning.
#'
#' @return A data frame with one row for each station:
#' \describe{
#'   \item{station}{Station ID, to use in [noaa_daily()] and the others.}
#'   \item{latitude, longitude}{Position in degrees.}
#'   \item{elevation}{Height in metres. `NA` if NOAA has none.}
#'   \item{state}{US state or territory, or Canadian province.}
#'   \item{name}{Name.}
#'   \item{gsn_flag}{`"GSN"` if it is in the GCOS Surface Network.}
#'   \item{hcn_crn_flag}{`"HCN"` or `"CRN"` if it is in the U.S. Historical
#'     Climatology Network or the U.S. Climate Reference Network.}
#'   \item{wmo_id}{World Meteorological Organization number, if it has one.}
#' }
#' If no station matches, it has no rows.
#' @source NOAA National Centers for Environmental Information,
#'   [station list](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-stations.txt) and
#'   [inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).
#' @family weather stations
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_stations(text = "Heathrow"))
#' options(op)
#' }
noaa_stations <- function(bbox = NULL, text = NULL, datatypes = NULL, active_since = NULL,
                          regex = FALSE, limit = 25, cache = TRUE, refresh = FALSE,
                          element = NULL) {
  bbox      <- check_bbox(bbox)
  text      <- check_text(text, "text", "Heathrow", several = FALSE, null_ok = TRUE)
  datatypes <- check_datatypes(old_element(datatypes, element))
  year      <- check_year(active_since, "active_since")
  check_flags(regex = regex, cache = cache, refresh = refresh)
  check_number(limit, "limit", 0, Inf)

  x <- station_list(cache, refresh)
  if (!is.null(bbox)) x <- x[in_box(x, bbox), ]
  if (!is.null(text)) x <- x[name_matches(x$name, text, regex), ]
  x <- keep_measuring(x, datatypes, year, cache, refresh)
  first_rows(x, limit)
}


#' Find weather stations near a place
#'
#' The stations in GHCN-Daily within some distance of a point, nearest first.
#'
#' @inheritParams noaa_stations
#' @param lat,lon The point, in degrees. South and west are negative.
#' @param radius_km How far to look, in kilometres.
#'
#' @return A data frame like that of [noaa_stations()], with one more column,
#'   `distance_km`.
#' @inherit noaa_stations source
#' @family weather stations
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_nearby(51.5, -0.1, radius_km = 25))
#' options(op)
#' }
noaa_nearby <- function(lat, lon, radius_km = 50, datatypes = NULL, active_since = NULL,
                        limit = 25, cache = TRUE, refresh = FALSE, element = NULL) {
  check_point(lat, lon, radius_km)
  datatypes <- check_datatypes(old_element(datatypes, element))
  year      <- check_year(active_since, "active_since")
  check_flags(cache = cache, refresh = refresh)
  check_number(limit, "limit", 0, Inf)

  x <- station_list(cache, refresh)
  x$distance_km <- distance_km(lat, lon, x$latitude, x$longitude)
  x <- x[x$distance_km <= radius_km, ]
  x <- keep_measuring(x[order(x$distance_km), ], datatypes, year, cache, refresh)
  first_rows(x, limit)
}


#' What a station has measured, and when
#'
#' The first and last year of data for each variable at a station. Look here before
#' you download: many stations closed long ago, and some never measured what you
#' want.
#'
#' The years come from NOAA's inventory, a file of 36 MB that is downloaded once and
#' saved. They are the first and last with a value that passed NOAA's checks, so there
#' can be gaps between them.
#'
#' @inheritParams noaa_stations
#' @param station One or more station IDs, such as `"USW00094728"`. Only the IDs of
#'   daily data are in the inventory.
#' @param datatypes Codes such as `"TMAX"`, to see only those.
#'
#' @return A data frame with one row for each station and variable:
#' \describe{
#'   \item{station}{Station ID.}
#'   \item{element}{Code of the variable, such as `"TMAX"`.}
#'   \item{first_year, last_year}{First and last year with data that passed the checks.}
#'   \item{years}{Number of years from the first to the last.}
#' }
#' @source NOAA National Centers for Environmental Information,
#'   [inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).
#' @family weather stations
#' @export
#' @examples
#' \donttest{
#' op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
#' try(noaa_coverage("USW00094728", c("TMAX", "PRCP")))
#' options(op)
#' }
noaa_coverage <- function(station, datatypes = NULL, cache = TRUE, refresh = FALSE,
                          element = NULL) {
  station   <- check_text(station, "station", "USW00094728")
  datatypes <- check_datatypes(old_element(datatypes, element))
  check_flags(cache = cache, refresh = refresh)

  x <- station_inventory(cache, refresh)
  x <- x[x$station %in% station, c("station", "element", "first_year", "last_year")]
  absent <- setdiff(station, x$station)
  if (length(absent) > 0L) {
    cli::cli_warn(c(
      "NOAA's inventory of daily data does not have station{?s} {.val {absent}}.",
      "i" = "Find one with {.fn noaa_stations}."
    ))
  }
  if (!is.null(datatypes)) x <- x[x$element %in% datatypes, ]
  x$years <- x$last_year - x$first_year + 1L
  x <- x[order(x$station, x$element), ]
  rownames(x) <- NULL
  x
}


# NOAA's two files --------------------------------------------------------------

# Both have fixed columns, which the GHCN-Daily readme describes.
station_list <- function(cache = TRUE, refresh = FALSE) {
  ghcnd_file("ghcnd-stations.txt", "ghcnd_stations.rds", "the list of weather stations",
             cache, refresh, read = function(lines) {
    part <- function(from, to) {
      value <- trimws(substr(lines, from, to))
      value[!nzchar(value)] <- NA
      value
    }
    elevation <- as.numeric(part(32, 37))
    elevation[elevation %in% -999.9] <- NA
    data.frame(
      station = part(1, 11), latitude = as.numeric(part(13, 20)),
      longitude = as.numeric(part(22, 30)), elevation = elevation, state = part(39, 40),
      name = part(42, 71), gsn_flag = part(73, 75), hcn_crn_flag = part(77, 79),
      wmo_id = part(81, 85)
    )
  })
}

station_inventory <- function(cache = TRUE, refresh = FALSE) {
  ghcnd_file("ghcnd-inventory.txt", "ghcnd_inventory.rds",
             "the inventory of weather stations (36 MB, the first time only)",
             cache, refresh, read = function(lines) {
    data.frame(
      station = trimws(substr(lines, 1, 11)), latitude = as.numeric(substr(lines, 13, 20)),
      longitude = as.numeric(substr(lines, 22, 30)), element = trimws(substr(lines, 32, 35)),
      first_year = as.integer(substr(lines, 37, 40)), last_year = as.integer(substr(lines, 42, 45))
    )
  })
}

ghcnd_file <- function(name, file, what, cache, refresh, read) {
  noaa_download(
    paste0(NCEI_GHCND, name), list(), file, getOption("readnoaa.cache_days", 30),
    check = function(reply) {
      if (reply$status != 200L) noaa_no_reply("the website answered with an error (HTTP {reply$status})")
      lines <- strsplit(reply$text, "\r?\n")[[1L]]
      x <- suppressWarnings(read(lines[nzchar(lines)]))
      needed <- x[intersect(c("station", "latitude", "longitude", "first_year", "last_year"), names(x))]
      if (nrow(x) == 0L || anyNA(needed)) noaa_changed()
      x
    },
    what = what, cache = cache, refresh = refresh
  )
}


# Choosing stations -------------------------------------------------------------

# Longitude is measured eastwards from the west side, so a box may cross 180.
in_box <- function(x, bbox) {
  width <- bbox[4] - bbox[2]
  x$latitude >= bbox[1] & x$latitude <= bbox[3] &
    (width >= 360 | (x$longitude - bbox[2]) %% 360 <= width %% 360)
}

name_matches <- function(names, text, regex) {
  if (!regex) return(grepl(toupper(text), toupper(names), fixed = TRUE))
  found <- tryCatch(grepl(text, names, ignore.case = TRUE),
                    error = function(e) NULL, warning = function(w) NULL)
  if (is.null(found)) {
    cli::cli_abort("{.arg text} is not a valid regular expression: {.val {text}}.", call = NULL)
  }
  found
}

# Stations with data for every one of `datatypes`, in `year` or later.
keep_measuring <- function(x, datatypes, year, cache, refresh) {
  if (nrow(x) == 0L || (is.null(datatypes) && is.null(year))) return(x)
  inventory <- station_inventory(cache, refresh)
  if (!is.null(year)) inventory <- inventory[inventory$last_year >= year, ]
  if (is.null(datatypes)) return(x[x$station %in% inventory$station, ])
  for (code in datatypes) {
    x <- x[x$station %in% inventory$station[inventory$element == code], ]
  }
  x
}

first_rows <- function(x, limit) {
  if (nrow(x) > limit) {
    noaa_inform("Showing the first {limit} of {nrow(x)} stations. Use {.code limit = Inf} to see them all.")
    x <- x[seq_len(limit), ]
  }
  rownames(x) <- NULL
  x
}

# Great-circle distance, on a sphere with the Earth's mean radius.
distance_km <- function(lat1, lon1, lat2, lon2) {
  rad <- pi / 180
  a <- sin((lat2 - lat1) * rad / 2)^2 +
    cos(lat1 * rad) * cos(lat2 * rad) * sin((lon2 - lon1) * rad / 2)^2
  6371 * 2 * atan2(sqrt(a), sqrt(1 - a))
}

# `element` was the only name of this argument in version 0.2.2.
old_element <- function(datatypes, element) {
  if (is.null(element)) return(datatypes)
  cli::cli_warn("{.arg element} is now called {.arg datatypes}. Please use the new name.")
  if (is.null(datatypes)) element else datatypes
}
