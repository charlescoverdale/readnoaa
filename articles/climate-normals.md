# Climate normals and historical comparisons

Climate normals are NOAA’s 30-year averages for a station: the typical
temperature, rainfall and snowfall for each hour, day and month, and for
the year as a whole. The current set covers 1991 to 2020, following
World Meteorological Organization practice. They answer two kinds of
question: what is a place’s climate like, and was a particular day,
month or year unusual?

This guide uses
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
for both, comparing eight US cities and then setting New York’s 2024
against its normal.

``` r

library(readnoaa)
```

## Fetching normals

[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
takes a station and a period: `"monthly"`, `"daily"`, `"hourly"` or
`"annual"`. Without `datatypes` it returns every variable NOAA publishes
for that period, which for daily normals is more than 70 columns. Name
the ones you need:

``` r

nyc <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
nyc[, c("station", "month", "mly_tavg_normal", "mly_prcp_normal")]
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

Two things to know. Normals are always in US customary units, Fahrenheit
and inches, whatever `units` you pass: NOAA does not publish them in
metric. And the `date` column holds pseudo-dates (`"01"` for January,
`"01-31"` for 31 January), because a normal describes a typical year,
not a particular one. readnoaa adds `month`, `day` and `hour` columns
for joining.

``` r

f_to_c <- function(f) (f - 32) * 5 / 9
in_to_mm <- function(x) x * 25.4
```

## Eight climates

Daily normals give the typical high and low for every day of the year.
Here they are for eight cities:

``` r

cities <- c(
  "Anchorage"     = "USW00026451", "Seattle"     = "USW00024233",
  "Chicago"       = "USW00094846", "New York"    = "USW00094728",
  "San Francisco" = "USW00023272", "Los Angeles" = "USW00023174",
  "Phoenix"       = "USW00023183", "Miami"       = "USW00012839"
)

daily <- do.call(rbind, lapply(names(cities), function(city) {
  d <- noaa_normals(cities[[city]], "daily",
                    datatypes = c("DLY-TMAX-NORMAL", "DLY-TMIN-NORMAL",
                                  "DLY-TAVG-NORMAL"))
  data.frame(city = city, month = d$month, day = d$day,
             high = f_to_c(d$dly_tmax_normal),
             low  = f_to_c(d$dly_tmin_normal),
             mean = f_to_c(d$dly_tavg_normal))
}))

# Warmest day of the year, on average, in each city
peak <- do.call(rbind, lapply(split(daily, daily$city), function(d) {
  d[which.max(d$mean), c("city", "month", "day", "mean")]
}))
peak[order(peak$month, peak$day), ]
#>                        city month day     mean
#> Chicago             Chicago     7  12 24.27778
#> Phoenix             Phoenix     7  13 35.44444
#> New York           New York     7  17 25.50000
#> Anchorage         Anchorage     7  21 15.50000
#> Seattle             Seattle     7  27 20.22222
#> Miami                 Miami     8   4 29.16667
#> Los Angeles     Los Angeles     8  26 21.72222
#> San Francisco San Francisco     9  16 17.22222
```

![Eight small charts of the normal daily temperature range through the
year in Anchorage, Seattle, Chicago, New York, San Francisco, Los
Angeles, Phoenix and Miami. Anchorage and Chicago swing widely between
winter and summer; Miami and Los Angeles barely move. San Francisco's
band peaks in mid-September rather than July, marked with a
dot.](figures/climate-normals-cities-chart-1.png)

## A year’s rainfall in one number

Annual normals hold one value per variable. Total precipitation ranges
from under 200 mm in Phoenix to more than 1,700 mm in Miami:

``` r

annual <- do.call(rbind, lapply(names(cities), function(city) {
  a <- noaa_normals(cities[[city]], "annual", datatypes = "ANN-PRCP-NORMAL")
  data.frame(city = city, prcp_mm = in_to_mm(a$ann_prcp_normal))
}))
annual[order(annual$prcp_mm), ]
#>            city  prcp_mm
#> 7       Phoenix  183.388
#> 6   Los Angeles  310.642
#> 1     Anchorage  417.068
#> 5 San Francisco  581.406
#> 3       Chicago  961.644
#> 2       Seattle  999.236
#> 4      New York 1257.808
#> 8         Miami 1712.214
```

![Bar chart of normal annual precipitation in eight US cities, from 183
millimetres in Phoenix to 1,712 in
Miami.](figures/climate-normals-annual-chart-1.png)

## Was 2024 normal in New York?

To judge a particular year, subtract the normal from the observation.
Monthly observations come from
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
in °C, so convert the normal first:

``` r

obs <- noaa_monthly("USW00094728", "2024-01", "2024-12", datatypes = "TAVG")
obs$month <- as.integer(format(obs$date, "%m"))

nyc$tavg_normal_c <- f_to_c(nyc$mly_tavg_normal)
comp <- merge(obs[, c("month", "tavg")], nyc[, c("month", "tavg_normal_c")])
comp$anomaly <- comp$tavg - comp$tavg_normal_c

round(comp, 1)
#>    month tavg tavg_normal_c anomaly
#> 1      1  2.8           0.9     1.9
#> 2      2  4.5           2.2     2.3
#> 3      3  9.0           6.0     3.0
#> 4      4 13.1          12.1     1.0
#> 5      5 18.3          17.3     1.0
#> 6      6 23.9          22.2     1.7
#> 7      7 26.5          25.3     1.2
#> 8      8 23.9          24.5    -0.6
#> 9      9 20.4          20.7    -0.3
#> 10    10 16.1          14.4     1.7
#> 11    11 10.8           8.9     1.9
#> 12    12  3.5           3.9    -0.4
```

![Bar chart of how far each month of 2024 in Central Park was above or
below its 1991 to 2020 normal mean temperature. Nine months were warmer
than normal, led by March; August, September and December were
cooler.](figures/climate-normals-anomaly-chart-1.png)

The same join works at any resolution: daily observations from
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
against daily normals, matched on month and day, as in
[`vignette("readnoaa")`](https://charlescoverdale.github.io/readnoaa/articles/readnoaa.md).

## Periods and variables

| Period  | Call                          | Rows per station |
|---------|-------------------------------|------------------|
| Monthly | `noaa_normals(id, "monthly")` | 12               |
| Daily   | `noaa_normals(id, "daily")`   | 366              |
| Hourly  | `noaa_normals(id, "hourly")`  | 8,760            |
| Annual  | `noaa_normals(id, "annual")`  | 1                |

Variable codes start with the period (`MLY`, `DLY`, `HLY`, `ANN`).
Common ones:

| Variable | Meaning | Unit |
|----|----|----|
| `MLY-TAVG-NORMAL` | Monthly mean temperature | °F |
| `MLY-TMAX-NORMAL`, `MLY-TMIN-NORMAL` | Monthly mean daily high and low | °F |
| `MLY-PRCP-NORMAL` | Monthly total precipitation | inches |
| `MLY-SNOW-NORMAL` | Monthly total snowfall | inches |
| `DLY-TMAX-NORMAL`, `DLY-TMIN-NORMAL` | Normal high and low for each day | °F |
| `DLY-TMAX-STDDEV` | Standard deviation of the daily high | °F |
| `YTD-PRCP-NORMAL` | Normal precipitation so far this year | inches |
| `ANN-PRCP-NORMAL` | Annual total precipitation | inches |

`noaa_datatypes("normals-monthly-1991-2020", "USW00094728")` lists every
variable a station has. Normals exist only for stations with a long and
complete enough record, most of them in the United States, so check
before building an analysis around one.

Chart styling is hidden from this page to keep it readable. The full
source is [on
GitHub](https://github.com/charlescoverdale/readnoaa/blob/main/vignettes/climate-normals.Rmd.orig).
