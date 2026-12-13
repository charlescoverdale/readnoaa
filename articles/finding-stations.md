# Finding weather stations

Every NOAA data request needs a station ID. This vignette shows how to
find the right station for your analysis, and how to avoid stations that
look right but have stopped reporting.

## By location

[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
finds the closest stations to a latitude/longitude point:

``` r

library(readnoaa)
library(ggplot2)

syd <- noaa_nearby(-33.87, 151.21, radius_km = 30)
#> ℹ Searching for nearby stations
#> ✔ Searching for nearby stations [1.8s]
#> 
syd[1:5, c("station", "name", "distance_km")]
#>       station                          name distance_km
#> 1 ASN00066006        SYDNEY BOTANIC GARDENS   0.6967202
#> 2 ASN00066062     SYDNEY (OBSERVATORY HILL)   1.1324809
#> 3 ASN00066139                    PADDINGTON   1.6030305
#> 4 ASN00066015           CROWN ST. RESERVOIR   1.7433853
#> 5 ASN00066149 GLEBE POINT SYD. WATER SUPPLY   2.4923022
```

To filter to only active stations, add `element` and `active_since`:

``` r

syd_active <- noaa_nearby(-33.87, 151.21, radius_km = 30,
                          datatypes = "TMAX", active_since = 2025)
#> ℹ Searching for nearby stations
#> ✔ Searching for nearby stations [276ms]
#> 
#> ℹ Downloading the GHCN-Daily element inventory (~36 MB, cached after first use).
syd_active[1:5, c("station", "name", "distance_km")]
#>       station                           name distance_km
#> 1 ASN00066196 SYDNEY HARBOUR (WEDDING CAKE W    5.859814
#> 2 ASN00066037             SYDNEY AIRPORT AMO    9.162697
#> 3 ASN00066194      CANTERBURY RACECOURSE AWS    9.760497
#> 4 ASN00066124 PARRAMATTA NORTH (MASONS DRIVE   19.748268
#> 5 ASN00066059               TERREY HILLS AWS   19.976242
```

## By name

``` r

noaa_stations(text = "Tokyo")[, c("station", "name", "latitude", "longitude")]
#> ℹ Searching for stations
#> ✔ Searching for stations [173ms]
#> 
#>       station  name latitude longitude
#> 1 JA000047662 TOKYO   35.683  139.7670
#> 2 JAW00043311 TOKYO   35.550  139.7667
```

## Checking what a station records

Stations vary enormously in what they measure.
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
shows the full picture:

``` r

noaa_coverage("UKM00003772",
              datatypes = c("TMAX", "TMIN", "PRCP", "SNOW"))
#>       station element first_year last_year years
#> 1 UKM00003772    PRCP       1949      2025    77
#> 2 UKM00003772    TMAX       1973      2025    53
#> 3 UKM00003772    TMIN       1973      2025    53
```

Heathrow records temperature and precipitation but not snowfall: the
SNOW row is simply absent.

## Visualising station coverage

When comparing several candidate stations, it helps to visualise their
record lengths:

``` r

stations <- c("USW00094728", "UKM00003772", "JA000047662", "ASN00066037")
station_names <- c("New York", "London", "Tokyo", "Sydney")

cov_list <- lapply(seq_along(stations), function(i) {
  c <- noaa_coverage(stations[i], datatypes = c("TMAX", "TMIN", "PRCP"))
  c$city <- station_names[i]
  c
})
cov_all <- do.call(rbind, cov_list)

ggplot(cov_all, aes(y = city, colour = city)) +
  geom_segment(aes(x = first_year, xend = last_year,
                   yend = city),
               linewidth = 3, alpha = 0.7) +
  geom_point(aes(x = first_year), size = 2) +
  geom_point(aes(x = last_year), size = 2) +
  facet_wrap(~ toupper(element), ncol = 1) +
  scale_colour_manual(values = c("New York" = "#2C5F8A",
                                 "London" = "#D4833B",
                                 "Tokyo" = "#5A8A6E",
                                 "Sydney" = "#8B5E83")) +
  labs(title = "Station record lengths",
       subtitle = "How far back each station's data goes",
       x = "Year", y = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "none",
        panel.grid.minor = element_blank(),
        strip.text = element_text(face = "bold"))
```

![](finding-stations_files/figure-html/coverage-comparison-1.png)

## A complete workflow

Find a station near Berlin, verify it has recent temperature data, then
fetch and plot it:

``` r

berlin <- noaa_nearby(52.52, 13.40, radius_km = 30,
                      datatypes = "TMAX", active_since = 2024)
#> ℹ Searching for nearby stations
#> ✔ Searching for nearby stations [143ms]
#> 
station_id <- berlin$station[1]
station_id
#> [1] "GME00111445"
```

``` r

noaa_coverage(station_id, datatypes = c("TMAX", "TMIN"))
#>       station element first_year last_year years
#> 1 GME00111445    TMAX       1931      2026    96
#> 2 GME00111445    TMIN       1931      2026    96
```

``` r

temps <- noaa_daily(station_id, "2024-01-01", "2024-12-31",
                    datatypes = c("TMAX", "TMIN"))
#> ℹ Fetching daily summaries
#> ✔ Fetching daily summaries [259ms]
#> 
temps$tavg <- (temps$tmax + temps$tmin) / 2

ggplot(temps, aes(x = date)) +
  geom_ribbon(aes(ymin = tmin, ymax = tmax),
              fill = "#D4833B", alpha = 0.25) +
  geom_line(aes(y = tavg), colour = "#A0592B", linewidth = 0.5) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey50",
             linewidth = 0.3) +
  scale_x_date(date_breaks = "2 months", date_labels = "%b") +
  labs(title = paste("Daily temperatures in", temps$name[1], "(2024)"),
       subtitle = paste("Station", station_id,
                        "(shading: daily min/max range)"),
       x = NULL, y = "Temperature (°C)") +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        panel.grid.minor = element_blank())
```

![](finding-stations_files/figure-html/berlin-fetch-plot-1.png)

## Common station IDs

| Station     | Location                |
|:------------|:------------------------|
| USW00094728 | New York (Central Park) |
| USW00023174 | Los Angeles (LAX)       |
| USW00094846 | Chicago (O’Hare)        |
| USW00014739 | Boston (Logan)          |
| UKM00003772 | London (Heathrow)       |
| ASN00066037 | Sydney (Airport)        |
| JA000047662 | Tokyo                   |
| GME00111445 | Berlin (Tempelhof)      |
| FRM00007156 | Paris (Montsouris)      |
