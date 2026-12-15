# Getting started with readnoaa

## Why readnoaa?

The R ecosystem’s main package for NOAA data, **rnoaa** (from rOpenSci),
was archived from CRAN in February 2024 when NOAA deprecated its CDO v2
API. The planned replacement never materialised.

**readnoaa** fills this gap. It targets NOAA’s current [NCEI Data
Service
API](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation),
which is actively maintained, requires no API key, and covers the same
daily, monthly, and annual data that rnoaa provided, plus 30-year
climate normals.

If you’re migrating from rnoaa, the main differences are:

|             | rnoaa                         | readnoaa             |
|-------------|-------------------------------|----------------------|
| API         | NCDC v2 (deprecated)          | NCEI Data Service v1 |
| API key     | Required                      | Not required         |
| CRAN status | Archived                      | Active               |
| Station IDs | Same GHCN IDs                 | Same GHCN IDs        |
| Data types  | Same codes (TMAX, TMIN, etc.) | Same codes           |

Your station IDs and data type codes carry over directly.

## Installation

``` r

install.packages("readnoaa")
```

## Fetching daily weather data

The most common task: get daily temperature and precipitation for a
station. Station IDs follow the GHCN-Daily format (e.g. `USW00094728`
for Central Park, New York).

``` r

library(readnoaa)
library(ggplot2)

nyc <- noaa_daily("USW00094728", "2024-01-01", "2024-12-31",
                  datatypes = c("TMAX", "TMIN", "PRCP"))
#> ℹ Fetching daily summaries
#> ✔ Fetching daily summaries [651ms]
#> 
head(nyc)
#>       station                        name       date prcp tmax tmin
#> 1 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  0.8  8.3  1.7
#> 2 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  0.0  5.6 -1.6
#> 3 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  0.0  6.1  1.1
#> 4 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  0.0  7.2 -2.1
#> 5 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-05  0.0  2.8 -3.2
#> 6 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-06 10.4  3.3 -0.5
```

Data is returned in metric units by default (°C, mm). Pass
`units = "standard"` for Fahrenheit and inches.

## Visualising a year of weather

A temperature ribbon chart with daily highs and lows is one of the most
informative ways to show a year of weather:

``` r

nyc$tavg <- (nyc$tmax + nyc$tmin) / 2

ggplot(nyc, aes(x = date)) +
  geom_ribbon(aes(ymin = tmin, ymax = tmax),
              fill = "#4A90D9", alpha = 0.25) +
  geom_line(aes(y = tavg), colour = "#2C5F8A", linewidth = 0.5) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey50",
             linewidth = 0.3) +
  scale_x_date(date_breaks = "2 months", date_labels = "%b") +
  labs(title = "New York City daily temperatures, 2024",
       subtitle = "Central Park (USW00094728). Shading: daily min/max range",
       x = NULL, y = "Temperature (°C)") +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        panel.grid.minor = element_blank())
```

![](readnoaa_files/figure-html/temperature-ribbon-1.png)

And daily precipitation as a bar chart beneath it:

``` r

ggplot(nyc[nyc$prcp > 0, ], aes(x = date, y = prcp)) +
  geom_col(fill = "#4A90D9", alpha = 0.7, width = 1) +
  scale_x_date(date_breaks = "2 months", date_labels = "%b",
               limits = range(nyc$date)) +
  labs(title = "New York City daily precipitation, 2024",
       subtitle = "Central Park (USW00094728)",
       x = NULL, y = "Precipitation (mm)") +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        panel.grid.minor = element_blank())
#> Warning: Removed 2 rows containing missing values or values outside the scale range
#> (`geom_col()`).
```

![](readnoaa_files/figure-html/precipitation-bars-1.png)

## Comparing multiple cities

Pass a vector of station IDs to compare locations in a single call:

``` r

cities <- noaa_monthly(
  c("USW00094728", "USW00023174", "USW00094846"),
  "2024-01", "2024-12",
  datatypes = "TAVG"
)
#> ℹ Fetching monthly summaries
#> ✔ Fetching monthly summaries [127ms]
#> 

city_labels <- c(
  "USW00094728" = "New York",
  "USW00023174" = "Los Angeles",
  "USW00094846" = "Chicago"
)
cities$city <- city_labels[cities$station]

ggplot(cities, aes(x = date, y = tavg, colour = city)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  scale_colour_manual(values = c("New York" = "#2C5F8A",
                                 "Los Angeles" = "#D4833B",
                                 "Chicago" = "#5A8A6E")) +
  scale_x_date(date_breaks = "2 months", date_labels = "%b") +
  labs(title = "Monthly average temperatures, 2024",
       subtitle = "Three US cities compared",
       x = NULL, y = "Temperature (°C)", colour = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](readnoaa_files/figure-html/multi-city-1.png)

## Finding stations

If you don’t know the station ID, find stations near a location:

``` r

london <- noaa_nearby(51.5, -0.1, radius_km = 50,
                      datatypes = "TMAX", active_since = 2025)
#> ℹ Searching for nearby stations
#> ✔ Searching for nearby stations [2.4s]
#> 
#> ℹ Downloading the GHCN-Daily element inventory (~36 MB, cached after first use).
london[, c("station", "name", "distance_km")]
#>       station       name distance_km
#> 1 UKM00003772   HEATHROW    25.11402
#> 2 UKE00107650   HEATHROW    38.07617
#> 3 UKE00105901    WRITTLE    44.79834
#> 4 UKE00156884     WISLEY    45.08199
#> 5 UKE00105900 ROTHAMSTED    46.49501
```

The `element` and `active_since` arguments filter to stations that
actually record the variable you need and are still reporting.

See
[`vignette("finding-stations")`](https://charlescoverdale.github.io/readnoaa/articles/finding-stations.md)
for a complete guide to station discovery.

## Climate normals

Climate normals are 30-year averages (1991–2020). They are the standard
baseline for comparing current weather to “normal”:

``` r

nrm <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
#> ℹ Fetching monthly climate normals
#> ✔ Fetching monthly climate normals [267ms]
#> 
nrm[, c("station", "month", "mly_tavg_normal", "mly_prcp_normal")]
#>        station month mly_tavg_normal mly_prcp_normal
#> 1  USW00094728     1            33.7            3.64
#> 2  USW00094728     2            35.9            3.19
#> 3  USW00094728     3            42.8            4.29
#> 4  USW00094728     4            53.7            4.09
#> 5  USW00094728     5            63.2            3.96
#> 6  USW00094728     6            72.0            4.54
#> 7  USW00094728     7            77.5            4.60
#> 8  USW00094728     8            76.1            4.56
#> 9  USW00094728     9            69.2            4.31
#> 10 USW00094728    10            57.9            4.38
#> 11 USW00094728    11            48.0            3.58
#> 12 USW00094728    12            39.1            4.38
```

See
[`vignette("climate-normals")`](https://charlescoverdale.github.io/readnoaa/articles/climate-normals.md)
for worked examples comparing observed temperatures to normals.

## Caching

Data is cached locally after the first download. Use
[`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md)
to see what’s stored,
[`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
to reset, or pass `refresh = TRUE` to force a fresh download.

## Migrating from rnoaa

The main mapping:

| rnoaa function | readnoaa equivalent |
|----|----|
| `ghcnd_search()` | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| `ncdc()` with `datasetid = "GSOM"` | [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) |
| `ncdc()` with `datasetid = "GSOY"` | [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) |
| `ncdc_stations()` | [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) |
| `meteo_nearby_stations()` | [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md) |

Station IDs and data type codes (TMAX, TMIN, PRCP, etc.) are identical
between the two packages.
