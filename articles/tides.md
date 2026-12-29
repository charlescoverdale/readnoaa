# Tides and water levels

NOAA’s Center for Operational Oceanographic Products and Services
(CO-OPS) runs about 300 tide gauges and publishes tide predictions for
about 3,500 places, most of them on the coasts of the United States,
some in the Pacific territories. readnoaa covers it with four functions:

- [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  finds stations.
- [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
  returns astronomical tide predictions, past or future.
- [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
  returns what a gauge actually measured.
- [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
  returns the water temperature at a gauge.

This guide uses one gauge for all four: Fort Pulaski, at the mouth of
the Savannah River in Georgia, which has measured the sea since 1935.

``` r

library(readnoaa)
```

## Finding a station

CO-OPS stations have seven-digit IDs and are separate from the weather
stations used by
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md).
There are three lists: `"waterlevels"` for gauges with observations,
`"tidepredictions"` for every place with published predictions, and
`"watertemp"` for gauges with a temperature sensor. Search any of them
by name, state, bounding box or distance:

``` r

noaa_tide_stations("tidepredictions", lat = 32.03, lon = -80.90,
                   radius_km = 8)[, c("station", "name", "prediction_type",
                                       "reference_station", "distance_km")]
#>   station                                  name prediction_type
#> 1 8670870 Fort Pulaski, Savannah River Entrance        harmonic
#> 2 8670892                           Tybee Light     subordinate
#> 3 8669801        Bloody Point, Daufuskie Island     subordinate
#> 4 TEC3399                  Tybee Creek entrance     subordinate
#> 5 8669815              Fields Cut, Wright River     subordinate
#> 6 8669722        Hargray Pier, Daufuskie Island     subordinate
#>   reference_station distance_km
#> 1              <NA>        0.59
#> 2           8670870        4.25
#> 3           8670870        6.10
#> 4           8670870        7.01
#> 5           8670870        7.04
#> 6           8670870        7.60
```

Harmonic stations, like Fort Pulaski, have their own predictions at any
interval. Subordinate stations are derived from a nearby harmonic
station by time and height offsets, and NOAA publishes only their high
and low tides.

## Predicting the tide

[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
defaults to `interval = "hilo"`: the time and height of every high and
low water. Predictions exist for any date, past or future. Here is the
first quarter of 2027, in local time:

``` r

hilo <- noaa_tides("8670870", "2027-01-01", "2027-03-31",
                   tz = "America/New_York")
head(hilo)
#>   station            datetime prediction type
#> 1 8670870 2026-12-31 20:27:00      0.051    L
#> 2 8670870 2027-01-01 02:53:00      2.052    H
#> 3 8670870 2027-01-01 09:16:00      0.185    L
#> 4 8670870 2027-01-01 15:00:00      1.835    H
#> 5 8670870 2027-01-01 21:22:00      0.087    L
#> 6 8670870 2027-01-02 03:46:00      2.042    H
```

Heights are in metres above mean lower low water (MLLW), the chart
datum, unless you pass another `datum` (`"MSL"`, `"NAVD"` and others) or
`units = "standard"` for feet. Both are stored on the result:

``` r

c(datum = attr(hilo, "datum"), units = attr(hilo, "units"))
#>    datum    units 
#>   "MLLW" "metric"
```

Dates are read in UTC, which is why the first row is the evening of 31
December in New York. `tz` changes only how times are shown, so requests
are safe across daylight saving changes.

![Every predicted high and low water at Fort Pulaski, Georgia, from
January to March 2027, joined into a zigzag band. The band widens a day
or so after each new and full moon (spring tides), to about 3 metres
after the full moon of January, and narrows between them (neap tides).
The highest tide, 2.52 metres above mean lower low water, falls on 23
January, a day after the full moon.](figures/tides-spring-chart-1.png)

## Observed water and storm surge

[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
returns what the gauge recorded: hourly by default, every six minutes
with `interval = "6"`, or monthly means with `interval = "monthly"`.
Subtract the prediction from the observation and what is left is mostly
weather. Hurricane Matthew passed offshore on 8 October 2016:

``` r

obs  <- noaa_water_level("8670870", "2016-10-05", "2016-10-10")
pred <- noaa_tides("8670870", "2016-10-05", "2016-10-10", interval = "h")

matthew <- merge(obs[, c("datetime", "water_level")],
                 pred[, c("datetime", "prediction")], by = "datetime")
matthew$surge <- matthew$water_level - matthew$prediction

matthew[which.max(matthew$water_level), ]
#>               datetime water_level prediction surge
#> 80 2016-10-08 07:00:00       3.815      1.771 2.044
```

![Hourly observed and predicted water level at Fort Pulaski from 5 to 10
October 2016. The observed line follows the predicted tide until 7
October, then rises well above it, peaking at about 3.8 metres above
mean lower low water early on 8 October, about 2 metres above the
predicted tide, before falling back.](figures/tides-matthew-chart-1.png)

Requests longer than NOAA’s per-call limit (31 days of six-minute data,
a year of hourly) are split into pieces automatically. Recent data are
preliminary until NOAA verifies them, so readnoaa always downloads the
last 60 days again.

## Ninety years of sea level

Monthly means go back to the start of each gauge’s record. Measured from
mean sea level, Fort Pulaski’s runs from July 1935:

``` r

msl <- noaa_water_level("8670870", "1900-01-01", "2025-12-31",
                        interval = "monthly", datum = "MSL")
msl <- msl[!is.na(msl$msl), ]
range(msl$date)
#> [1] "1935-07-01" "2025-12-01"

trend <- lm(msl ~ as.numeric(date), data = msl)
mm_per_year <- coef(trend)[[2]] * 365.25 * 1000
c(mm_per_year = mm_per_year,
  cm_since_1935 = mm_per_year * as.numeric(diff(range(msl$date))) / 365.25 / 10)
#>   mm_per_year cm_since_1935 
#>      3.671029     33.193541
```

![Monthly mean sea level at Fort Pulaski from 1935 to 2025, with a
linear trend of 3.7 millimetres a year, a rise of about 33 centimetres
over the record.](figures/tides-msl-chart-1.png)

The straight line here is a quick check. NOAA publishes [trends for each
gauge](https://tidesandcurrents.noaa.gov/sltrends/) and shows how much
of them comes from land that is rising or sinking.

## Water temperature

About 240 gauges carry a water temperature sensor; Fort Pulaski is one.
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
returns hourly readings by default, or every six minutes with
`interval = "6"`, in °C (`units = "standard"` for Fahrenheit):

``` r

wt <- noaa_water_temperature("8670870", "2020-01-01", "2025-12-31")

# The share of hours without a reading
hours <- 24 * (as.numeric(as.Date("2025-12-31") - as.Date("2020-01-01")) + 1)
1 - sum(!is.na(wt$water_temperature)) / hours
#> [1] 0.01687956

wt$date <- as.Date(wt$datetime)
daily <- aggregate(water_temperature ~ date, data = wt, FUN = mean)
daily[c(which.min(daily$water_temperature),
        which.max(daily$water_temperature)), ]
#>            date water_temperature
#> 1820 2025-01-25           7.82500
#> 2005 2025-07-29          31.27917
```

![Daily mean water temperature at Fort Pulaski for each year from 2020
to 2025, overlaid on a single January to December axis. Every year
follows the same cycle from around 10 degrees in January to around 30 in
late July, with 2025 highlighted. The range runs from 7.8 degrees on 25
January 2025 to 31.3 degrees on 29 July
2025.](figures/tides-water-temp-chart-1.png)

Sensors fail and are pulled for maintenance, so gaps are common at some
stations, sometimes for months; Fort Pulaski’s record is unusually
complete, with under 2% of hours missing. A missing reading is `NA`, or
has no row, as in the second half of December 2022, so count the hours
and not only the `NA`s. The `x`, `n` and `r` columns carry NOAA’s
quality flags (maximum, minimum and rate-of-change checks). The sensors
sit in shallow water by the gauge, so they track the estuary, not the
open sea.

For more from the coastal gauges, see the showcase article [The US coast
in five
charts](https://charlescoverdale.github.io/readnoaa/articles/coast.html).
Chart styling is hidden from this page to keep it readable; the full
source is [on
GitHub](https://github.com/charlescoverdale/readnoaa/blob/main/vignettes/tides.Rmd.orig).
