# Finding weather stations

Every NOAA data request needs a station ID. This vignette shows how to
find the right station for your analysis — and how to avoid stations
that look right but have stopped reporting.

## By location

[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
finds the closest stations to a latitude/longitude point:

``` r

library(readnoaa)

# Stations within 30 km of central Sydney
syd <- noaa_nearby(-33.87, 151.21, radius_km = 30)
syd[, c("station", "name", "distance_km")]
#>      station                           name distance_km
#>  ASN00066062    SYDNEY (OBSERVATORY HILL)        2.75
#>  ASN00066196 SYDNEY HARBOUR (WEDDING CAKE W)    5.86
#>  ASN00066037             SYDNEY AIRPORT AMO      9.16
#>  ...
```

The first result — Sydney Observatory Hill — is the closest. But is it
still reporting?

``` r

noaa_coverage("ASN00066062", element = "TMAX")
#>      station element first_year last_year years
#>  ASN00066062    TMAX       1859      2020   162
```

It stopped in 2020. To filter to only active stations, add `element` and
`active_since`:

``` r

syd <- noaa_nearby(-33.87, 151.21, radius_km = 30,
                   element = "TMAX", active_since = 2025)
syd[, c("station", "name", "distance_km")]
#>      station                           name distance_km
#>  ASN00066196 SYDNEY HARBOUR (WEDDING CAKE W)    5.86
#>  ASN00066037             SYDNEY AIRPORT AMO      9.16
#>  ASN00066194      CANTERBURY RACECOURSE AWS      9.76
```

Now every station in the list is currently recording maximum
temperature.

## By name

[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
searches by text:

``` r

noaa_stations(text = "Tokyo")[, c("station", "name", "latitude", "longitude")]
#>      station          name latitude longitude
#>  JA000047662         TOKYO   35.692   139.750
#>  JAE00247662 TOKYO YOTEIEN   35.690   139.760
```

Text matching is literal by default. For pattern matching, use
`regex = TRUE`:

``` r

noaa_stations(text = "^SAN FRAN", regex = TRUE)[, c("station", "name")]
```

## By bounding box

For a geographic region, pass a bounding box as
`c(south, west, north, east)`:

``` r

# Stations in a box around the Bay Area
bay <- noaa_stations(bbox = c(37.2, -122.6, 38.0, -121.8))
nrow(bay)
#> [1] 47
```

## Checking what a station records

Stations vary enormously in what they measure. A station might record
temperature but not wind, or precipitation but not snowfall.
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
shows the full picture:

``` r

noaa_coverage("USW00094728")
#>      station element first_year last_year years
#>  USW00094728    PRCP       1869      2026   158
#>  USW00094728    SNOW       1869      2026   158
#>  USW00094728    SNWD       1869      2026   158
#>  USW00094728    TMAX       1869      2026   158
#>  USW00094728    TMIN       1869      2026   158
#>  ...
```

For a specific set of variables:

``` r

noaa_coverage("UKM00003772",
              element = c("TMAX", "TMIN", "PRCP", "SNOW"))
#>      station element first_year last_year years
#>  UKM00003772    PRCP       1949      2026    78
#>  UKM00003772    TMAX       1949      2026    78
#>  UKM00003772    TMIN       1949      2026    78
```

Heathrow records temperature and precipitation but not snowfall — the
SNOW row is simply absent.

## A complete workflow

Putting it together: find a station near Berlin, verify it has recent
temperature data, then fetch it.

``` r

# 1. Find stations near Berlin
berlin <- noaa_nearby(52.52, 13.40, radius_km = 30,
                      element = "TMAX", active_since = 2024)
station_id <- berlin$station[1]
station_id
#> [1] "GME00111445"

# 2. Check its record
noaa_coverage(station_id, element = c("TMAX", "TMIN"))
#>      station element first_year last_year years
#>  GME00111445    TMAX       1876      2026   151
#>  GME00111445    TMIN       1876      2026   151

# 3. Fetch data
temps <- noaa_daily(station_id, "2024-01-01", "2024-12-31",
                    datatypes = c("TMAX", "TMIN"))
head(temps)
#>      station               name       date tmax tmin
#>  GME00111445 BERLIN-TEMPELHOF 2024-01-01  7.5  2.5
#>  GME00111445 BERLIN-TEMPELHOF 2024-01-02  5.0  1.0
#>  ...
```

## Common station IDs

For quick reference, here are well-known stations with long, continuous
records:

| Station       | Location                | TMAX from |
|---------------|-------------------------|-----------|
| `USW00094728` | New York (Central Park) | 1869      |
| `USW00023174` | Los Angeles (LAX)       | 1944      |
| `USW00094846` | Chicago (O’Hare)        | 1958      |
| `USW00014739` | Boston (Logan)          | 1936      |
| `UKM00003772` | London (Heathrow)       | 1949      |
| `ASN00066037` | Sydney (Airport)        | 1929      |
| `JA000047662` | Tokyo                   | 1875      |
| `GME00111445` | Berlin (Tempelhof)      | 1876      |
| `FRM00007156` | Paris (Montsouris)      | 1900      |
