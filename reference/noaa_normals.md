# Normal weather, 1991 to 2020

What is usual at a station for each hour, day or month: NOAA's averages
for the thirty years from 1991 to 2020. Most of the stations are in the
United States.

## Usage

``` r
noaa_normals(
  station,
  period = "monthly",
  datatypes = NULL,
  start_date = NULL,
  end_date = NULL,
  include_flags = FALSE,
  include_location = FALSE,
  drop_empty = is.null(datatypes),
  cache = TRUE,
  refresh = FALSE
)
```

## Source

NOAA National Centers for Environmental Information, [U.S. Climate
Normals](https://www.ncei.noaa.gov/products/land-based-station/us-climate-normals).

## Arguments

- station:

  One or more station IDs, such as `"USW00094728"` for Central Park in
  New York. NOAA allows 100 at a time. Find them with
  [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
  or
  [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md).

- period:

  `"monthly"` (12 rows), `"daily"` (366), `"hourly"` (8,760) or
  `"annual"` (one row, with figures for the year and the seasons).

- datatypes:

  Codes of the normals you want, such as `"MLY-TAVG-NORMAL"`. The
  default, `NULL`, gives everything the station has.

- start_date, end_date:

  For daily and hourly normals, the part of the year you want, as dates
  in any one year. The default is the whole year. For December to
  February, ask for the whole year and keep the rows you need.

- include_flags:

  If `TRUE`, add columns that say how complete the record behind each
  normal is, and how many years it has.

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

A data frame with `station`, `name`, `date`, `month`, `day` and `hour`
(as far as the period has them), and a column for each normal, such as
`mly_tavg_normal`.

## Details

**Normals are in degrees Fahrenheit and inches**, as NOAA publishes
them, with wind in miles per hour and pressure in hectopascals. There is
no metric option, because NOAA's service gets some columns wrong: it
turns temperature ranges negative. Celsius is `(x - 32) * 5 / 9`, and
millimetres are `x * 25.4`.

A normal has no year, so `date` is text, such as `"01-31"`. Use the
columns `month`, `day` and `hour` to match normals to observations. A
normal that NOAA could not work out is `NA`.

## See also

Other weather:
[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md),
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md),
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md),
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_normals("USW00094728", "monthly", c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
)
#> Downloading normals-monthly-1991-2020 from NOAA.
#>        station                         name date month mly_prcp_normal
#> 1  USW00094728 NEW YORK CNTRL PK TWR, NY US   01     1            3.64
#> 2  USW00094728 NEW YORK CNTRL PK TWR, NY US   02     2            3.19
#> 3  USW00094728 NEW YORK CNTRL PK TWR, NY US   03     3            4.29
#> 4  USW00094728 NEW YORK CNTRL PK TWR, NY US   04     4            4.09
#> 5  USW00094728 NEW YORK CNTRL PK TWR, NY US   05     5            3.96
#> 6  USW00094728 NEW YORK CNTRL PK TWR, NY US   06     6            4.54
#> 7  USW00094728 NEW YORK CNTRL PK TWR, NY US   07     7            4.60
#> 8  USW00094728 NEW YORK CNTRL PK TWR, NY US   08     8            4.56
#> 9  USW00094728 NEW YORK CNTRL PK TWR, NY US   09     9            4.31
#> 10 USW00094728 NEW YORK CNTRL PK TWR, NY US   10    10            4.38
#> 11 USW00094728 NEW YORK CNTRL PK TWR, NY US   11    11            3.58
#> 12 USW00094728 NEW YORK CNTRL PK TWR, NY US   12    12            4.38
#>    mly_tavg_normal
#> 1             33.7
#> 2             35.9
#> 3             42.8
#> 4             53.7
#> 5             63.2
#> 6             72.0
#> 7             77.5
#> 8             76.1
#> 9             69.2
#> 10            57.9
#> 11            48.0
#> 12            39.1
options(op)
# }
```
