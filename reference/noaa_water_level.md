# Measured water levels

The height of the water at a tide gauge, including storm surges and
everything else that the tide table does not know about.

## Usage

``` r
noaa_water_level(
  station,
  start_date,
  end_date,
  interval = "h",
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

  `"h"` for every hour, `"6"` for every six minutes, or `"monthly"` for
  the average and extreme levels of each month.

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

A data frame with one row for each measurement. The attributes `datum`
and `units` say what the heights are.

- station:

  Station ID.

- datetime:

  Time, a `POSIXct`.

- water_level:

  Height.

- sigma:

  Standard deviation of the one-second readings behind the value.

- o_or_i:

  For six-minute data, how many of those readings were more than three
  `sigma` from the average. For verified data, 1 if NOAA inferred the
  value.

- f, r, l:

  1 if the water did not move at all for too long, changed too fast, or
  went beyond the expected highest or lowest level.

- quality:

  `"p"` or `"v"`, for six-minute data.

With `interval = "monthly"` there is one row for each month that NOAA
has, with `date` (its first day), the highest and lowest level, and
averages such as `msl` (mean sea level), `mhhw` and `mllw` (mean higher
high and lower low water). `inferred` is `TRUE` if NOAA inferred the
values.

## Details

A long period is split into several requests, about one every two
seconds: one for each year of hourly data, and one for each month of
six-minute data.

## Which values to trust

NOAA checks its measurements each month. The hourly and monthly levels
have been checked. Recent six-minute levels have not, and may change:
they have `"p"` (preliminary) in the column `quality` until NOAA has
verified them (`"v"`). Values that raised a flag are returned like the
others. A missing reading is `NA`, or has no row. If NOAA has nothing
for a whole part of the period, a warning says which.

## See also

Other tides:
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md),
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_water_level("9414290", "2025-01-01", "2025-01-02"))
#> Downloading water levels from NOAA.
#>    station            datetime water_level sigma o_or_i l
#> 1  9414290 2025-01-01 00:00:00       0.035 0.052      0 0
#> 2  9414290 2025-01-01 01:00:00      -0.269 0.046      0 0
#> 3  9414290 2025-01-01 02:00:00      -0.343 0.042      0 0
#> 4  9414290 2025-01-01 03:00:00      -0.295 0.042      0 0
#> 5  9414290 2025-01-01 04:00:00      -0.015 0.046      0 0
#> 6  9414290 2025-01-01 05:00:00       0.323 0.051      0 0
#> 7  9414290 2025-01-01 06:00:00       0.664 0.051      0 0
#> 8  9414290 2025-01-01 07:00:00       1.039 0.042      0 0
#> 9  9414290 2025-01-01 08:00:00       1.262 0.037      0 0
#> 10 9414290 2025-01-01 09:00:00       1.389 0.033      0 0
#> 11 9414290 2025-01-01 10:00:00       1.405 0.041      0 0
#> 12 9414290 2025-01-01 11:00:00       1.299 0.038      0 0
#> 13 9414290 2025-01-01 12:00:00       1.135 0.041      0 0
#> 14 9414290 2025-01-01 13:00:00       1.042 0.063      0 0
#> 15 9414290 2025-01-01 14:00:00       0.999 0.064      0 0
#> 16 9414290 2025-01-01 15:00:00       1.107 0.051      0 0
#> 17 9414290 2025-01-01 16:00:00       1.316 0.053      0 0
#> 18 9414290 2025-01-01 17:00:00       1.535 0.045      0 0
#> 19 9414290 2025-01-01 18:00:00       1.773 0.040      0 0
#> 20 9414290 2025-01-01 19:00:00       1.933 0.039      0 0
#> 21 9414290 2025-01-01 20:00:00       1.957 0.042      0 0
#> 22 9414290 2025-01-01 21:00:00       1.753 0.043      0 0
#> 23 9414290 2025-01-01 22:00:00       1.347 0.041      0 0
#> 24 9414290 2025-01-01 23:00:00       0.780 0.037      0 0
#> 25 9414290 2025-01-02 00:00:00       0.315 0.037      0 0
#> 26 9414290 2025-01-02 01:00:00      -0.060 0.035      0 0
#> 27 9414290 2025-01-02 02:00:00      -0.309 0.037      0 0
#> 28 9414290 2025-01-02 03:00:00      -0.294 0.037      0 0
#> 29 9414290 2025-01-02 04:00:00      -0.171 0.041      0 0
#> 30 9414290 2025-01-02 05:00:00       0.111 0.043      0 0
#> 31 9414290 2025-01-02 06:00:00       0.486 0.041      0 0
#> 32 9414290 2025-01-02 07:00:00       0.826 0.045      0 0
#> 33 9414290 2025-01-02 08:00:00       1.147 0.039      0 0
#> 34 9414290 2025-01-02 09:00:00       1.356 0.046      0 0
#> 35 9414290 2025-01-02 10:00:00       1.464 0.054      0 0
#> 36 9414290 2025-01-02 11:00:00       1.409 0.073      0 0
#> 37 9414290 2025-01-02 12:00:00       1.260 0.082      0 0
#> 38 9414290 2025-01-02 13:00:00       1.077 0.076      0 0
#> 39 9414290 2025-01-02 14:00:00       0.947 0.076      0 0
#> 40 9414290 2025-01-02 15:00:00       0.955 0.092      0 0
#> 41 9414290 2025-01-02 16:00:00       1.112 0.075      0 0
#> 42 9414290 2025-01-02 17:00:00       1.327 0.071      0 0
#> 43 9414290 2025-01-02 18:00:00       1.543 0.068      0 0
#> 44 9414290 2025-01-02 19:00:00       1.770 0.073      0 0
#> 45 9414290 2025-01-02 20:00:00       1.902 0.067      0 0
#> 46 9414290 2025-01-02 21:00:00       1.870 0.055      0 0
#> 47 9414290 2025-01-02 22:00:00       1.639 0.066      0 0
#> 48 9414290 2025-01-02 23:00:00       1.216 0.064      0 0
try(
  noaa_water_level("9414290", "2025-01", "2025-12", interval = "monthly", datum = "MSL")
)
#> Downloading water levels from NOAA.
#>    station       date highest  mhhw   mhw   msl   mtl    mlw   mllw    dtl
#> 1  9414290 2025-01-01   1.146 0.896 0.654 0.018 0.047 -0.561 -1.007 -0.055
#> 2  9414290 2025-02-01   1.141 0.861 0.656 0.061 0.088 -0.481 -0.829  0.016
#> 3  9414290 2025-03-01   1.198 0.821 0.670 0.026 0.046 -0.579 -0.858 -0.018
#> 4  9414290 2025-04-01   1.178 0.806 0.643 0.005 0.035 -0.573 -0.948 -0.071
#> 5  9414290 2025-05-01   1.229 0.857 0.661 0.011 0.049 -0.563 -1.009 -0.076
#> 6  9414290 2025-06-01   1.260 0.914 0.688 0.047 0.079 -0.530 -0.984 -0.035
#> 7  9414290 2025-07-01   1.227 0.942 0.706 0.078 0.104 -0.498 -0.893  0.025
#> 8  9414290 2025-08-01   1.075 0.895 0.677 0.068 0.091 -0.496 -0.845  0.025
#> 9  9414290 2025-09-01   1.066 0.900 0.739 0.119 0.144 -0.450 -0.779  0.060
#> 10 9414290 2025-10-01   1.256 0.863 0.730 0.100 0.129 -0.473 -0.831  0.016
#> 11 9414290 2025-11-01   1.364 0.944 0.749 0.100 0.130 -0.489 -0.885  0.030
#> 12 9414290 2025-12-01   1.355 1.001 0.758 0.101 0.129 -0.500 -0.950  0.025
#>       gt    mn   dhq   dlq  hwi  lwi lowest inferred
#> 1  1.903 1.215 0.242 0.446 7.51 0.68 -1.368    FALSE
#> 2  1.690 1.137 0.205 0.348 7.56 0.74 -1.244    FALSE
#> 3  1.679 1.249 0.151 0.279   NA   NA -1.114    FALSE
#> 4  1.754 1.216 0.163 0.375 7.47 0.66 -1.367    FALSE
#> 5  1.866 1.224 0.196 0.446 7.43 0.73 -1.451    FALSE
#> 6  1.898 1.218 0.226 0.454 7.48 0.85 -1.389    FALSE
#> 7  1.835 1.204 0.236 0.395 7.51 0.86 -1.303    FALSE
#> 8  1.740 1.173 0.218 0.349 7.56 0.84 -1.174    FALSE
#> 9  1.679 1.189 0.161 0.329 7.52 0.81 -1.012    FALSE
#> 10 1.694 1.203 0.133 0.358 7.48 0.85 -1.066    FALSE
#> 11 1.829 1.238 0.195 0.396 7.46 0.83 -1.390    FALSE
#> 12 1.951 1.258 0.243 0.450 7.49 0.85 -1.461    FALSE
options(op)
# }
```
