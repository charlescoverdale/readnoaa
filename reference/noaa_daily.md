# Daily weather

Temperature, rain, snow and wind for each day at one or more weather
stations, from NOAA's Global Historical Climatology Network daily
(GHCN-Daily).

## Usage

``` r
noaa_daily(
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

NOAA National Centers for Environmental Information,
[GHCN-Daily](https://www.ncei.noaa.gov/products/land-based-station/global-historical-climatology-network-daily).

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

A data frame with one row for each station and day, sorted by both:

- station:

  Station ID.

- name:

  Name of the station.

- date:

  The day, a `Date`.

- prcp, tmax, tmin, ...:

  One column of numbers for each variable, named after its code in lower
  case.

If nothing matches, it has no rows, and a warning names the stations.

## Details

Many stations closed long ago, and some report months late. Check with
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
before you rely on one.

A period of more than a year is fetched one calendar year at a time,
which takes about two seconds a year. For long series,
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
and
[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md)
need one request.

## Missing days

A day on which the station reported nothing has no row. A day with some
readings has `NA` for the others. Count the rows before you add up a
year of rain.

A trace, too little rain or snow to measure, is 0. With
`include_flags = TRUE` its first mark is `T`. Central Park had 44 such
days of rain in 2024.

## Values that failed a quality check

NOAA runs automatic checks on every value and marks the ones that fail,
but still publishes them. This function returns them like any other
value. To find them, ask for `include_flags = TRUE`. Each variable then
has a second column, such as `tmax_attributes`, with marks separated by
commas: the measurement flag, the quality flag and the source. Anything
in the second place means that the value failed a check, such as `I` for
one that does not agree with the other readings. To remove them:

    failed <- grepl("^[^,]*,[^,]", x$tmax_attributes)
    x$tmax[failed] <- NA

The [GHCN-Daily
readme](https://www.ncei.noaa.gov/pub/data/ghcn/daily/readme.txt) lists
the flags. Monthly and annual summaries leave these values out.

## What a day is

A day is 24 hours in local time, up to midnight or to the hour at which
the station is read. Outside the United States many values come from the
Global Summary of the Day (source flag `S`, or `2` for its successor),
which is made from hourly reports, generally for a day that ends at
midnight UTC. NOAA says that values with the flag `S` may differ a lot
from the true daily value, above all for rain.

## Records from other countries

For places outside the United States, [NOAA's
documentation](https://www.ncei.noaa.gov/data/daily-summaries/doc/GHCND_documentation.pdf)
says that the data are for research, education and other non-commercial
use, and that neither they nor anything derived from them may be
provided to other users.

## See also

Other weather:
[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md),
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md),
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md),
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_daily("USW00094728", "2024-01-01", "2024-01-07", c("TMAX", "TMIN"))
)
#> Downloading daily-summaries (2024-01-01 to 2024-01-07) from NOAA.
#>       station                        name       date tmax tmin
#> 1 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  8.3  1.7
#> 2 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  5.6 -1.6
#> 3 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  6.1  1.1
#> 4 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  7.2 -2.1
#> 5 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-05  2.8 -3.2
#> 6 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-06  3.3 -0.5
#> 7 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-07  3.3  1.1
options(op)
# }
```
