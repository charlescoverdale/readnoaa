# Getting started with readnoaa

readnoaa downloads weather and climate data from NOAA’s National Centers
for Environmental Information (NCEI): daily, monthly and annual
observations from more than 130,000 stations worldwide, the 1991 to 2020
climate normals, and tides, water levels and water temperature from
NOAA’s coastal gauges. No API key is needed.

This guide works through one place and one year, Central Park in New
York in 2024, to show the main functions. By the end you will have
fetched daily weather, compared it with the 30-year normal, found the
driest month in 155 years of records, and built a long-run temperature
series.

``` r

library(readnoaa)
```

## Your first request

Every weather station has a GHCN-Daily identifier. Central Park’s is
`USW00094728`.
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
takes one or more station IDs, a date range and the variables you want:

``` r

nyc <- noaa_daily("USW00094728", "2024-01-01", "2024-12-31",
                  datatypes = c("TMAX", "TMIN", "PRCP"))
head(nyc)
#>       station                        name       date prcp tmax tmin
#> 1 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  0.8  8.3  1.7
#> 2 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  0.0  5.6 -1.6
#> 3 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  0.0  6.1  1.1
#> 4 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  0.0  7.2 -2.1
#> 5 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-05  0.0  2.8 -3.2
#> 6 USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-06 10.4  3.3 -0.5
```

