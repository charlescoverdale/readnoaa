# Tide and water-level stations

Lists NOAA CO-OPS stations, which are separate from the GHCN-Daily
weather stations returned by
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
and use seven-digit IDs such as `"9414290"` (San Francisco). There are
three lists:

## Usage

``` r
noaa_tide_stations(
  type = c("waterlevels", "tidepredictions", "watertemp"),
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

  Character. `"waterlevels"` (default), `"tidepredictions"` or
  `"watertemp"`.

- text:

  Optional character string to search station names (case-insensitive,
  matched literally).

- state:

  Optional character vector of two-letter state or territory codes, e.g.
  `c("CA", "OR")`.

- bbox:

  Optional numeric vector of length 4 defining a bounding box:
  `c(south_lat, west_lon, north_lat, east_lon)`. For a box across the
  180 degree line, give a western longitude greater than the eastern
  one, as in `c(-20, 177, -15, -178)`, or count up to 360.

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

  Logical. (`"waterlevels"` and `"watertemp"` only.) `FALSE` for Great
  Lakes gauges, which have no astronomical tide.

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

- `"watertemp"`: around 240 stations with a water temperature sensor,
  for
  [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md).
  Most are also tide gauges.

The station list is downloaded once and cached for 30 days.

## See also

Other tides:
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md),
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try({
  # Tide gauges in California
  noaa_tide_stations(state = "CA")

  # Prediction stations within 20 km of Sapelo Island, Georgia
  noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29,
                     radius_km = 20)

  # Water temperature sensors in Alaska
  noaa_tide_stations("watertemp", state = "AK")
})
#> ℹ Fetching CO-OPS station list
#> ✔ Fetching CO-OPS station list [257ms]
#> 
#> ℹ Fetching CO-OPS station list
#> ✔ Fetching CO-OPS station list [226ms]
#> 
#> ℹ Fetching CO-OPS station list
#> ✔ Fetching CO-OPS station list [59ms]
#> 
#>    station                         name state latitude longitude utc_offset
#> 1  9450460                    Ketchikan    AK 55.33194 -131.6261         -9
#> 2  9451054               Port Alexander    AK 56.24670 -134.6470         -9
#> 3  9451600                        Sitka    AK 57.05106 -135.3441         -9
#> 4  9452210                       Juneau    AK 58.29880 -134.4106         -9
#> 5  9452400         Skagway, Taiya Inlet    AK 59.45080 -135.3280         -9
#> 6  9452534   BARTLETT COVE, GLACIER BAY    AK 58.45670 -135.8830         -9
#> 7  9452634                   Elfin Cove    AK 58.19472 -136.3469         -9
#> 8  9453220         Yakutat, Yakutat Bay    AK 59.54850 -139.7334         -9
#> 9  9454050                      Cordova    AK 60.55830 -145.7530         -9
#> 10 9454240                       Valdez    AK 61.12500 -146.3620         -9
#> 11 9455500                     Seldovia    AK 59.44050 -151.7199         -9
#> 12 9455760                      Nikiski    AK 60.68330 -151.3980         -9
#> 13 9455920                    Anchorage    AK 61.23750 -149.8904         -9
#> 14 9457292                Kodiak Island    AK 57.73170 -152.5120         -9
#> 15 9457804                       Alitak    AK 56.89739 -154.2480         -9
#> 16 9459450                   Sand Point    AK 55.33172 -160.5043         -9
#> 17 9459881                    King Cove    AK 55.05989 -162.3261         -9
#> 18 9461380                  Adak Island    AK 51.86064 -176.6376        -10
#> 19 9461710                         Atka    AK 52.23195 -174.1725        -10
#> 20 9462620                     Unalaska    AK 53.87920 -166.5403         -9
#> 21 9463502                  Port Moller    AK 55.98583 -160.5736         -9
#> 22 9464212 Village Cove, St Paul Island    AK 57.12530 -170.2852         -9
#> 23 9468333                   Unalakleet    AK 63.87500 -160.7880         -9
#> 24 9468756           Nome, Norton Sound    AK 64.49461 -165.4396         -9
#> 25 9491094                 Red Dog Dock    AK 67.57581 -164.0644         -9
#> 26 9497645                  Prudhoe Bay    AK 70.41139 -148.5317         -9
#>    tidal
#> 1   TRUE
#> 2   TRUE
#> 3   TRUE
#> 4   TRUE
#> 5   TRUE
#> 6   TRUE
#> 7   TRUE
#> 8   TRUE
#> 9   TRUE
#> 10  TRUE
#> 11  TRUE
#> 12  TRUE
#> 13  TRUE
#> 14  TRUE
#> 15  TRUE
#> 16  TRUE
#> 17  TRUE
#> 18  TRUE
#> 19  TRUE
#> 20  TRUE
#> 21  TRUE
#> 22  TRUE
#> 23  TRUE
#> 24  TRUE
#> 25  TRUE
#> 26  TRUE
options(op)
# }
```
