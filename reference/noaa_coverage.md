# What a station has measured, and when

The first and last year of data for each variable at a station. Look
here before you download: many stations closed long ago, and some never
measured what you want.

## Usage

``` r
noaa_coverage(
  station,
  datatypes = NULL,
  cache = TRUE,
  refresh = FALSE,
  element = NULL
)
```

## Source

NOAA National Centers for Environmental Information,
[inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).

## Arguments

- station:

  One or more station IDs, such as `"USW00094728"`. Only the IDs of
  daily data are in the inventory.

- datatypes:

  Codes such as `"TMAX"`, to see only those.

- cache:

  If `TRUE` (the default), use the saved list if there is one. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

- refresh:

  If `TRUE`, download the list again.

- element:

  An old name for `datatypes`, which still works, with a warning.

## Value

A data frame with one row for each station and variable:

- station:

  Station ID.

- element:

  Code of the variable, such as `"TMAX"`.

- first_year, last_year:

  First and last year with data that passed the checks.

- years:

  Number of years from the first to the last.

## Details

The years come from NOAA's inventory, a file of 36 MB that is downloaded
once and saved. They are the first and last with a value that passed
NOAA's checks, so there can be gaps between them.

## See also

Other weather stations:
[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md),
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_coverage("USW00094728", c("TMAX", "PRCP")))
#> Downloading the inventory of weather stations (36 MB, the first time only) from
#> NOAA.
#>       station element first_year last_year years
#> 1 USW00094728    PRCP       1869      2026   158
#> 2 USW00094728    TMAX       1869      2026   158
options(op)
# }
```
