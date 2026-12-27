# Tide predictions

Returns NOAA's astronomical tide predictions for a CO-OPS station: the
height of the tide from the harmonic constituents, with no weather
effects. Predictions are available for past and future dates, so this is
the function for tide tables and for flagging spring tides ahead of
time. For what the water actually did, use
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md).

## Usage

``` r
noaa_tides(
  station,
  start_date,
  end_date,
  interval = c("hilo", "h", "6"),
  datum = "MLLW",
  units = "metric",
  tz = "UTC",
  cache = TRUE,
  refresh = FALSE
)
```

## Arguments

- station:

  Character. A seven-digit CO-OPS station ID (see
  [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  with `type = "tidepredictions"`).

- start_date, end_date:

  Character. Start and end dates in `"YYYY-MM-DD"` or `"YYYY-MM"`
  format, inclusive. A month means its first day as a start and its last
  day as an end.

- interval:

  Character. `"hilo"` (default) for the times and heights of each high
  and low tide, `"h"` for hourly, or `"6"` for every six minutes.

- datum:

  Character. Vertical datum the heights are measured from. Default
  `"MLLW"` (mean lower low water, the chart datum in the United States).
  Others include `"MSL"`, `"MHHW"`, `"MLW"`, `"MHW"`, `"STND"` and
  `"NAVD"`; not every station supports every datum.

- units:

  Character. `"metric"` (default, metres) or `"standard"` (feet).

- tz:

  Character. Time zone for the `datetime` column, as an Olson name such
  as `"America/New_York"`. Default `"UTC"`.

- cache:

  Logical. Cache results locally (default `TRUE`). Predictions never
  change, so cached copies do not expire.

- refresh:

  Logical. Ignore any cached copy and refetch (default `FALSE`).

## Value

A data frame with columns:

- station:

  Character. Station identifier.

- datetime:

  POSIXct. Time of the prediction.

- prediction:

  Numeric. Predicted height above `datum`.

- type:

  Character. `"H"` or `"L"`, for high or low tide (`interval = "hilo"`
  only).

The `datum` and `units` are stored as attributes.

## Details

Requests longer than NOAA's per-request limit (one year for 6-minute and
hourly predictions, ten years for high/low) are split automatically.

Subordinate stations (see `prediction_type` in
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md))
have high/low predictions only; ask for `"h"` or `"6"` at one of their
`reference_station`s instead.

Dates are interpreted, and times returned, in UTC. Set `tz` to show the
times in local clock time instead: the instants are unchanged, so this
is safe across daylight saving changes.

## See also

Other tides:
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md),
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try({
  # High and low tides at San Francisco for a week
  noaa_tides("9414290", "2026-01-01", "2026-01-07")

  # Hourly predictions shown in local time
  noaa_tides("9414290", "2026-01-01", "2026-01-02", interval = "h",
             tz = "America/Los_Angeles")
})
#> ℹ Fetching tide predictions for station 9414290
#> ✔ Fetching tide predictions for station 9414290 [111ms]
#> 
#> ℹ Fetching tide predictions for station 9414290
#> ✔ Fetching tide predictions for station 9414290 [97ms]
#> 
#>    station            datetime prediction
#> 1  9414290 2025-12-31 16:00:00     -0.227
#> 2  9414290 2025-12-31 17:00:00     -0.007
#> 3  9414290 2025-12-31 18:00:00      0.298
#> 4  9414290 2025-12-31 19:00:00      0.637
#> 5  9414290 2025-12-31 20:00:00      0.972
#> 6  9414290 2025-12-31 21:00:00      1.243
#> 7  9414290 2025-12-31 22:00:00      1.387
#> 8  9414290 2025-12-31 23:00:00      1.378
#> 9  9414290 2026-01-01 00:00:00      1.249
#> 10 9414290 2026-01-01 01:00:00      1.081
#> 11 9414290 2026-01-01 02:00:00      0.971
#> 12 9414290 2026-01-01 03:00:00      0.983
#> 13 9414290 2026-01-01 04:00:00      1.126
#> 14 9414290 2026-01-01 05:00:00      1.372
#> 15 9414290 2026-01-01 06:00:00      1.663
#> 16 9414290 2026-01-01 07:00:00      1.928
#> 17 9414290 2026-01-01 08:00:00      2.106
#> 18 9414290 2026-01-01 09:00:00      2.138
#> 19 9414290 2026-01-01 10:00:00      1.968
#> 20 9414290 2026-01-01 11:00:00      1.580
#> 21 9414290 2026-01-01 12:00:00      1.034
#> 22 9414290 2026-01-01 13:00:00      0.446
#> 23 9414290 2026-01-01 14:00:00     -0.049
#> 24 9414290 2026-01-01 15:00:00     -0.352
#> 25 9414290 2026-01-01 16:00:00     -0.436
#> 26 9414290 2026-01-01 17:00:00     -0.322
#> 27 9414290 2026-01-01 18:00:00     -0.061
#> 28 9414290 2026-01-01 19:00:00      0.287
#> 29 9414290 2026-01-01 20:00:00      0.671
#> 30 9414290 2026-01-01 21:00:00      1.045
#> 31 9414290 2026-01-01 22:00:00      1.337
#> 32 9414290 2026-01-01 23:00:00      1.477
#> 33 9414290 2026-01-02 00:00:00      1.444
#> 34 9414290 2026-01-02 01:00:00      1.283
#> 35 9414290 2026-01-02 02:00:00      1.092
#> 36 9414290 2026-01-02 03:00:00      0.975
#> 37 9414290 2026-01-02 04:00:00      0.992
#> 38 9414290 2026-01-02 05:00:00      1.147
#> 39 9414290 2026-01-02 06:00:00      1.408
#> 40 9414290 2026-01-02 07:00:00      1.710
#> 41 9414290 2026-01-02 08:00:00      1.979
#> 42 9414290 2026-01-02 09:00:00      2.152
#> 43 9414290 2026-01-02 10:00:00      2.163
#> 44 9414290 2026-01-02 11:00:00      1.951
#> 45 9414290 2026-01-02 12:00:00      1.513
#> 46 9414290 2026-01-02 13:00:00      0.923
#> 47 9414290 2026-01-02 14:00:00      0.313
#> 48 9414290 2026-01-02 15:00:00     -0.176
options(op)
# }
```
