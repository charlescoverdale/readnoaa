# Water temperature

The temperature of the water at a NOAA station, most often at a pier or
in a harbour, so it may differ from the open sea.

## Usage

``` r
noaa_water_temperature(
  station,
  start_date,
  end_date,
  interval = "h",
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

  `"h"` for the reading on each hour, or `"6"` for every six minutes.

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

A data frame with one row for each reading. The attribute `units` says
what the temperatures are.

- station:

  Station ID.

- datetime:

  Time, a `POSIXct`.

- water_temperature:

  Temperature.

- x, n, r:

  1 if the value was above the highest or below the lowest that NOAA
  expects, or changed too fast. Such values are returned like the
  others.

## Details

A long period is split into several requests, about one every two
seconds: one for each year of hourly data, and one for each month of
six-minute data. A missing reading is `NA`, or has no row. If NOAA has
nothing for a whole part of the period, a warning says which.

## See also

Other tides:
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md),
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_water_temperature("9454240", "2025-01-01", "2025-01-02"))
#> Downloading water temperatures from NOAA.
#>    station            datetime water_temperature x n r
#> 1  9454240 2025-01-01 00:00:00               5.4 0 0 0
#> 2  9454240 2025-01-01 01:00:00               5.6 0 0 0
#> 3  9454240 2025-01-01 02:00:00               5.5 0 0 0
#> 4  9454240 2025-01-01 03:00:00               5.3 0 0 0
#> 5  9454240 2025-01-01 04:00:00               5.0 0 0 0
#> 6  9454240 2025-01-01 05:00:00               5.1 0 0 0
#> 7  9454240 2025-01-01 06:00:00               5.3 0 0 0
#> 8  9454240 2025-01-01 07:00:00               5.2 0 0 0
#> 9  9454240 2025-01-01 08:00:00               5.2 0 0 0
#> 10 9454240 2025-01-01 09:00:00               5.2 0 0 0
#> 11 9454240 2025-01-01 10:00:00               4.9 0 0 0
#> 12 9454240 2025-01-01 11:00:00               4.7 0 0 0
#> 13 9454240 2025-01-01 12:00:00               4.9 0 0 0
#> 14 9454240 2025-01-01 13:00:00               5.0 0 0 0
#> 15 9454240 2025-01-01 14:00:00               4.9 0 0 0
#> 16 9454240 2025-01-01 15:00:00               5.0 0 0 0
#> 17 9454240 2025-01-01 16:00:00               5.1 0 0 0
#> 18 9454240 2025-01-01 17:00:00               5.4 0 0 0
#> 19 9454240 2025-01-01 18:00:00               5.4 0 0 0
#> 20 9454240 2025-01-01 19:00:00               4.7 0 0 0
#> 21 9454240 2025-01-01 20:00:00               5.3 0 0 0
#> 22 9454240 2025-01-01 21:00:00               5.5 0 0 0
#> 23 9454240 2025-01-01 22:00:00               6.1 0 0 0
#> 24 9454240 2025-01-01 23:00:00               5.1 0 0 0
#> 25 9454240 2025-01-02 00:00:00               4.8 0 0 0
#> 26 9454240 2025-01-02 01:00:00               5.7 0 0 0
#> 27 9454240 2025-01-02 02:00:00               5.8 0 0 0
#> 28 9454240 2025-01-02 03:00:00               5.6 0 0 0
#> 29 9454240 2025-01-02 04:00:00               5.2 0 0 0
#> 30 9454240 2025-01-02 05:00:00               5.2 0 0 0
#> 31 9454240 2025-01-02 06:00:00               5.4 0 0 0
#> 32 9454240 2025-01-02 07:00:00               5.2 0 0 0
#> 33 9454240 2025-01-02 08:00:00               4.8 0 0 0
#> 34 9454240 2025-01-02 09:00:00               4.9 0 0 0
#> 35 9454240 2025-01-02 10:00:00               4.3 0 0 0
#> 36 9454240 2025-01-02 11:00:00               4.5 0 0 0
#> 37 9454240 2025-01-02 12:00:00               4.8 0 0 0
#> 38 9454240 2025-01-02 13:00:00               5.5 0 0 0
#> 39 9454240 2025-01-02 14:00:00               5.6 0 0 0
#> 40 9454240 2025-01-02 15:00:00               4.4 0 0 0
#> 41 9454240 2025-01-02 16:00:00               5.5 0 0 0
#> 42 9454240 2025-01-02 17:00:00               4.7 0 0 0
#> 43 9454240 2025-01-02 18:00:00               4.7 0 0 0
#> 44 9454240 2025-01-02 19:00:00               5.3 0 0 0
#> 45 9454240 2025-01-02 20:00:00               5.7 0 0 0
#> 46 9454240 2025-01-02 21:00:00               5.0 0 0 0
#> 47 9454240 2025-01-02 22:00:00               5.2 0 0 0
#> 48 9454240 2025-01-02 23:00:00               4.8 0 0 0
options(op)
# }
```
