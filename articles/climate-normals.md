# Climate normals and historical comparisons

Climate normals are 30-year averages that represent “typical” weather
for a location. NOAA publishes normals for the 1991–2020 period,
following World Meteorological Organization guidelines.

## Fetching monthly normals

``` r

library(readnoaa)
library(ggplot2)

nrm <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
#> ℹ Fetching monthly climate normals
#> ✔ Fetching monthly climate normals [316ms]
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

Normals are published in US customary units (°F, inches) because the
API’s metric conversion is inconsistent for this dataset.

## Visualising the annual cycle

``` r

nrm$tavg_c <- (as.numeric(nrm$mly_tavg_normal) - 32) * 5 / 9
nrm$prcp_mm <- as.numeric(nrm$mly_prcp_normal) * 25.4
nrm$month_name <- factor(month.abb[nrm$month], levels = month.abb)

ggplot(nrm, aes(x = month_name)) +
  geom_col(aes(y = prcp_mm), fill = "#4A90D9", alpha = 0.4, width = 0.6) +
  geom_line(aes(y = tavg_c * 3, group = 1), colour = "#C0392B",
            linewidth = 1.2) +
  geom_point(aes(y = tavg_c * 3), colour = "#C0392B", size = 3) +
  scale_y_continuous(
    name = "Precipitation (mm)",
    sec.axis = sec_axis(~ . / 3, name = "Temperature (°C)")
  ) +
  labs(title = "New York City climate normals (1991–2020)",
       subtitle = "Central Park. Bars: precipitation, line: temperature",
       x = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        axis.title.y.left = element_text(colour = "#4A90D9"),
        axis.title.y.right = element_text(colour = "#C0392B"),
        panel.grid.minor = element_blank())
```

![](climate-normals_files/figure-html/annual-cycle-1.png)

## Comparing observed to normal

How did 2024 temperatures compare to the 30-year average?

``` r

obs <- noaa_monthly("USW00094728", "2024-01", "2024-12",
                    datatypes = "TAVG")
#> ℹ Fetching monthly summaries
#> ✔ Fetching monthly summaries [128ms]
#> 
obs$month <- as.integer(format(obs$date, "%m"))

merged <- merge(obs[, c("month", "tavg")],
                nrm[, c("month", "tavg_c")],
                by = "month")
merged$anomaly <- merged$tavg - merged$tavg_c
merged$month_name <- factor(month.abb[merged$month], levels = month.abb)
merged$sign <- ifelse(merged$anomaly >= 0, "Above normal", "Below normal")
```

``` r

ggplot(merged, aes(x = month_name, y = anomaly, fill = sign)) +
  geom_col(width = 0.7, alpha = 0.85) +
  geom_hline(yintercept = 0, linewidth = 0.4) +
  scale_fill_manual(values = c("Above normal" = "#C0392B",
                                "Below normal" = "#2C5F8A")) +
  labs(title = "New York City temperature anomalies, 2024",
       subtitle = "Departure from 1991–2020 normals (°C)",
       x = NULL, y = "Anomaly (°C)", fill = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](climate-normals_files/figure-html/anomaly-chart-1.png)

## Comparing cities

``` r

stations <- c("USW00094728", "USW00023174", "USW00094846")
city_names <- c("New York", "Los Angeles", "Chicago")

normals_list <- lapply(seq_along(stations), function(i) {
  n <- noaa_normals(stations[i], "monthly",
                    datatypes = "MLY-TAVG-NORMAL")
  n$tavg_c <- (as.numeric(n$mly_tavg_normal) - 32) * 5 / 9
  n$city <- city_names[i]
  n
})
#> ℹ Fetching monthly climate normals
#> ✔ Fetching monthly climate normals [112ms]
#> 
#> ℹ Fetching monthly climate normals
#> ✔ Fetching monthly climate normals [110ms]
#> 
#> ℹ Fetching monthly climate normals
#> ✔ Fetching monthly climate normals [111ms]
#> 
all_normals <- do.call(rbind, normals_list)
all_normals$month_name <- factor(month.abb[all_normals$month],
                                 levels = month.abb)
```

``` r

ggplot(all_normals, aes(x = month_name, y = tavg_c,
                        colour = city, group = city)) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 2.5) +
  scale_colour_manual(values = c("New York" = "#2C5F8A",
                                 "Los Angeles" = "#D4833B",
                                 "Chicago" = "#5A8A6E")) +
  labs(title = "Monthly normal temperatures",
       subtitle = "30-year averages (1991–2020)",
       x = NULL, y = "Temperature (°C)", colour = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](climate-normals_files/figure-html/city-comparison-1.png)

## Daily normals

For finer resolution, useful for detecting heat waves or building
agricultural models:

``` r

daily_nrm <- noaa_normals("USW00094728", "daily",
                          datatypes = c("DLY-TAVG-NORMAL",
                                        "DLY-TMAX-NORMAL",
                                        "DLY-TMIN-NORMAL"))
#> ℹ Fetching daily climate normals
#> ✔ Fetching daily climate normals [222ms]
#> 
daily_nrm$tavg_c <- (as.numeric(daily_nrm$dly_tavg_normal) - 32) * 5 / 9
daily_nrm$tmax_c <- (as.numeric(daily_nrm$dly_tmax_normal) - 32) * 5 / 9
daily_nrm$tmin_c <- (as.numeric(daily_nrm$dly_tmin_normal) - 32) * 5 / 9

ggplot(daily_nrm, aes(x = day)) +
  geom_ribbon(aes(ymin = tmin_c, ymax = tmax_c),
              fill = "#4A90D9", alpha = 0.2) +
  geom_line(aes(y = tavg_c), colour = "#2C5F8A", linewidth = 0.6) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey50",
             linewidth = 0.3) +
  scale_x_continuous(breaks = c(1, 32, 60, 91, 121, 152,
                                182, 213, 244, 274, 305, 335),
                     labels = month.abb) +
  labs(title = "Daily normal temperatures, New York City",
       subtitle = "1991–2020 averages, shaded area shows normal daily range",
       x = NULL, y = "Temperature (°C)") +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        panel.grid.minor = element_blank())
```

![](climate-normals_files/figure-html/daily-normals-1.png)

## Available normal periods

| Period  | Function call               | Granularity       |
|:--------|:----------------------------|:------------------|
| Monthly | noaa_normals(id, “monthly”) | 12 values/year    |
| Daily   | noaa_normals(id, “daily”)   | 366 values/year   |
| Hourly  | noaa_normals(id, “hourly”)  | 8,784 values/year |
| Annual  | noaa_normals(id, “annual”)  | 1 value           |
