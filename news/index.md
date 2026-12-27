# Changelog

## readnoaa (development version)

### Bug fixes

Most of these came from an audit of every exported function against
NOAA’s own files.

- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md),
  and
  [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
  for the normals datasets, return `NA` where NCEI publishes its missing
  code. **Results change**: the code, -9999, was returned as a number,
  so the mean of JFK’s daily median snowfall was -7,868 inches and is
  now 0.8. The 1981-2010 normals (`noaa_get("normals-daily")` and so on)
  also use -5555 and -6666, now `NA`, and -7777, now 0: NCEI uses it for
  a value that rounds to zero.

- An end date given as a month means the last day of that month, in
  every function. **Results change**: it meant the first, so
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
  for Central Park from `"2024-01"` to `"2024-12"` stopped on 1
  December. It returned 336 days and 1,062.9 mm of rain, and now returns
  366 days and 1,178.0 mm. The new tide and water functions had the same
  fault.

- `noaa_get("global-summary-of-the-day")` returns metric units, and `NA`
  for NCEI’s missing codes. **Results change**: NCEI’s service converts
  only part of this dataset, codes included. Central Park on 1 January
  2024 had a temperature of 42.5 and a gust of 514.4 m/s, and now has
  5.8 C and `NA`. `frshtt` is text, so `"010000"` keeps its six
  positions. NCEI drops the thousands digit of station pressure, `stp`:
  11.1 is now 1011.1, and 999.9, almost always the missing code cut
  short, is now `NA`.

- `noaa_get("coop-hourly-precipitation")` returns millimetres, or inches
  for `units = "standard"`, and `NA` for the missing code. **Results
  change**: it returned hundredths of an inch whatever `units` said, so
  31 is now 7.87.

- `noaa_get("local-climatological-data")` returns 0 for a trace of rain
  or snow, as GHCN-Daily does, and keeps numbers that carry a letter,
  such as `"2.82V"`. **Results change**: they became `NA` without a word
  (131 of 953 hourly rain readings at Central Park in January 2024). Its
  times are the station’s local standard time, not UTC; the help and a
  message now say so.

- Any other text lost from a numeric column is counted in a warning. The
  strings of flags in `global-marine`, such as `trim_flag`, stay as
  text.

- [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
  takes `bbox` in the order its help gives, south, west, north, east.
  The service refused that order, which made `global-marine` unusable as
  documented.

- [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md),
  [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  find stations across the 180 degree line, and accept longitudes up
  to 360. **Results change** near the line: 300 km around Fiji
  (longitude 179.9) gave 18 stations and now gives 22.
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  could also miss stations close to the poles.

- `datatypes` are matched in upper or lower case, and a code with no
  data gives a warning. `"tmax"` returned a column of `NA`.

- A station that returns no data is named in a warning.

- [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md)
  lists what the monthly and annual summaries hold, such as `TAVG` and
  `HTDD`. It listed the daily codes. For the normals and
  `local-climatological-data` it gives codes as the service spells them
  (`"MLY-TMAX-NORMAL"`, not `"MLY_TMAX_NORMAL"`), so they can be
  requested.

- [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
  deletes only files readnoaa wrote. It deleted everything in the cache
  folder, including your own files if the folder was one you use.
  [`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md)
  lists the same files.

- `units` must be `"metric"` or `"standard"`, in any case. Anything else
  was accepted silently.

- A Great Lakes gauge asked for a tidal datum gets a hint about the
  datum, not the station ID. An HTTP error on the station list is
  reported as such, not as a lost connection.

- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  now accept `active_since` as a date (`"2024-06-01"`, `"2024-06"` or a
  `Date`) as well as a year. A date string used to coerce to `NA` and
  silently return no stations; anything unparseable is now an error.

### Tides and water levels

- Three new functions cover NOAA’s CO-OPS tides and currents service,
  which no maintained CRAN package wrapped since rnoaa was archived:
  [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
  returns tide predictions (high/low, hourly or six-minute, past or
  future),
  [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
  returns observed water levels from tide gauges (six-minute, hourly or
  monthly means), and
  [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  finds stations by name, state, bounding box or distance from a point.
  Long requests are split to fit NOAA’s per-call limits, times are
  returned in UTC with an optional display time zone, and predictions
  are cached permanently while recent preliminary observations are never
  cached. A new vignette, “Tides and water levels”, walks through spring
  tides, storm surge and sea-level trends.

- [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
  returns hourly or six-minute water temperature from the CO-OPS
  sensors, most of them on tide gauges, with NOAA’s quality flags and
  gaps as `NA`. Find the roughly 240 sensors with
  `noaa_tide_stations(type = "watertemp")`. Until now readnoaa had no
  water temperature at all: GHCN-Daily records air temperature on land.

### Renamed functions

- Four exports gain the `noaa_` prefix so that every function in the
  package shares it and none clashes with functions in other packages:
  [`cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  is now
  [`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md),
  [`clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  is now
  [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md),
  [`list_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  is now
  [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md),
  and
  [`list_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  is now
  [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md).
  The old names still work but give a deprecation warning, and will be
  removed in a later release.

- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md),
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  and
  [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
  take `datatypes` instead of `element`, matching the data functions.
  `element` still works but gives a deprecation warning.

- Set `options(readnoaa.quiet = TRUE)` to silence progress and status
  messages. Warnings and errors still show.

### Other changes

- Requests are limited to three (NCEI) or five (tides) in ten seconds,
  as intended; the first 18 or 30 used to go at once. If NOAA asks for a
  wait of over 20 seconds, that is an error and not a pause that could
  last an hour. readnoaa now needs httr2 1.2.2 or later.

- Requests to NCEI now time out instead of hanging. httr2 sets no
  transfer timeout, so a server that accepted the connection and then
  stalled froze the R session indefinitely. Every request now gives up
  if the connection takes more than 20 seconds to open or the transfer
  stalls for 60 seconds, and reports the usual “Failed to connect”
  error. Slow but progressing downloads, such as the ~36 MB GHCN-Daily
  element inventory, still finish. Set
  `options(readnoaa.timeout = <seconds>)` for a hard cap on the whole
  request. This affected every data function,
  [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md),
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  and
  [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md).

## readnoaa 0.2.2

CRAN release: 2026-11-01

### Normals mixed units, and some values were wrong

The NCEI normals are published in US customary units, and the help page
said
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
returned inches and degrees Fahrenheit. But the request asked for metric
units, and the normals endpoint applies those inconsistently: it
converts precipitation, snowfall, and monthly maximum and minimum
temperature, but not monthly average temperature, and it converts
temperature ranges as if they were temperatures. For Central Park in
January it returned precipitation of 92.5 (millimetres) beside an
average temperature of 33.7 (Fahrenheit), a maximum of 4.2 (Celsius),
and a diurnal temperature range of -11.4, where the published value is
11.5 F (6.4 C). Nothing in the output said the units differed.

[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md),
and
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
for any `normals-` dataset, now request standard units, so every column
is in the units the help page documents: 3.64 inches, 33.7 F, 39.5 F and
11.5 F. Precipitation, snowfall and most temperature normals therefore
change from 0.2.1. The observational datasets convert consistently and
still default to metric.

### Citation

`citation("readnoaa")` reported version 0.1.0 whatever version was
installed. It now reads the installed version.

## readnoaa 0.2.1

CRAN release: 2026-09-09

Resubmission of 0.2.0, which CRAN’s incoming checks rejected on
2026-09-08. Three problems, all now fixed.

- `write_cache()` failed on Windows. The connection to the temporary
  file was closed by [`on.exit()`](https://rdrr.io/r/base/on.exit.html),
  which registers against the enclosing function’s frame rather than the
  `tryCatch` block, so the handle was still open when
  [`file.rename()`](https://rdrr.io/r/base/files.html) ran. Unix renames
  an open file without complaint; Windows refuses, so every cache write
  silently returned `FALSE` on that platform. The connection is now
  closed before the rename. This was invisible locally and only surfaced
  on CRAN’s Windows builder.

- The `DESCRIPTION` cited the bare NCEI Data Service endpoint, which
  answers HTTP 400 to a request with no query parameters and so reads as
  a broken link. It now points at the NCEI API user documentation. The
  endpoint the package actually calls is unchanged.

- The README linked WMO guidance on `library.wmo.int`, a host that is
  currently unreachable and returned an HTTP/2 protocol error. Replaced
  with a plain citation to WMO-No. 1203, which cannot rot.

## readnoaa 0.2.0

### Examples now fail gracefully when the NCEI API is unreachable

Every `\donttest{}` example that reaches the NCEI API is wrapped in
[`try()`](https://rdrr.io/r/base/try.html). 9 blocks were affected. CRAN
runs these in its additional-issues donttest check, on build machines
the upstream host routinely refuses or rate-limits, and an example that
could not reach it was an ERROR rather than a printed condition. The
`options(op)` cache restore stays outside the
[`try()`](https://rdrr.io/r/base/try.html) so it runs either way.

This is the CRAN Repository Policy requirement that a package using an
internet resource fail gracefully when the resource is unavailable. It
is the rule obr was archived under on 2026-08-22.

### Bug fixes

- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
  works for all periods. `period = "annual"` requested
  `normals-annual-1991-2020`, which NCEI does not recognise; the annual
  normals are published as `normals-annualseasonal-1991-2020`.
  `period = "daily"` sent no date window, which that dataset requires.
  Both previously failed with HTTP 400 on every call, leaving
  `"monthly"` as the only period that worked. `period = "hourly"` has
  been added.

- Hourly datasets no longer lose their timestamps. `global-hourly` and
  `local-climatological-data` publish ISO 8601 timestamps, which the
  date parser did not recognise and silently converted to `NA`,
  discarding the time axis of every hourly request. These now return a
  `POSIXct` column in UTC.

- Station identifiers are no longer corrupted. Values were type-guessed
  on read, so ISD and GSOD identifiers with leading zeros lost them:
  Heathrow’s `"03772099999"` became the number `3772099999`. All columns
  are now read as character and coerced explicitly.

- Requests for many stations no longer fail. The cache filename embedded
  the full station list, so a request for roughly fifteen or more
  stations exceeded the 255-character filename limit and aborted. Cache
  keys now use a readable prefix plus a digest, and stay within the
  limit for any request.

- Empty responses are no longer cached. A request whose window ran past
  what NCEI had published was written to the cache and served from there
  indefinitely, so the missing days never appeared even after NOAA
  published them. Responses with no observations are now never cached,
  and an empty result returns a zero-row data frame instead of raising
  an error.

- Missing elevations are `NA` rather than `-999.9`. The GHCN-Daily
  sentinel value was returned as though it were a real measurement for
  4,619 stations.

- `noaa_stations(text = )` matches literally. The search string was
  passed straight to [`grepl()`](https://rdrr.io/r/base/grep.html) as a
  regular expression, so a name containing punctuation such as
  `"ST. LOUIS ("` raised an invalid-regex error, and metacharacters
  silently matched more than intended. Pass `regex = TRUE` for the old
  behaviour.

- API errors report what actually went wrong. A failed request reported
  only its status code, discarding the explanation NCEI returns in the
  response body, such as `boundingBox: A bounding box is required.`

- [`list_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  no longer advertises `noaa-global-surface-temperature`, which the data
  service rejects as an unsupported dataset. A `requires` column records
  the datasets that need a date window or a bounding box.

- Column names containing hyphens now use underscores rather than dots,
  so a normals column matches the code that was requested:
  `MLY-TAVG-NORMAL` returns as `mly_tavg_normal`.

- Retries now cover HTTP 500, 502, and 504 alongside 429 and 503.

### New features

- [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
  reports the first and last year of data for every element a station
  records, from the GHCN-Daily element inventory. This answers how
  current a station is before you request data from it, which matters
  because coverage varies from a few days for US stations to over a year
  for some international ones, and some listed stations stopped
  reporting years ago.

- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  accept `element` and `active_since` to return only stations that
  record a given variable, or that were still reporting in a given year.

- [`cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  lists cached responses with their size and age.

- All data functions accept `refresh` to bypass the cache for a single
  call.

### Cache behaviour

- Cached responses now expire. A request whose window reaches into the
  last five weeks is treated as provisional and expires after one day,
  because NCEI publishes recent observations with a lag and revises
  them; older windows expire after 30 days. Previously nothing ever
  expired, so a result fetched during the publication lag was served
  indefinitely. Configurable through `readnoaa.cache_days_recent` and
  `readnoaa.cache_days`.

- Cache writes are atomic, so an interrupted download cannot leave a
  truncated file that is later served as valid data.

### Other changes

- Requests that do not name `datatypes` now drop columns containing no
  data at all. An unfiltered `daily-summaries` request returned 152
  columns of which around 130 were entirely empty. Pass
  `drop_empty = FALSE` to keep them.

- [`list_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-deprecated.md)
  reports what a station actually records, read from the element
  inventory, rather than the dataset’s full column schema. It previously
  reported 149 codes for a station recording about 20. It also accepts
  `start_date` and `end_date` to show only elements recorded during a
  window, and no longer probes a hard-coded week in 2024.

- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  return the station metadata that was previously discarded when
  parsing: `state`, `gsn_flag`, `hcn_crn_flag`, and `wmo_id`.

- Multi-year daily requests union their column sets across chunks rather
  than assuming every year returns the same elements.

- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
  documents that the NCEI normals datasets are published in US customary
  units and ignore the `units` parameter.

- README station identifiers corrected. Five of the nine listed were
  wrong: `USW00014739` is Boston, not Chicago O’Hare (`USW00094846`);
  `UKW00035054` is West Malling, not Heathrow (`UKM00003772`);
  `UKE00105915` is Hampstead; `FRE00104898` does not exist
  (Paris-Montsouris is `FRM00007156`); and Sydney Observatory Hill
  stopped reporting in 2020.

## readnoaa 0.1.2

- Fixed edge case in CSV numeric coercion where columns with all-NA
  original values could be incorrectly converted.

## readnoaa 0.1.1

CRAN release: 2026-03-19

- Examples now cache to
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) instead of the
  user’s home directory, fixing CRAN policy compliance for `\donttest`
  examples.
- Cache directory is now configurable via
  `options(readnoaa.cache_dir = ...)`.

## readnoaa 0.1.0

- Initial release.
- Daily, monthly, annual, and climate normals data retrieval.
- Generic fetcher for any NCEI dataset.
- Station discovery by location, bounding box, or text search.
- Local caching of downloaded data.
