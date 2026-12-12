# Getting started with readnoaa

## Why readnoaa?

The R ecosystem’s main package for NOAA data, **rnoaa** (from rOpenSci),
was archived from CRAN in February 2024 when NOAA deprecated its CDO v2
API. The planned replacement never materialised.

**readnoaa** fills this gap. It targets NOAA’s current [NCEI Data
Service
API](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation),
which is actively maintained, requires no API key, and covers the same
daily, monthly, and annual data that rnoaa provided — plus 30-year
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

nyc <- noaa_daily("USW00094728", "2024-01-01", "2024-12-31",
                  datatypes = c("TMAX", "TMIN", "PRCP"))
head(nyc)
#>      station                        name       date tmax tmin  prcp
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  8.3  1.7   0.0
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  5.6 -1.6   0.0
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  6.1  1.1   4.8
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  7.2 -2.1   0.0
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-05  2.8 -4.4   0.0
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-06  0.6 -6.0   0.0
```

Data is returned in metric units by default (°C, mm). Pass
`units = "standard"` for Fahrenheit and inches.

## Plotting temperature

The returned data frame works directly with base R or ggplot2:

``` r

library(ggplot2)

ggplot(nyc, aes(x = date)) +
  geom_ribbon(aes(ymin = tmin, ymax = tmax), fill = "steelblue", alpha = 0.3) +
  geom_line(aes(y = (tmax + tmin) / 2), colour = "steelblue") +
  labs(title = "New York City daily temperature, 2024",
       subtitle = "Central Park (USW00094728)",
       x = NULL, y = "Temperature (°C)") +
  theme_minimal()
```

## Multiple stations

Pass a vector of station IDs to compare locations in a single call:

``` r

cities <- noaa_monthly(
  c("USW00094728", "USW00023174", "USW00094846"),
  "2024-01", "2024-12",
  datatypes = "TAVG"
)
head(cities)
#>      station                                     name       date tavg
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-01-01 14.2
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-02-01 14.4
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-03-01 14.9
#>  USW00094728              NY CITY CENTRAL PARK, NY US 2024-01-01  2.1
#>  USW00094728              NY CITY CENTRAL PARK, NY US 2024-02-01  5.3
#>  USW00094728              NY CITY CENTRAL PARK, NY US 2024-03-01  8.4
```

## Finding stations

If you don’t know the station ID, find stations near a location:

``` r

london <- noaa_nearby(51.5, -0.1, radius_km = 50,
                      element = "TMAX", active_since = 2025)
london[, c("station", "name", "distance_km")]
#>      station     name distance_km
#>  UKM00003772 HEATHROW    25.11402
```

The `element` and `active_since` arguments filter to stations that
actually record the variable you need and are still reporting. Without
them you’ll get stations that stopped reporting years ago.

Or search by name:

``` r

noaa_stations(text = "Heathrow")[, c("station", "name", "wmo_id")]
#>      station     name wmo_id
#>  UKE00107650 HEATHROW   <NA>
#>  UKM00003772 HEATHROW  03772
```

## Checking station coverage

Before building an analysis around a station, check what it records and
how current its data is:

``` r

noaa_coverage("USW00094728", element = c("TMAX", "TMIN", "PRCP"))
#>      station element first_year last_year years
#>  USW00094728    PRCP       1869      2026   158
#>  USW00094728    TMAX       1869      2026   158
#>  USW00094728    TMIN       1869      2026   158
```

Central Park has 158 years of continuous data. Not every station is this
good — many international stations have gaps or have stopped reporting.

## Monthly and annual summaries

For longer-term analysis, use pre-aggregated summaries instead of
aggregating daily data yourself:

``` r

annual <- noaa_annual("USW00094728", "2000-01-01", "2024-01-01",
                      datatypes = "TAVG")
head(annual)
#>      station                        name       date tavg
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2000-01-01 13.0
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2001-01-01 13.5
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2002-01-01 13.2
```

## Climate normals

Climate normals are 30-year averages (1991–2020) that represent typical
conditions. They are the baseline for comparing current weather to
“normal”:

``` r

nrm <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
nrm[, c("station", "month", "mly_tavg_normal", "mly_prcp_normal")]
#>      station month mly_tavg_normal mly_prcp_normal
#>  USW00094728     1            33.7            3.64
#>  USW00094728     2            35.9            3.19
#>  USW00094728     3            42.8            4.29
#>  ...
```

Note: normals are published in US customary units (°F, inches) because
the API’s metric conversion is inconsistent for this dataset.

See
[`vignette("climate-normals")`](https://charlescoverdale.github.io/readnoaa/articles/climate-normals.md)
for a worked example comparing observed temperatures to normals.

## Caching

Data is cached locally after the first download. Requests for recent
data (last 5 weeks) expire after 1 day; older data expires after 30
days. Use
[`cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/cache_info.md)
to see what’s stored,
[`clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/clear_cache.md)
to reset, or pass `refresh = TRUE` to any function to force a fresh
download.

## Migrating from rnoaa

If you have existing rnoaa code, the migration is straightforward:

``` r

# rnoaa (no longer works)
# library(rnoaa)
# ghcnd_search("USW00094728", var = "TMAX",
#              date_min = "2024-01-01", date_max = "2024-12-31")

# readnoaa equivalent
library(readnoaa)
noaa_daily("USW00094728", "2024-01-01", "2024-12-31",
           datatypes = "TMAX")
```

The main mapping:

| rnoaa function | readnoaa equivalent |
|----|----|
| `ghcnd_search()` | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| `ncdc()` with `datasetid = "GSOM"` | [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) |
| `ncdc()` with `datasetid = "GSOY"` | [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) |
| `ncdc_stations()` | [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) |
| `ghcnd_stations()` | [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) |
| `meteo_nearby_stations()` | [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md) |

Station IDs and data type codes (TMAX, TMIN, PRCP, etc.) are identical
between the two packages.
