# Find weather stations

Search NOAA's list of the stations in GHCN-Daily, by name, area, what
they measure and how recent their record is.

## Usage

``` r
noaa_stations(
  bbox = NULL,
  text = NULL,
  datatypes = NULL,
  active_since = NULL,
  regex = FALSE,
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

- bbox:

  An area, as `c(south, west, north, east)` in degrees. For an area
  across the 180 degree line, west is greater than east, as in
  `c(-20, 177, -15, -178)`.

- text:

  Part of a station's name, in upper or lower case.

- datatypes:

  Codes such as `"TMAX"`. Only stations that measure all of them are
  returned.

- active_since:

  A year such as `2024`, or a date. Only stations with data in that year
  or later are returned. NOAA's inventory has years only, so the rest of
  a date is ignored. With `datatypes`, this applies to those variables.

- regex:

  If `TRUE`, `text` is a regular expression.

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

A data frame with one row for each station:

- station:

  Station ID, to use in
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
  and the others.

- latitude, longitude:

  Position in degrees.

- elevation:

  Height in metres. `NA` if NOAA has none.

- state:

  US state or territory, or Canadian province.

- name:

  Name.

- gsn_flag:

  `"GSN"` if it is in the GCOS Surface Network.

- hcn_crn_flag:

  `"HCN"` or `"CRN"` if it is in the U.S. Historical Climatology Network
  or the U.S. Climate Reference Network.

- wmo_id:

  World Meteorological Organization number, if it has one.

If no station matches, it has no rows.

## Details

The list is downloaded once and saved. `datatypes` and `active_since`
also need NOAA's inventory, a file of 36 MB.

## See also

Other weather stations:
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md),
[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_stations(text = "Heathrow"))
#>       station latitude longitude elevation state     name gsn_flag hcn_crn_flag
#> 1 UKE00107650  51.4789    0.4489      25.0  <NA> HEATHROW     <NA>         <NA>
#> 2 UKM00003772  51.4780   -0.4610      25.3  <NA> HEATHROW     <NA>         <NA>
#>   wmo_id
#> 1   <NA>
#> 2  03772
options(op)
# }
```
