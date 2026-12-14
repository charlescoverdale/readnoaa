# Tides and water levels

NOAA’s Center for Operational Oceanographic Products and Services
(CO-OPS) runs about 300 tide gauges and publishes tide predictions for
about 3,500 locations around the United States coast, the Great Lakes
and Pacific territories. Many of the gauges also carry a water
temperature sensor. readnoaa wraps the service with four functions:

- [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  finds stations.
- [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
  returns astronomical tide predictions, past or future.
- [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
  returns what the gauge actually measured.
- [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
  returns the water temperature at the gauge.

CO-OPS stations are separate from the weather stations used by
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
and friends, and have seven-digit IDs.

## Finding a station

Search by name, state, bounding box or distance from a point. There are
three lists: `"waterlevels"` for gauges with observations,
`"tidepredictions"` for every location with published predictions, and
`"watertemp"` for stations with a water temperature sensor.

``` r

library(readnoaa)

noaa_tide_stations("tidepredictions", lat = 31.42, lon = -81.29,
                   radius_km = 10)[, c("station", "name", "prediction_type",
                                       "reference_station", "distance_km")]
#>   station                                       name prediction_type
#> 1 8675365         Old Tea Kettle Creek (Daymark 173)     subordinate
#> 2 8675622                   Old Tower, Sapelo Island     subordinate
#> 3 8675245                      Hudson Creek entrance     subordinate
#> 4 8675761            Rockdedundy River (Daymark 185)        harmonic
#> 5 8674975            Daymark #156, Head of Mud River        harmonic
#> 6 8674875 Creighton Narrows Entrance, Crescent River     subordinate
#> 7 TEC3491                     Wolf Island, south end     subordinate
#>   reference_station distance_km
#> 1           8670870        2.05
#> 2           8670870        3.34
#> 3           8670870        5.86
#> 4              <NA>        6.61
#> 5              <NA>        7.94
#> 6           8670870        9.32
#> 7           8670870        9.96
```

Harmonic stations have their own predictions at any interval.
Subordinate stations are derived from a reference station by time and
height offsets, and NOAA publishes only their high and low tides.

## Spotting spring tides

The default `interval = "hilo"` gives the time and height of every high
and low tide. Here are the highest high tides at Fort Pulaski, Georgia,
in the first quarter of 2027, shown in local time:

``` r

hilo <- noaa_tides("8670870", "2027-01-01", "2027-03-31",
                   tz = "America/New_York")

highs <- hilo[hilo$type == "H", ]
head(highs[order(-highs$prediction), c("datetime", "prediction")], 6)
#>                datetime prediction
#> 88  2027-01-23 08:31:00      2.519
#> 84  2027-01-22 07:39:00      2.509
#> 314 2027-03-22 21:16:00      2.486
#> 318 2027-03-23 21:59:00      2.471
#> 92  2027-01-24 09:21:00      2.464
#> 200 2027-02-21 08:11:00      2.456
```

Heights are in metres above mean lower low water (MLLW) by default. Pass
`datum = "MSL"` or `"NAVD"` to measure from another reference, and
`units = "standard"` for feet. Both are recorded as attributes on the
result:

``` r

attr(hilo, "datum")
#> [1] "MLLW"
attr(hilo, "units")
#> [1] "metric"
```

Dates are interpreted in UTC. `tz` changes only how times are displayed,
so it is safe across daylight saving changes.

## Observed water level and storm surge

[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
returns the gauge record: hourly by default, every six minutes with
`interval = "6"`, or monthly means with `interval = "monthly"`.
Subtracting the prediction from the observation leaves the non-tidal
residual, mostly weather. Here is San Francisco through the atmospheric
rivers of January 2023:

``` r

obs  <- noaa_water_level("9414290", "2022-12-25", "2023-01-20")
pred <- noaa_tides("9414290", "2022-12-25", "2023-01-20", interval = "h")

sf <- merge(obs[, c("datetime", "water_level")],
            pred[, c("datetime", "prediction")], by = "datetime")
sf$residual <- sf$water_level - sf$prediction

library(ggplot2)
ggplot(sf, aes(datetime, residual)) +
  geom_hline(yintercept = 0, colour = "grey60") +
  geom_line(colour = "#1f4e79") +
  labs(x = NULL, y = "Observed minus predicted (m)",
       title = "San Francisco water level residual, winter 2022-23") +
  theme_minimal()
```

![plot of chunk surge](figures/tides-surge-1.png)

plot of chunk surge

Requests longer than NOAA’s per-call limit (31 days of six-minute data,
one year of hourly) are split automatically, so long records need no
extra code. Recent six-minute data are preliminary (`quality = "p"`)
until NOAA verifies them; readnoaa never caches a window that ends in
the last 60 days.

## Sea-level trends

Monthly means go back more than a century at the oldest gauges.

``` r

msl <- noaa_water_level("9414290", "1900-01-01", "2025-12-31",
                        interval = "monthly", datum = "MSL")

ggplot(msl, aes(date, msl)) +
  geom_line(colour = "grey60") +
  geom_smooth(method = "lm", colour = "#1f4e79", se = FALSE) +
  labs(x = NULL, y = "Monthly mean sea level (m, relative to MSL datum)",
       title = "San Francisco monthly mean sea level") +
  theme_minimal()
```

![plot of chunk monthly](figures/tides-monthly-1.png)

plot of chunk monthly

## Water temperature

About 240 CO-OPS stations measure water temperature, usually on the same
pier as the tide gauge. `noaa_tide_stations("watertemp")` lists them.
Alaska has 26:

``` r

ak <- noaa_tide_stations("watertemp", state = "AK")
head(ak[, c("station", "name", "latitude", "longitude")])
#>   station                       name latitude longitude
#> 1 9450460                  Ketchikan 55.33194 -131.6261
#> 2 9451054             Port Alexander 56.24670 -134.6470
#> 3 9451600                      Sitka 57.05106 -135.3441
#> 4 9452210                     Juneau 58.29880 -134.4106
#> 5 9452400       Skagway, Taiya Inlet 59.45080 -135.3280
#> 6 9452534 BARTLETT COVE, GLACIER BAY 58.45670 -135.8830
```

[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
returns hourly readings by default, or every six minutes with
`interval = "6"`, in degrees Celsius (`units = "standard"` for
Fahrenheit). Long requests are split into one-year chunks for hourly
data and 31-day chunks for six-minute data. Here is the seasonal cycle
at Valdez, Alaska, as daily means. About a fifth of the hourly readings
are missing:

``` r

wt <- noaa_water_temperature("9454240", "2020-01-01", "2025-12-31")

round(mean(is.na(wt$water_temperature)), 2)
#> [1] 0.21

wt$date <- as.Date(wt$datetime)
daily <- aggregate(water_temperature ~ date, data = wt, FUN = mean)

ggplot(daily, aes(date, water_temperature)) +
  geom_point(colour = "#1f4e79", size = 0.4) +
  labs(x = NULL, y = "Daily mean water temperature (°C)",
       title = "Valdez, Alaska, water temperature") +
  theme_minimal()
```

![plot of chunk watertemp](figures/tides-watertemp-1.png)

plot of chunk watertemp

Sensors fail and are pulled for maintenance, so expect gaps, sometimes
long ones: Valdez reported nothing from early 2021 to late 2022. Missing
readings come back as `NA` rather than being dropped, and the `x`, `n`
and `r` columns carry NOAA’s quality flags (maximum, minimum and
rate-of-change checks). The sensors sit in shallow nearshore water, so
they track the harbour, not the open sea. For air temperature on land,
use
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
with a nearby GHCN-Daily station from
[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md).
