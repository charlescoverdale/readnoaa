# Find tide stations

Search the stations of NOAA's Center for Operational Oceanographic
Products and Services (CO-OPS). They are not the weather stations of
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md),
and have IDs of seven digits, such as `"9414290"` for San Francisco.

## Usage

``` r
noaa_tide_stations(
  type = "waterlevels",
  text = NULL,
  state = NULL,
  bbox = NULL,
  lat = NULL,
  lon = NULL,
  radius_km = 50,
  limit = Inf,
  cache = TRUE,
  refresh = FALSE
)
```

## Source

NOAA CO-OPS, [Metadata
API](https://api.tidesandcurrents.noaa.gov/mdapi/prod/).

## Arguments

- type:

  `"waterlevels"`, `"tidepredictions"` or `"watertemp"`.

- text:

  Part of a station's name, in upper or lower case.

- state:

  One or more codes of a state or territory, such as `c("CA", "OR")`.
  The list has no code for some, such as the gauge on Guam: find those
  by name or place.

- bbox:

  An area, as `c(south, west, north, east)` in degrees. For an area
  across the 180 degree line, west is greater than east, as in
  `c(-20, 177, -15, -178)`.

- lat, lon:

  A point, in degrees, to find the stations within `radius_km` of it,
  nearest first.

- radius_km:

  How far to look, in kilometres.

- limit:

  The most stations to return.

- cache:

  If `TRUE` (the default), use the saved list if there is one. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

- refresh:

  If `TRUE`, download the list again.

## Value

A data frame with one row for each station:

- station:

  Station ID.

- name, state:

  Name, and code of the state or territory.

- latitude, longitude:

  Position in degrees.

- utc_offset:

  Hours between local standard time and UTC.

- tidal:

  For `"waterlevels"` and `"watertemp"`: `FALSE` where there is no tide,
  as on the Great Lakes.

- prediction_type, reference_station:

  For `"tidepredictions"`: see above.

- distance_km:

  If you gave a point.

If no station matches, it has no rows.

## Details

There are three lists:

- `"waterlevels"`: stations with a gauge, for
  [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md).

- `"tidepredictions"`: places with a tide table, for
  [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md).
  There are many more of these, some of them in the Caribbean, Mexico
  and the Pacific. A `"harmonic"` station has predictions of its own. A
  `"subordinate"` one has high and low tides only, worked out from those
  of its `reference_station`.

- `"watertemp"`: stations with a thermometer in the water, for
  [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md).

## See also

Other tides:
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md),
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_tide_stations(state = "CA"))
#> Downloading the list of tide stations from NOAA.
#>    station                                     name state latitude longitude
#> 1  9410170                                San Diego    CA 32.71556 -117.1767
#> 2  9410230                                 La Jolla    CA 32.86689 -117.2571
#> 3  9410660                              Los Angeles    CA 33.72000 -118.2720
#> 4  9410678                Long Beach Fire Boat Pier    CA 33.74780 -118.2158
#> 5  9410840                             Santa Monica    CA 34.00830 -118.5000
#> 6  9411340                            Santa Barbara    CA 34.40459 -119.6925
#> 7  9412110                            Port San Luis    CA 35.16889 -120.7542
#> 8  9413450                                 Monterey    CA 36.60889 -121.8914
#> 9  9414290                            San Francisco    CA 37.80631 -122.4659
#> 10 9414523                             Redwood City    CA 37.50681 -122.2119
#> 11 9414750                                  Alameda    CA 37.77195 -122.3003
#> 12 9414863                                 Richmond    CA 37.92830 -122.4000
#> 13 9415020                              Point Reyes    CA 37.99417 -122.9736
#> 14 9415102                     Martinez-Amorco Pier    CA 38.03460 -122.1252
#> 15 9415144                             Port Chicago    CA 38.05600 -122.0395
#> 16 9416131 Port of West Sacramento, Washington Lake    CA 38.56225 -121.5463
#> 17 9416841                               Arena Cove    CA 38.91456 -123.7111
#> 18 9418767                               North Spit    CA 40.76691 -124.2173
#> 19 9419750                            Crescent City    CA 41.74561 -124.1844
#>    utc_offset tidal
#> 1          -8  TRUE
#> 2          -8  TRUE
#> 3          -8  TRUE
#> 4          -8  TRUE
#> 5          -8  TRUE
#> 6          -8  TRUE
#> 7          -8  TRUE
#> 8          -8  TRUE
#> 9          -8  TRUE
#> 10         -8  TRUE
#> 11         -8  TRUE
#> 12         -8  TRUE
#> 13         -8  TRUE
#> 14         -8  TRUE
#> 15         -8  TRUE
#> 16         -8  TRUE
#> 17         -8  TRUE
#> 18         -8  TRUE
#> 19         -8  TRUE
options(op)
# }
```
