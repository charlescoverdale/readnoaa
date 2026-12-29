# Find weather stations near a place

The stations in GHCN-Daily within some distance of a point, nearest
first.

## Usage

``` r
noaa_nearby(
  lat,
  lon,
  radius_km = 50,
  datatypes = NULL,
  active_since = NULL,
  limit = 25,
  cache = TRUE,
  refresh = FALSE,
  element = NULL
)
```

## Source

NOAA National Centers for Environmental Information, [station
list](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-stations.txt)
and
[inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).

## Arguments

- lat, lon:

  The point, in degrees. South and west are negative.

- radius_km:

  How far to look, in kilometres.

- datatypes:

  Codes such as `"TMAX"`. Only stations that measure all of them are
  returned.

- active_since:

  A year such as `2024`, or a date. Only stations with data in that year
  or later are returned. NOAA's inventory has years only, so the rest of
  a date is ignored. With `datatypes`, this applies to those variables.

- limit:

  The most stations to return. A message says if there were more. Use
  `Inf` for all.

- cache:

  If `TRUE` (the default), use the saved list if there is one. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

- refresh:

  If `TRUE`, download the list again.

- element:

  An old name for `datatypes`, which still works, with a warning.

## Value

A data frame like that of
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md),
with one more column, `distance_km`.

## See also

Other weather stations:
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md),
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_nearby(51.5, -0.1, radius_km = 25))
#> Downloading the list of weather stations from NOAA.
#>       station latitude longitude elevation state      name gsn_flag
#> 1 UKE00105915  51.5608    0.1789       137  <NA> HAMPSTEAD     <NA>
#>   hcn_crn_flag wmo_id distance_km
#> 1         <NA>   <NA>    20.44295
options(op)
# }
```
