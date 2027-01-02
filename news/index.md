# Changelog

## readnoaa (development version)

### Correction: the monthly wet-bulb temperature

- [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
  gave the average wet-bulb temperature (`AWBT`) ten times too small:
  2.1 C for the 21.15 C of July 2024 at Central Park, and 35.8 F for
  70.1 F. So did `noaa_get("global-summary-of-the-month")`. NOAA’s
  service makes the mistake when it converts units, so the package now
  asks for this variable as published and converts it. This takes one
  more request when the station has `AWBT`. Version 0.2.2 has the fault
  too.

### A station that NOAA leaves out for a while

- The warning for a station without data also says to try again later.
  On 30 December 2026 NOAA’s service had nothing for one in Minnesota,
  `USC00218450`. The next day it did.

### Variables of the normals

- [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md)
  found nothing for monthly, daily and hourly normals between 11 January
  and 9 February of any year, and said to check the station. It asked
  for 31 days that ran past New Year, and NOAA answers that with no
  rows. It now asks for the whole year, and stops if both dates are
  given and are in different years.
- The README said that an unknown station or variable is an error. It is
  a warning.

### Cut to fifteen functions

The functions that download data are all here, with four new ones for
tides and the sea. What went are old names and a list of saved files.

| Removed | Use instead |
|----|----|
| `list_datasets()` | [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md) |
| `list_datatypes()` | [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md) |
| `clear_cache()` | [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md) |
| `cache_info()`, `noaa_cache_info()` | `list.files(tools::R_user_dir("readnoaa", "cache"))` |

In
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md),
[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
and
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
the argument `element` is now `datatypes`, as in the other functions.
The old name still works, with a warning.

### If you used a removed function

These faults are in version 0.2.2:

- `list_datatypes()` gave the codes of daily data for the monthly and
  annual summaries, so `HTDD` was missing, and at most stations `TAVG`.
  For the normals and `local-climatological-data` it gave codes in a
  spelling for which NOAA sends an empty column, such as
  `"MLY_TMAX_NORMAL"` for `"MLY-TMAX-NORMAL"`.
- `clear_cache()` deleted everything in its folder. If
  `options(readnoaa.cache_dir = )` pointed at a folder with your own
  work in it, it deleted that too. The usual folder was never affected.

### Corrections: results change

- An end date given as a month means the last day of that month. It
  meant the first, so
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
  for Central Park from `"2024-01"` to `"2024-12"` stopped on 1
  December: 336 days and 1,062.9 mm of rain, which are now 366 days and
  1,178.0 mm.
- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
  includes the average temperature of each month (`mly_tavg_normal`) and
  the number of hot and cold days if you ask for everything. NOAA’s
  service leaves them out unless they are named.
- Pressure in the hourly normals was 1.0 in every hour. It is now in
  hectopascals, such as 1018.2.
- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
  gives `NA` for a normal that NOAA could not work out. It gave -9999,
  so the average of the daily median snowfall at JFK airport was -7,868
  inches, and is now 0.8. The 1981 to 2010 normals in
  [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
  have more such codes, which are `NA` too, and -7777, which NOAA uses
  for a value that rounds to zero and is now 0.
- [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
  for more than a year turned a column of numbers into text if one of
  the years had no reading, such as wind speed at Central Park
  before 1984. It is a column of numbers.
- If nothing matches, you get a table with the usual columns and no
  rows, and a warning that names the stations. It had no columns either,
  and there was no warning.
- `noaa_get("global-summary-of-the-day")` is in metric units, with `NA`
  for a missing value. NOAA’s service converts only some columns, and
  the missing codes too: Central Park on 1 January 2024 had a
  temperature of 42.5 and gusts of 514.4 metres a second, and now has
  5.8 and `NA`. Station pressure (`stp`) has the thousands digit that
  NOAA leaves out: 11.1 is now 1011.1. `frshtt` is text, so `"010000"`
  keeps its six digits.
- `noaa_get("coop-hourly-precipitation")` is in millimetres, or inches
  if you ask. It was in hundredths of an inch whatever `units` said: 31
  is now 7.87.
- `noaa_get("local-climatological-data")` gives 0 for a trace of rain or
  snow, as the daily data do, and keeps numbers that have a letter after
  them, such as `"2.82V"`. Both were `NA`: 131 of the 953 hourly
  readings of rain at Central Park in January 2024. Its times are local,
  not UTC, and a message says so.
- `noaa_get("global-marine")` gives the heights of waves and swell in
  metres, or feet in standard units. NOAA sends them as a number of half
  metres in both, so a wave of 2 metres was 4.
- [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
  takes `bbox` in the order that its help page gives. NOAA refused that
  order, so `global-marine` could not be used.
- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  find stations on both sides of the 180 degree line, and near the
  poles. Within 300 km of Fiji (longitude 179.9) there are 22, not 18.
- `active_since` may be a date. `"2024-06-01"` used to give no stations.
- Codes may be in upper or lower case. `"tmax"` gave a column of `NA`.
- Columns that are blank in every row are left out, such as
  `station_info`.

### New

- [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
  gives tide predictions,
  [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
  and
  [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
  what NOAA’s gauges measured, and
  [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  finds the station.
- `noaa_get("local-climatological-data-v2")` has hourly weather since
  August 2025, in metric units throughout. It is mostly for stations in
  the United States. For a station that it does not have you get no
  rows, and a warning that says so.
- If NOAA’s website is down, an old saved copy is used, with a warning
  that gives its date. It was an error.
- [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md)
  says which three datasets NOAA stopped updating in August 2025.
- A web page, or a file that NOAA has changed, is never taken for data.
  The message says what could not be fetched, from where, and what to
  do.
- A wrong input stops at once, with a message that names the argument.
- A code or a station without data is named in a warning, and so is text
  that was lost from a column of numbers.
- [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  and
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
  say how many stations there were if they show only the first 25.
- The help of
  [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md)
  says that the columns for the first and last freeze (`fzf0` to `fzf9`)
  hold a temperature, and that the date is in the flags.
- The help pages say how to find values that failed NOAA’s checks, what
  a missing day looks like, that a trace of rain is 0, and which times
  are local. That of
  [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md)
  says that heating degree days are for a season that ends in June.
- Station IDs may be in lower case, and one that is given twice counts
  once.
- [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
  with only a `start_date` runs to the end of that year. After 2020 it
  stopped with an error about a date that you had not given.
- `options(readnoaa.quiet = TRUE)` turns off the messages.

### Fixes

- A request that hangs stops after a minute without data. It could
  freeze R for good.
- Requests are spaced out, at about one every two seconds. The first 18
  used to go at once.
- [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
  deletes only files that the package saved.
- A saved copy that was cut short is downloaded again.
- The package needs httr2 1.2.2 or later, and rlang.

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

- `list_datasets()` no longer advertises
  `noaa-global-surface-temperature`, which the data service rejects as
  an unsupported dataset. A `requires` column records the datasets that
  need a date window or a bounding box.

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

- `cache_info()` lists cached responses with their size and age.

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

- `list_datatypes()` reports what a station actually records, read from
  the element inventory, rather than the dataset’s full column schema.
  It previously reported 149 codes for a station recording about 20. It
  also accepts `start_date` and `end_date` to show only elements
  recorded during a window, and no longer probes a hard-coded week in
  2024.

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
