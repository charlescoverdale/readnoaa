# Climate normals and historical comparisons

Climate normals are 30-year averages that represent “typical” weather
for a location. NOAA publishes normals for the 1991–2020 period,
following World Meteorological Organization guidelines. They are the
standard baseline for answering “is this month warmer than normal?” or
“how does this city’s climate compare to that one?”

## Fetching monthly normals

``` r

library(readnoaa)

nrm <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
nrm[, c("station", "month", "mly_tavg_normal", "mly_prcp_normal")]
#>      station month mly_tavg_normal mly_prcp_normal
#>  USW00094728     1            33.7            3.64
#>  USW00094728     2            35.9            3.19
#>  USW00094728     3            42.8            4.29
#>  USW00094728     4            53.4            3.94
#>  USW00094728     5            63.1            3.98
#>  USW00094728     6            72.3            4.54
#>  USW00094728     7            78.1            4.60
#>  USW00094728     8            76.5            4.44
#>  USW00094728     9            69.5            4.31
#>  USW00094728    10            57.9            4.38
#>  USW00094728    11            47.0            3.44
#>  USW00094728    12            37.5            3.98
```

Normals are published in US customary units (°F, inches). The
`mly_tavg_normal` column is the average temperature in Fahrenheit and
`mly_prcp_normal` is precipitation in inches. This is an NCEI convention
— the API’s metric conversion is inconsistent for normals, so readnoaa
always requests the published units.

## Comparing observed to normal

A common analysis: how did this year’s temperatures compare to the
30-year average? Fetch the monthly observed data alongside the normals.

``` r

# Observed monthly temperatures for 2024
obs <- noaa_monthly("USW00094728", "2024-01", "2024-12",
                    datatypes = "TAVG")

# Normals (already fetched above)
# Convert normal from °F to °C for comparison
nrm$tavg_normal_c <- (nrm$mly_tavg_normal - 32) * 5 / 9

# Merge on month
obs$month <- as.integer(format(obs$date, "%m"))
merged <- merge(obs, nrm[, c("month", "tavg_normal_c")], by = "month")

# Anomaly: how much warmer/cooler than normal
merged$anomaly <- merged$tavg - merged$tavg_normal_c
merged[, c("month", "tavg", "tavg_normal_c", "anomaly")]
#>  month  tavg tavg_normal_c anomaly
#>      1   2.1          0.94    1.16
#>      2   5.3          2.17    3.13
#>      3   8.4          6.00    2.40
#>  ...
```

## Comparing cities

Normals let you compare the climate of different locations on a common
scale:

``` r

stations <- c(
  "USW00094728",   # New York
  "USW00023174",   # Los Angeles
  "UKM00003772"    # London
)

normals_list <- lapply(stations, function(s) {
  n <- noaa_normals(s, "monthly", datatypes = "MLY-TAVG-NORMAL")
  n$tavg_c <- (n$mly_tavg_normal - 32) * 5 / 9
  n
})
all_normals <- do.call(rbind, normals_list)

# Pivot for comparison
library(ggplot2)
ggplot(all_normals, aes(x = month, y = tavg_c, colour = name)) +
  geom_line(linewidth = 1) +
  geom_point() +
  scale_x_continuous(breaks = 1:12, labels = month.abb) +
  labs(title = "Monthly normal temperatures",
       subtitle = "30-year averages, 1991-2020",
       x = NULL, y = "Temperature (°C)", colour = NULL) +
  theme_minimal() +
  theme(legend.position = "bottom")
```

## Daily normals

For finer resolution, use daily normals — the expected temperature for
each day of the year:

``` r

daily_nrm <- noaa_normals("USW00094728", "daily",
                          datatypes = "DLY-TAVG-NORMAL",
                          start_date = "06-01", end_date = "08-31")
head(daily_nrm[, c("station", "day", "dly_tavg_normal")])
#>      station   day dly_tavg_normal
#>  USW00094728   152            65.4
#>  USW00094728   153            65.6
#>  USW00094728   154            65.9
```

The `day` column is the day of the year (1–366). Daily normals are
useful for detecting heat waves (sustained departures from the daily
expected value) or for agriculture and energy models that need day-level
baselines.

## Available normal periods

Four temporal resolutions are available:

| Period  | Function call                 | Granularity       |
|---------|-------------------------------|-------------------|
| Monthly | `noaa_normals(id, "monthly")` | 12 values/year    |
| Daily   | `noaa_normals(id, "daily")`   | 366 values/year   |
| Hourly  | `noaa_normals(id, "hourly")`  | 8,784 values/year |
| Annual  | `noaa_normals(id, "annual")`  | 1 value           |

The daily and hourly periods accept `start_date` and `end_date` to
narrow the window, which is useful for large datasets.

## Common normal variables

| Variable          | Description                         | Unit   |
|-------------------|-------------------------------------|--------|
| `MLY-TAVG-NORMAL` | Monthly average temperature         | °F     |
| `MLY-TMAX-NORMAL` | Monthly average maximum temperature | °F     |
| `MLY-TMIN-NORMAL` | Monthly average minimum temperature | °F     |
| `MLY-PRCP-NORMAL` | Monthly total precipitation         | inches |
| `MLY-SNOW-NORMAL` | Monthly total snowfall              | inches |
| `DLY-TAVG-NORMAL` | Daily average temperature           | °F     |
| `DLY-TMAX-NORMAL` | Daily average maximum temperature   | °F     |
| `DLY-TMIN-NORMAL` | Daily average minimum temperature   | °F     |
| `ANN-TAVG-NORMAL` | Annual average temperature          | °F     |

Use `list_datatypes("normals-monthly", station_id)` to see the full set
available for a given station.
