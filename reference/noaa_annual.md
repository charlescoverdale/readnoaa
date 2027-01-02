# Annual weather

Average temperature, total rain and other summaries for each year, from
NOAA's Global Summary of the Year.

## Usage

``` r
noaa_annual(
  station,
  start_date,
  end_date,
  datatypes = NULL,
  units = "metric",
  include_flags = FALSE,
  include_location = FALSE,
  drop_empty = is.null(datatypes),
  cache = TRUE,
  refresh = FALSE
)
```

## Source

NOAA National Centers for Environmental Information, Global Summary of
the Month and Global Summary of the Year. How they are made is in the
[description](https://www.ncei.noaa.gov/data/global-summary-of-the-month/doc/GSOM_GSOY_Description_Document_v1.0.2_20200219.pdf).

## Arguments

- station:

  One or more station IDs, such as `"USW00094728"` for Central Park in
  New York. NOAA allows 100 at a time. Find them with
  [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  or
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md).

- start_date, end_date:

  First and last day, as `"2024-01-31"` or a `Date`. A month, such as
  `"2024-01"`, means its first day in `start_date` and its last in
  `end_date`.

- datatypes:

  Codes of the variables you want, such as `c("TMAX", "PRCP")`. The
  default, `NULL`, gives everything the station has. A code without data
  gives a column of `NA` and a warning. See
  [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md).

- units:

  `"metric"` (the default: degrees Celsius, millimetres, metres per
  second) or `"standard"` (degrees Fahrenheit, inches, miles per hour).

- include_flags:

  If `TRUE`, add NOAA's flags for each variable.

- include_location:

  If `TRUE`, add the station's latitude, longitude and elevation in
  metres.

- drop_empty:

  If `TRUE`, leave out variables without any data. This is the default
  unless you name `datatypes`.

- cache:

  If `TRUE` (the default), save each download and use it again. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

- refresh:

  If `TRUE`, download again even if there is a saved copy.

## Value

A data frame like that of
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md),
with one row for each station and year. `date` is 1 January, also for
the figures of a year that starts in another month. A year that NOAA has
nothing for has no row. A year that is only partly in the period you ask
for is given whole.

## Details

NOAA works these out from the months in
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md).
The average for a year gives every month the same weight, and is missing
if a month is missing. Values that failed a quality check are left out.

## Years that do not start in January

Heating degree days (`htdd`) are for a heating season. North of the
equator the figure for 2025 is for July 2024 to June 2025, and at
Central Park that is 2,387 degree days, against 2,567 for the calendar
year. South of the equator it is cooling degree days (`cldd`) that run
from July to June. For degree days in a calendar year, add up
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md).

The columns for the first and last freeze (`fzf0` to `fzf9`) are for a
year that starts on 1 August, and hold the temperature on the day, not
the date. The date is in the flags: with `include_flags = TRUE`,
`"W,1125"` in `fzf0_attributes` means 25 November.

## Changes at the station

The figures are not adjusted for changes at the station, such as a new
thermometer, a move, or a city that grew around it. A trend can come
from any of these.

## Records from other countries

For places outside the United States, [NOAA's
documentation](https://www.ncei.noaa.gov/data/daily-summaries/doc/GHCND_documentation.pdf)
says that the data are for research, education and other non-commercial
use, and that neither they nor anything derived from them may be
provided to other users.

## See also

Other weather:
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md),
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md),
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md),
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_annual("USW00094728", "2015-01-01", "2024-12-31", "TAVG")
)
#> Downloading global-summary-of-the-year (2015-01-01 to 2024-12-31) from NOAA.
#>        station                        name       date tavg
#> 1  USW00094728 NY CITY CENTRAL PARK, NY US 2015-01-01 13.7
#> 2  USW00094728 NY CITY CENTRAL PARK, NY US 2016-01-01 14.0
#> 3  USW00094728 NY CITY CENTRAL PARK, NY US 2017-01-01 13.5
#> 4  USW00094728 NY CITY CENTRAL PARK, NY US 2018-01-01 13.3
#> 5  USW00094728 NY CITY CENTRAL PARK, NY US 2019-01-01 13.1
#> 6  USW00094728 NY CITY CENTRAL PARK, NY US 2020-01-01 14.1
#> 7  USW00094728 NY CITY CENTRAL PARK, NY US 2021-01-01 13.8
#> 8  USW00094728 NY CITY CENTRAL PARK, NY US 2022-01-01 13.5
#> 9  USW00094728 NY CITY CENTRAL PARK, NY US 2023-01-01 14.4
#> 10 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01 14.4
options(op)
# }
```
