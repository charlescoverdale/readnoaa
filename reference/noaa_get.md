# Any dataset from NOAA's data service

For datasets without a function of their own, such as hourly weather or
observations from ships.
[`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md)
lists the common ones, and what each needs.

## Usage

``` r
noaa_get(
  dataset,
  station = NULL,
  start_date = NULL,
  end_date = NULL,
  datatypes = NULL,
  bbox = NULL,
  units = "metric",
  include_flags = FALSE,
  include_location = FALSE,
  drop_empty = is.null(datatypes),
  cache = TRUE,
  refresh = FALSE
)
```

## Source

NOAA National Centers for Environmental Information, [Access Data
Service](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation).

## Arguments

- dataset:

  Name of the dataset, such as `"global-hourly"`.

- station:

  One or more station IDs, or `NULL` for datasets that go by area.

- start_date, end_date:

  First and last day, as in
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md).
  Most datasets need them.

- datatypes:

  Codes of the variables you want. `local-climatological-data` (both
  editions) and `coop-hourly-precipitation` have codes in mixed case,
  such as `"HourlyDryBulbTemperature"`, which must be spelt exactly.

- bbox:

  An area, as `c(south, west, north, east)` in degrees. For an area
  across the 180 degree line, west is greater than east, as in
  `c(-20, 177, -15, -178)`.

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

A data frame with the columns of the dataset, in lower case. `date` is a
`Date`, or a date and time for hourly datasets. Some columns hold NOAA's
own codes as text, such as `tmp` in `global-hourly`, where `"+0228,5"`
is 22.8 degrees Celsius with quality code 5.

## Details

**Three of them have ended.** NOAA stopped adding to `global-hourly`,
`global-summary-of-the-day` and `local-climatological-data` on 29 August
2025. For hourly weather since then use `local-climatological-data-v2`,
which is mostly for stations in the United States. For the rest of the
world there is the
[worldmet](https://CRAN.R-project.org/package=worldmet) package: from
this service, NOAA's newest hourly dataset comes without its dates and
stations.

Station IDs differ between datasets. The daily, monthly and annual
summaries, the normals and `local-climatological-data-v2` use IDs such
as `"USW00094728"`. The three that have ended use IDs such as
`"72505394728"`.

## Times and units

- **`global-hourly` and `global-marine`** have times in UTC. Both
  editions of `local-climatological-data` give the station's local
  standard time, without daylight saving. R labels it UTC, and a message
  reminds you. New York is five hours behind UTC.

- **`local-climatological-data`**, both editions: a trace of rain or
  snow (`T`) is 0, as in GHCN-Daily. Letters that NOAA adds to a number,
  such as `s` for suspect, are removed. In the older edition, metric
  units are not metric throughout. NOAA leaves degree days, departures
  from normal and the heaviest short bursts of rain in Fahrenheit and
  inches, and the month's average wind (`awnd`) in miles per hour. Snow
  is in centimetres there, and in millimetres in version 2 and
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md).

- **`global-marine`**: heights of waves and swell are in metres, or feet
  in standard units, to the nearest half metre. NOAA sends them as a
  number of half metres in both, and readnoaa converts them. Their
  directions are in tens of degrees, from 1 to 36, with 0 for calm and
  37 or 38 for a confused sea. Wind in standard units is in knots. Other
  columns, such as `visibility` and `ship_spd`, hold codes that are
  explained in the [guide to the
  format](https://www.ncei.noaa.gov/data/international-comprehensive-ocean-atmosphere/v3/doc/R3.0-imma1_short.pdf).

- **`global-summary-of-the-day`**: days are UTC. Metric units are
  degrees Celsius, metres per second, kilometres, hectopascals and
  millimetres. Standard units are degrees Fahrenheit, knots, miles,
  inches of mercury and inches. `frshtt` is six digits, 1 or 0 for fog,
  rain, snow, hail, thunder and tornado. NOAA leaves out the thousands
  digit of station pressure (`stp`), and readnoaa puts it back. A
  pressure of exactly 999.9 looks like the missing code and is `NA`,
  unless `include_flags = TRUE` shows that it was measured.

- **`coop-hourly-precipitation`** is in millimetres, or inches in
  standard units.

- **Normals** are always in degrees Fahrenheit and inches. See
  [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md).
  Avoid the older `normals-hourly` (1981 to 2010): NOAA's service sends
  its pressure as 1.0 and its percentages ten times too high.

## Records from other countries

For places outside the United States, [NOAA's
documentation](https://www.ncei.noaa.gov/data/daily-summaries/doc/GHCND_documentation.pdf)
says that the data are for research, education and other non-commercial
use, and that neither they nor anything derived from them may be
provided to other users.

## See also

Other weather:
[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md),
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md),
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md),
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_get("global-summary-of-the-day", "72505394728", "2024-01-01", "2024-01-07",
           datatypes = c("TEMP", "GUST"))
)
#> Downloading global-summary-of-the-day (2024-01-01 to 2024-01-07) from NOAA.
#>       station                        name       date gust temp
#> 1 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-01   NA  5.8
#> 2 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-02   NA  2.1
#> 3 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-03   NA  3.6
#> 4 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-04 11.8  4.4
#> 5 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-05 10.3 -0.4
#> 6 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-06  9.8  1.2
#> 7 72505394728 NY CITY CENTRAL PARK, NY US 2024-01-07 15.4  2.3
options(op)
# }
```
