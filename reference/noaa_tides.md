# Tide predictions

The height of the tide that the sun and the moon should cause, for any
date, past or future. This is what a tide table shows. Wind and air
pressure also move the water:
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
gives the level that was measured.

## Usage

``` r
noaa_tides(
  station,
  start_date,
  end_date,
  interval = "hilo",
  datum = "MLLW",
  units = "metric",
  tz = "UTC",
  cache = TRUE,
  refresh = FALSE
)
```

## Source

NOAA CO-OPS, [Data
API](https://api.tidesandcurrents.noaa.gov/api/prod/).

## Arguments

- station:

  One station ID, such as `"9414290"` for San Francisco. Find it with
  [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md).

- start_date, end_date:

  First and last day **in UTC**, as `"2024-01-31"` or a `Date`. A month,
  such as `"2024-01"`, means its first day in `start_date` and its last
  in `end_date`.

- interval:

  `"hilo"` for the time and height of each high and low tide, `"h"` for
  every hour, or `"6"` for every six minutes.

- datum:

  The level that heights are measured from. The default is `"MLLW"`,
  mean lower low water, which NOAA's tide tables use. Others are `"MSL"`
  (mean sea level), `"MHHW"`, `"MHW"`, `"MLW"`, `"STND"` and `"NAVD"`.
  The Great Lakes use `"IGLD"` or `"LWD"`. Not every station has every
  one, and [NOAA explains
  them](https://tidesandcurrents.noaa.gov/datum_options.html).

- units:

  `"metric"` (metres, or degrees Celsius) or `"standard"` (feet, or
  degrees Fahrenheit).

- tz:

  Time zone in which to show the times, such as `"America/New_York"`.
  The default is UTC. It does not change which days are fetched. See
  [`OlsonNames()`](https://rdrr.io/r/base/timezones.html).

- cache:

  If `TRUE` (the default), save each download and use it again. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

- refresh:

  If `TRUE`, download again even if there is a saved copy.

## Value

A data frame with one row for each prediction. The attributes `datum`
and `units` say what the heights are.

- station:

  Station ID.

- datetime:

  Time, a `POSIXct`.

- prediction:

  Height.

- type:

  `"H"` for a high tide or `"L"` for a low one, with
  `interval = "hilo"`.

## Details

A long period is split into several requests, about one every two
seconds: one for each two years of high and low tides, and one for each
year of the rest.

## See also

Other tides:
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md),
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(
  noaa_tides("9414290", "2026-01-01", "2026-01-03", tz = "America/Los_Angeles")
)
#> Downloading tide predictions from NOAA.
#>    station            datetime prediction type
#> 1  9414290 2025-12-31 22:26:00      1.401    H
#> 2  9414290 2026-01-01 02:25:00      0.960    L
#> 3  9414290 2026-01-01 08:41:00      2.148    H
#> 4  9414290 2026-01-01 15:54:00     -0.437    L
#> 5  9414290 2026-01-01 23:18:00      1.484    H
#> 6  9414290 2026-01-02 03:23:00      0.964    L
#> 7  9414290 2026-01-02 09:34:00      2.183    H
#> 8  9414290 2026-01-02 16:42:00     -0.506    L
#> 9  9414290 2026-01-03 00:04:00      1.540    H
#> 10 9414290 2026-01-03 04:19:00      0.932    L
#> 11 9414290 2026-01-03 10:26:00      2.172    H
options(op)
# }
```
