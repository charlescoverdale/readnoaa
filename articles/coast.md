# The US coast in five charts

NOAA’s Center for Operational Oceanographic Products and Services runs
tide gauges from the Arctic to the Caribbean. Some have recorded the sea
for more than a century; many also log water temperature every six
minutes. readnoaa reaches all of it with four functions:
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md),
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md),
[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
and
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md).

This article tells five stories with them. Each starts from the readnoaa
calls that fetch its data. The chart styling is left out to keep the
page readable; the [full
source](https://github.com/charlescoverdale/readnoaa/blob/main/vignettes/articles/coast.Rmd.orig)
has every line.

``` r

library(readnoaa)
```

## 1. Marine heatwaves, gauge by gauge

Many tide gauges also log water temperature every six minutes. Compare
each month with that station’s own average for the same calendar month
and the coast’s hot and cold spells stand out, station by station.

``` r

# 48 gauges, 12 per coast, spread north to south. Each has hourly
# readings in July 2012, 2016 and 2024.
picks <- c(
  "9461380", "9462620", "9459881", "9450460", "9457804", "9451600",
  "9457292", "9452634", "9453220", "9455760", "9455920", "9491094",
  "8723970", "8670870", "8658120", "8638610", "8571421", "8557380",
  "8574680", "8545240", "8518750", "8452660", "8418150", "8410140",
  "8779770", "8775792", "8726520", "8773259", "8761724", "8770971",
  "8764044", "8768094", "8761305", "8767961", "8747437", "8736897",
  "9410170", "9410840", "9413450", "9414523", "9414863", "9418767",
  "9431647", "9440422", "9441102", "9446484", "9444900", "9449880"
)
stations <- noaa_tide_stations("watertemp", limit = Inf)
stations <- stations[stations$station %in% picks, ]

fetch_monthly <- function(id) {
  x <- noaa_water_temperature(id, "2010-01-01", "2025-12-31")
  x$month <- format(x$datetime, "%Y-%m")
  m <- aggregate(water_temperature ~ month, data = x, FUN = mean)
  n <- aggregate(water_temperature ~ month, data = x, FUN = length)
  data.frame(station = id, m[n$water_temperature >= 360, ])  # half the hours
}
monthly <- do.call(rbind, lapply(stations$station, fetch_monthly))

# Each month against the station's own mean for that calendar month
monthly$cal <- substr(monthly$month, 6, 7)
normal <- aggregate(water_temperature ~ station + cal, data = monthly,
                    FUN = mean)
names(normal)[3] <- "normal"
monthly <- merge(monthly, normal)
monthly$anomaly <- monthly$water_temperature - monthly$normal
nrow(monthly)
#> [1] 8751
```

![Heat map of three-month water temperature anomalies at 48 US tide
gauges from 2010 to 2025, grouped into Alaska, the Pacific, the Gulf of
Mexico and the Atlantic. Nearly every gauge in Alaska and on the Pacific
turns red during 2014 and stays red into 2016, the marine heatwave known
as the Blob. Smaller red blocks mark the northwest Atlantic in 2012 and
the Gulf in 2023 and 2024.](figures/coast-hero-chart-1.png)

From late 2013 a vast patch of warm water, nicknamed the Blob, sat off
the Pacific coast of North America. Nearly every gauge from the
Aleutians to San Diego turned red during 2014 and stayed red into 2016.
Other events stand out too:

- the northwest Atlantic’s 2012 heatwave, strongest in the Gulf of Maine
  and New England;
- the bitter winters of 2014 and 2015, blue across the Gulf and
  Atlantic;
- the Gulf’s record heat of 2023 and 2024.

Tide gauges are not built for climate monitoring. Sensors drift, fail
and are moved, and harbours run warmer or cooler than the open sea.
Months where a gauge disagreed with its four nearest neighbours by more
than 2°C are greyed out: 2.4% of the record, nearly half of it at two
Gulf gauges, Bulk Terminal and Shell Beach, whose sensors went astray.

## 2. Sea level is falling in Alaska

Monthly mean sea level goes back to the 1850s at the oldest gauges. The
four here, from 1900 on, tell four different stories, because a tide
gauge is bolted to land, and land moves too.

``` r

gauges <- c(Juneau = "9452210", `San Francisco` = "9414290",
            `New York` = "8518750", Galveston = "8771450")

msl <- do.call(rbind, lapply(names(gauges), function(place) {
  x <- noaa_water_level(gauges[[place]], "1900-01-01", "2025-12-31",
                        interval = "monthly", datum = "MSL")
  data.frame(place = place, date = x$date, msl = x$msl)
}))

msl$year <- as.numeric(format(msl$date, "%Y")) +
  (as.numeric(format(msl$date, "%m")) - 0.5) / 12

trends <- sapply(split(msl, msl$place),
                 function(d) 1000 * coef(lm(msl ~ year, data = d))[[2]])
round(sort(trends), 1)
#>        Juneau San Francisco      New York     Galveston 
#>         -13.5           2.0           3.2           6.6
```

![Four small charts of monthly mean sea level since 1900. Juneau falls
13.5 mm a year, San Francisco rises 2.0, New York 3.2 and Galveston
6.6.](figures/coast-msl-chart-1.png)

Juneau’s sea level has fallen by more than a metre since the 1930s: the
land is rebounding as the glaciers around it have melted since the
Little Ice Age, and it is rising faster than the ocean. Galveston has
the opposite problem: the Texas coast is subsiding, partly from
groundwater and oil extraction, so the local rise is more than three
times San Francisco’s. These are relative trends, the numbers that
matter to anyone who owns a harbour wall.

## 3. Hurricane Sandy’s surge

A storm surge is the gap between what the water did and what the tide
tables said it would do. readnoaa returns both on the same timestamps,
so the surge is a subtraction.

``` r

obs  <- noaa_water_level("8518750", "2012-10-25", "2012-11-02",
                         tz = "America/New_York")
pred <- noaa_tides("8518750", "2012-10-25", "2012-11-02", interval = "h",
                   tz = "America/New_York")

sandy <- merge(obs[, c("datetime", "water_level")],
               pred[, c("datetime", "prediction")], by = "datetime")
sandy$surge <- sandy$water_level - sandy$prediction

sandy[which.max(sandy$water_level),
      c("datetime", "water_level", "prediction", "surge")]
#>                datetime water_level prediction surge
#> 122 2012-10-29 21:00:00       4.263      1.473  2.79
```

![Hourly water level at the Battery, New York, 25 October to 2 November
2012. Observed water tracks the predicted tide until Hurricane Sandy,
peaking at 4.26 m at 9pm on 29 October, 2.8 m above the
prediction.](figures/coast-sandy-chart-1.png)

Sandy’s timing was the worst case: the predicted high tide was at
8:48pm, and the water was highest at 9:24pm, by the gauge’s six-minute
readings. Six hours either way, at low tide, the same surge would have
topped out about 1.4 metres lower. For any gauge and any storm, the same
three lines measure the surge.

## 4. The moon’s pull on Cook Inlet

Tide predictions are pure astronomy, so
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
works for dates in the future as easily as the past. Anchorage, at the
head of Cook Inlet, has one of the largest tidal ranges in the world.

``` r

anc <- noaa_tides("9455920", "2026-03-01", "2026-04-30", interval = "h")

anc$day <- as.Date(anc$datetime, tz = "America/Anchorage")
daily_range <- tapply(anc$prediction, anc$day, function(x) diff(range(x)))
range(daily_range)
#> [1]  5.070 10.681
```

![Predicted hourly tide at Anchorage for March and April 2026. The daily
range swells to about 10.7 m shortly after each new and full moon and
shrinks to about 5 m between them.](figures/coast-anc-chart-1.png)

The spring tides arrive one to three days after the new and full moons,
not on them: the ocean takes time to respond to the pull. That lag, the
“age of the tide”, is visible in every cycle above.

## 5. The sea smooths the seasons

Valdez sits at the head of a fjord off Prince William Sound. The tide
gauge logs the harbour’s temperature; a weather station 1.3 km away logs
the air.
[`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md)
and
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md)
put them side by side.

``` r

water <- noaa_water_temperature("9454240", "2023-01-01", "2025-12-31")
air   <- noaa_daily("USC00509687", "2023-01-01", "2025-12-31",
                    datatypes = c("TMAX", "TMIN"))

water$date <- as.Date(water$datetime)
water_daily <- aggregate(water_temperature ~ date, data = water, FUN = mean)
air$air_temperature <- (air$tmax + air$tmin) / 2

range(water_daily$water_temperature)
#> [1]  3.508333 13.895833
range(air$air_temperature, na.rm = TRUE)
#> [1] -19.15  17.20
```

![Daily mean air and harbour water temperature at Valdez, Alaska, 2023
to 2025. Air swings from about minus 19 to 17 degrees Celsius; the water
stays between about 3.5 and 14 degrees and on average peaks a month
later.](figures/coast-valdez-chart-1.png)

Water holds heat far better than air, so the harbour lags the weather
and never follows it to extremes. Through the coldest snaps of the past
three winters, when the air’s daily mean fell to −19°C, the harbour’s
never fell below 3.5°C.

## Where next

- [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
  lists every station; pass `type = "watertemp"` for those with a
  temperature sensor.
- The [tides
  guide](https://charlescoverdale.github.io/readnoaa/articles/tides.md)
  covers datums, units, time zones and the request limits readnoaa
  handles for you.
- Long requests are split into the chunks NOAA allows and cached, so
  sixteen years of hourly readings is still one function call.
