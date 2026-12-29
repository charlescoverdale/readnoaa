# Monthly weather

Average temperature, total rain and more than 40 other summaries for
each month, from NOAA's Global Summary of the Month.

## Usage

``` r
noaa_monthly(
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
with one row for each station and month. `date` is the first day of the
month. A month that NOAA has nothing for has no row. A month that is
only partly in the period you ask for is given whole.

## Details

NOAA works these out from
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md).
It leaves out values that failed a quality check, and gives no average
temperature for a month with more than five days missing, or more than
three in a row. A total, such as rain, can leave out up to five days.
With `include_flags = TRUE`, the columns ending in `_attributes` show
how many days were missing.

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
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md),
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_monthly("USW00094728", "2024-01", "2024-12", c("TAVG", "PRCP"))
)
#> Downloading global-summary-of-the-month (2024-01-01 to 2024-12-31) from NOAA.
#>        station                        name       date  prcp tavg
#> 1  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01 134.1  2.8
#> 2  USW00094728 NY CITY CENTRAL PARK, NY US 2024-02-01  52.1  4.5
#> 3  USW00094728 NY CITY CENTRAL PARK, NY US 2024-03-01 230.3  9.0
#> 4  USW00094728 NY CITY CENTRAL PARK, NY US 2024-04-01  88.3 13.1
#> 5  USW00094728 NY CITY CENTRAL PARK, NY US 2024-05-01 104.4 18.3
#> 6  USW00094728 NY CITY CENTRAL PARK, NY US 2024-06-01  43.4 23.9
#> 7  USW00094728 NY CITY CENTRAL PARK, NY US 2024-07-01 106.7 26.5
#> 8  USW00094728 NY CITY CENTRAL PARK, NY US 2024-08-01 178.2 23.9
#> 9  USW00094728 NY CITY CENTRAL PARK, NY US 2024-09-01  40.1 20.4
#> 10 USW00094728 NY CITY CENTRAL PARK, NY US 2024-10-01   0.3 16.1
#> 11 USW00094728 NY CITY CENTRAL PARK, NY US 2024-11-01  85.0 10.8
#> 12 USW00094728 NY CITY CENTRAL PARK, NY US 2024-12-01 115.1  3.5
options(op)
# }
```
