# Tide and water-level stations

Lists NOAA CO-OPS stations, which are separate from the GHCN-Daily
weather stations returned by
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
and use seven-digit IDs such as `"9414290"` (San Francisco). There are
two kinds:

## Usage

``` r
noaa_tide_stations(
  type = c("waterlevels", "tidepredictions"),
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

## Arguments

- type:

  Character. `"waterlevels"` (default) or `"tidepredictions"`.

- text:

  Optional character string to search station names (case-insensitive,
  matched literally).

- state:

  Optional character vector of two-letter state or territory codes, e.g.
  `c("CA", "OR")`.

- bbox:

  Optional numeric vector of length 4 defining a bounding box:
  `c(south_lat, west_lon, north_lat, east_lon)`.

- lat, lon:

  Optional numeric. A point to search around. When given, only stations
  within `radius_km` are returned, nearest first, with a `distance_km`
  column.

- radius_km:

  Numeric. Search radius around `lat`/`lon` in kilometres (default 50).

- limit:

  Integer. Maximum number of results (default `Inf`).

- cache:

  Logical. Use cached station list if available (default `TRUE`).

- refresh:

  Logical. Ignore any cached copy and refetch (default `FALSE`).

## Value

A data frame with columns:

- station:

  Character. Seven-digit CO-OPS station identifier.

- name:

  Character. Station name.

- state:

  Character. State or territory code, where given.

- latitude, longitude:

  Numeric. Decimal degrees.

- utc_offset:

  Numeric. Offset of local standard time from UTC, in hours.

- tidal:

  Logical. (`"waterlevels"` only.) `FALSE` for Great Lakes gauges, which
  have no astronomical tide.

- prediction_type:

  Character. (`"tidepredictions"` only.) `"harmonic"` or
  `"subordinate"`.

- reference_station:

  Character. (`"tidepredictions"` only.) The harmonic station a
  subordinate station is derived from.

- distance_km:

  Numeric. Only when `lat` and `lon` are given.

## Details

- `"waterlevels"`: around 300 stations with a tide gauge, for observed
  water levels from
  [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md).

- `"tidepredictions"`: around 3,500 locations with published tide
  predictions from
  [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md).
  Harmonic (reference) stations have their own predictions; subordinate
  stations derive theirs from a reference station by time and height
  offsets.

The station list is downloaded once and cached for 30 days.

## See also

Other tides:
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = tempdir())
try({
  # Tide gauges in California
  noaa_tide_stations(state = "CA")

  # Prediction stations within 20 km of Sapelo Island, Georgia
  noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29,
                     radius_km = 20)
})
#> ℹ Fetching CO-OPS station list
#> ✔ Fetching CO-OPS station list [340ms]
#> 
#> ℹ Fetching CO-OPS station list
#> ✔ Fetching CO-OPS station list [206ms]
#> 
#>    station                                       name state latitude longitude
#> 1  8675365         Old Tea Kettle Creek (Daymark 173)    GA 31.43170 -81.30670
#> 2  8675622                   Old Tower, Sapelo Island    GA 31.39000 -81.28830
#> 3  8675245                      Hudson Creek entrance    GA 31.44670 -81.34330
#> 4  8675761            Rockdedundy River (Daymark 185)    GA 31.37386 -81.33394
#> 5  8674975            Daymark #156, Head of Mud River    GA 31.48670 -81.32000
#> 6  8674875 Creighton Narrows Entrance, Crescent River    GA 31.49830 -81.32500
#> 7  TEC3491                     Wolf Island, south end  <NA> 31.33333 -81.31667
#> 8  8674801                     Eagle Creek, Mud River    GA 31.51000 -81.27830
#> 9  8674962        Blackbeard Creek, Blackbeard Island    GA 31.48830 -81.21000
#> 10 8675843       Threemile Cut entrance, Darien River    GA 31.35670 -81.37670
#> 11 8674623                  Dog Hammock, Sapelo River    GA 31.53170 -81.27000
#> 12 TEC3497        Jones Creek entrance, Hampton River  <NA> 31.30000 -81.33333
#> 13 8674638              Bellville Point, Sapelo River    GA 31.53170 -81.36000
#> 14 8675779                       Darien, Darien River    GA 31.36830 -81.43500
#> 15 TEC3463                          Blackbeard Island  <NA> 31.53333 -81.20000
#> 16 8674512                  Pine Harbor, Sapelo River    GA 31.54830 -81.37170
#> 17 8676329      Mackay River (ICWW), Buttermilk Sound    GA 31.28500 -81.38500
#> 18 8674251       Barbour Island, Barbour Island River    GA 31.57830 -81.24000
#> 19 TEC3457              Dallas Bluff, Julienton River  <NA> 31.58333 -81.31667
#> 20 8676012      Champney Island, South Altamaha River    GA 31.33170 -81.46000
#> 21 8674301          South Newport River (Daymark 135)    GA 31.57500 -81.19000
#>    utc_offset prediction_type reference_station distance_km
#> 1          -5     subordinate           8670870        2.05
#> 2          -5     subordinate           8670870        3.34
#> 3          -5     subordinate           8670870        5.86
#> 4          -5        harmonic              <NA>        6.61
#> 5          -5        harmonic              <NA>        7.94
#> 6          -5     subordinate           8670870        9.32
#> 7          -5     subordinate           8670870        9.96
#> 8          -5     subordinate           8670870       10.07
#> 9          -5     subordinate           8670870       10.74
#> 10         -5     subordinate           8670870       10.83
#> 11         -5     subordinate           8670870       12.56
#> 12         -5     subordinate           8670870       13.96
#> 13         -5     subordinate           8670870       14.08
#> 14         -5     subordinate           8670870       14.92
#> 15         -5     subordinate           8670870       15.22
#> 16         -5     subordinate           8670870       16.23
#> 17         -5     subordinate           8670870       17.51
#> 18         -5     subordinate           8670870       18.23
#> 19         -5     subordinate           8670870       18.34
#> 20         -5     subordinate           8670870       18.89
#> 21         -5        harmonic              <NA>       19.67
options(op)
# }
```