One row per station per day, in metric units (°C and mm); pass
`units = "standard"` for Fahrenheit and inches. The variable codes are
GHCN-Daily’s: `TMAX` and `TMIN` are the daily maximum and minimum
temperature, `PRCP` is precipitation.
[`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md)
lists the codes a dataset offers.

## Was 2024 a normal year?

A year of readings means little on its own. NOAA’s climate normals give
the 1991 to 2020 average for every day of the year at each station, and
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
fetches them. Normals come in Fahrenheit and inches whatever you ask
for, so convert before comparing:

``` r

normals <- noaa_normals("USW00094728", "daily",
                        datatypes = c("DLY-TMAX-NORMAL", "DLY-TMIN-NORMAL",
                                      "DLY-TAVG-NORMAL", "YTD-PRCP-NORMAL"))

f_to_c <- function(f) (f - 32) * 5 / 9

nyc$md <- format(nyc$date, "%m-%d")
year <- merge(nyc, normals[, c("date", "dly_tmax_normal", "dly_tmin_normal",
                               "dly_tavg_normal", "ytd_prcp_normal")],
              by.x = "md", by.y = "date", suffixes = c("", "_normal"))
year <- year[order(year$date), ]

year$anomaly <- (year$tmax + year$tmin) / 2 - f_to_c(year$dly_tavg_normal)

c(days_warmer_than_normal = mean(year$anomaly > 0),
  mean_anomaly_c          = mean(year$anomaly))
#> days_warmer_than_normal          mean_anomaly_c 
#>               0.6092896               1.1920158
```

Normals use pseudo-dates (`"01-31"`), because they describe a typical
year, not a particular one; matching on month and day joins them to any
year.

![Daily temperature range in Central Park through 2024, drawn as one
vertical bar per day from the low to the high, coloured red when the
day's mean was above the 1991 to 2020 normal and blue when below, over a
grey band showing the normal range. 61% of days were warmer than normal.
The hottest day was 8 July at 35 degrees and the coldest night was 22
December at minus 10.5 degrees.](figures/readnoaa-year-chart-1.png)

The year averaged 1.2 °C above normal, and only August, September and
December came in below.

## The driest month on record

The `ytd_prcp_normal` column is the normal precipitation to date, so
running totals can be compared directly:

``` r

year$cum_mm    <- cumsum(year$prcp)
year$normal_mm <- year$ytd_prcp_normal * 25.4

year[year$date %in% as.Date(c("2024-09-30", "2024-11-17", "2024-12-31")),
     c("date", "cum_mm", "normal_mm")]
#>           date cum_mm normal_mm
#> 274 2024-09-30  977.6   944.372
#> 322 2024-11-17  982.4  1105.408
#> 366 2024-12-31 1178.0  1257.808
```

Between 30 September and 17 November Central Park recorded 4.8 mm of
rain.
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
returns monthly totals back to 1869, which shows how rare that was:

``` r

monthly <- noaa_monthly("USW00094728", "1869-01", "2024-12",
                        datatypes = "PRCP")
monthly <- monthly[!is.na(monthly$prcp), ]

nrow(monthly)
#> [1] 1872
head(monthly[order(monthly$prcp), c("date", "prcp")], 4)
#>            date prcp
#> 1870 2024-10-01  0.3
#> 966  1949-06-01  0.6
#> 1138 1963-10-01  3.5
#> 1520 1995-08-01  4.6
```

October 2024, with 0.3 mm, is the driest of the 1,872 months on record.

![Cumulative precipitation in Central Park through 2024 against the 1991
to 2020 normal. The 2024 line tracks the normal until September, runs
flat through October and the first half of November while the normal
keeps rising, and ends the year at 1,178 millimetres against a normal of
1,258.](figures/readnoaa-rain-chart-1.png)

## A century and a half of temperature

[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md)
returns yearly summaries. Central Park’s begins in 1870:

``` r

annual <- noaa_annual("USW00094728", "1869-01-01", "2024-12-31",
                      datatypes = "TAVG")
annual <- annual[!is.na(annual$tavg), ]
annual$yr <- as.integer(format(annual$date, "%Y"))

tail(annual[order(annual$tavg), c("yr", "tavg")], 4)
#>       yr tavg
#> 144 2012 14.1
#> 152 2020 14.1
#> 155 2023 14.4
#> 156 2024 14.4
```

![Annual mean temperature in Central Park from 1870 to 2024, rising from
around 11 degrees in the late nineteenth century to 14.4 degrees in 2023
and 2024, which tie as the warmest years on
record.](figures/readnoaa-annual-chart-1.png)

Some of that rise is urban: Central Park sits in the middle of a city
that has grown around it since 1870. Comparing with a rural station
nearby is the usual check, and the next section shows how to find one.

## Several stations at once

Every data function takes a vector of station IDs and returns them
stacked, with the station name attached:

``` r

noaa_monthly(c("USW00094728", "USW00023174", "USW00094846"),
             "2024-01", "2024-02", datatypes = "TAVG")
#>       station                                       name       date tavg
#> 1 USW00023174   LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-01-01 13.9
#> 2 USW00023174   LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-02-01 13.5
#> 3 USW00094728                NY CITY CENTRAL PARK, NY US 2024-01-01  2.8
#> 4 USW00094728                NY CITY CENTRAL PARK, NY US 2024-02-01  4.5
#> 5 USW00094846 CHICAGO OHARE INTERNATIONAL AIRPORT, IL US 2024-01-01 -3.1
#> 6 USW00094846 CHICAGO OHARE INTERNATIONAL AIRPORT, IL US 2024-02-01  4.2
```

## Finding a station

If you know a place but not its station ID, search by coordinates. The
`datatypes` and `active_since` arguments keep only stations that record
what you need and are still reporting:

``` r

noaa_nearby(51.5, -0.1, radius_km = 50, datatypes = "TMAX",
            active_since = 2025)[, c("station", "name", "distance_km")]
#>       station       name distance_km
#> 1 UKM00003772   HEATHROW    25.11402
#> 2 UKE00107650   HEATHROW    38.07617
#> 3 UKE00105901    WRITTLE    44.79834
#> 4 UKE00156884     WISLEY    45.08199
#> 5 UKE00105900 ROTHAMSTED    46.49501
```

Without those two arguments most of the list would be stations that
closed decades ago.
[`vignette("finding-stations")`](https://charlescoverdale.github.io/readnoaa/articles/finding-stations.md)
covers station search in detail,
[`vignette("climate-normals")`](https://charlescoverdale.github.io/readnoaa/articles/climate-normals.md)
goes further with normals, and
[`vignette("tides")`](https://charlescoverdale.github.io/readnoaa/articles/tides.md)
covers the coastal gauges.

## Caching

Downloads are cached on disk. Requests that include the last five weeks
expire after a day, since NOAA is still adding to them; older data
expires after 30 days.
[`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md)
shows what is stored,
[`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
empties it, and `refresh = TRUE` on any function forces a fresh
download.

## Coming from rnoaa

The rOpenSci package rnoaa was archived from CRAN in 2024 after NOAA
retired the API it used. readnoaa uses NCEI’s current Data Service API.
Station IDs and variable codes are the same, so most code needs only the
function name changed:

| rnoaa | readnoaa |
|----|----|
| `ghcnd_search()` | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| `ncdc(datasetid = "GSOM")` | [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) |
| `ncdc(datasetid = "GSOY")` | [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) |
| `ncdc_stations()`, `ghcnd_stations()` | [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) |
| `meteo_nearby_stations()` | [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md) |
| `coops_search()` | [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md), [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md) |

Chart styling is hidden from this page to keep it readable. The full
source is [on
GitHub](https://github.com/charlescoverdale/readnoaa/blob/main/vignettes/readnoaa.Rmd.orig).
