# readnoaa

Download weather records from around the world, and tides on the coasts
of the United States, into R from NOAA, the US weather and ocean agency.

## A diary that began in 1869

On 1 January 1869 the temperature in New York’s Central Park reached
−1.7°C and fell to −7.2°C. We know because somebody wrote it down. The
diary has gone on ever since, and its latest entries are from this year.

It is one of [more than
100,000](https://www.ncei.noaa.gov/products/land-based-station/global-historical-climatology-network-daily),
from 180 countries and territories, that the National Oceanic and
Atmospheric Administration (NOAA) has collected. Some go back more than
175 years. NOAA also measures the height of the sea around the United
States, and can tell you when high tide will be next year.

All of this is free, and needs no key. Getting at it takes some care:

- **Every place has a code.** Central Park is `USW00094728`. The codes
  are in one very long file, and what each station has measured is in
  another
- **Mistakes get no answer.** Ask for a station that does not exist, or
  misspell the code for temperature, and you get an empty table or an
  empty column, not an error
- **Missing values can look like numbers.** Some datasets write -9999 or
  99.99 for a value that they do not have
- **Tides are a service of their own,** with other codes, other rules,
  and a limit on how much you may ask for at once

`readnoaa` handles this and gives you a data frame.

## How is this different from what already exists?

You can ask NOAA yourself. For the highest temperature on each day of
2024, that looks like this:

``` r

# Without readnoaa
url <- paste0("https://www.ncei.noaa.gov/access/services/data/v1?dataset=daily-summaries",
              "&stations=USW00094728&startDate=2024-01-01&endDate=2024-12-31",
              "&dataTypes=TMAX&units=metric&format=csv")
park <- read.csv(url)
park$DATE <- as.Date(park$DATE)
# ... then check that you got what you asked for, try again if NOAA is busy,
# and save the result ...

# With readnoaa
park <- noaa_daily("USW00094728", "2024-01", "2024-12", "TMAX")
```

There are other packages, and one may suit you better:

- [worldmet](https://CRAN.R-project.org/package=worldmet) is the one to
  use for hourly weather. It covers more than 30,000 places around the
  world, and was updated in November 2026
- [GHCNr](https://CRAN.R-project.org/package=GHCNr) reads the same daily
  data from the same NOAA service, and adds them up by month and year
  itself. `readnoaa` gets NOAA’s own monthly and annual figures
- [GSODR](https://CRAN.R-project.org/package=GSODR) reads the Global
  Summary of the Day, converts it to metric units, and adds measures of
  humidity. NOAA stopped updating those data on 29 August 2025
- [noaa](https://CRAN.R-project.org/package=noaa) uses Climate Data
  Online, another NOAA service, which needs a key
- [rtide](https://CRAN.R-project.org/package=rtide) works out tides for
  637 US stations on your own computer, without the internet
- [rnoaa](https://github.com/ropensci/rnoaa) covered more of NOAA than
  any of these, storms and sea ice included. It was removed from CRAN on
  24 February 2024

`readnoaa` is for daily, monthly and annual weather, the 30-year
averages called normals, and tides, and for finding the station that has
them.

## Installation

``` r

install.packages("readnoaa")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/readnoaa")
```

This page describes the development version. The [change
log](https://charlescoverdale.github.io/readnoaa/news/) lists what
differs from the version on CRAN.

## Examples

Five questions about New York. The same code works elsewhere, though
tides are mostly for the United States.

### 1. Which weather station is nearest?

``` r

library(readnoaa)

near <- noaa_nearby(40.75, -73.99, radius_km = 20, datatypes = "TMAX", active_since = 2025)
near[c("station", "name", "distance_km")]
#>       station                   name distance_km
#> 1 USW00094728     NY CITY CNTRL PARK    3.659979
#> 2 USW00014732           LAGUARDIA AP    9.800132
#> 3 USC00288884           TETERBORO AP   13.326057
#> 4 USW00094741           TETERBORO AP   13.326057
#> 5 USC00283704               HARRISON   13.639861
#> 6 USW00014734 NEWARK LIBERTY INTL AP   16.850359
```

`datatypes` and `active_since` leave out stations that never measured
the temperature, or stopped long ago. `noaa_coverage("USW00094728")`
lists everything that one station has measured, and for which years.

### 2. Has the city got warmer?

``` r

year <- noaa_annual("USW00094728", "1870-01-01", "2025-12-31", "TAVG")

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(year$date, year$tavg, type = "l", col = "grey60", xlab = "", ylab = "Degrees Celsius")
title("Average temperature in Central Park", adj = 0, font.main = 1)
lines(year$date, stats::filter(year$tavg, rep(1 / 10, 10), sides = 1), lwd = 3, col = "#c4442f")
legend("topleft", c("Each year", "Ten years to date"), col = c("grey60", "#c4442f"), lwd = c(1, 3), bty = "n")
```

![Line chart of the average temperature in Central Park in each year
since 1870, with ten-year
averages](reference/figures/README-warmer-1.png)

Yes. The ten years to 2025 were 2.7°C warmer on average than the 1870s.
But not all of that need be the climate. NOAA [does not
adjust](https://doi.org/10.1175/JTECH-D-11-00103.1) these records for
changes at the station, such as a new thermometer or a city that grew up
around it.

### 3. How much rain is normal?

[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
gives the average for 1991 to 2020, in inches and degrees Fahrenheit, as
NOAA publishes it. Here it is next to 2024:

``` r

normal <- noaa_normals("USW00094728", "monthly", "MLY-PRCP-NORMAL")
rain <- noaa_monthly("USW00094728", "2024-01", "2024-12", "PRCP")

data.frame(month = month.abb, normal_mm = round(normal$mly_prcp_normal * 25.4), rain_2024_mm = rain$prcp)
#>    month normal_mm rain_2024_mm
#> 1    Jan        92        134.1
#> 2    Feb        81         52.1
#> 3    Mar       109        230.3
#> 4    Apr       104         88.3
#> 5    May       101        104.4
#> 6    Jun       115         43.4
#> 7    Jul       117        106.7
#> 8    Aug       116        178.2
#> 9    Sep       109         40.1
#> 10   Oct       111          0.3
#> 11   Nov        91         85.0
#> 12   Dec       111        115.1
```

About 111 mm falls in a normal October. In October 2024 there was 0.3
mm.

### 4. When is high tide?

Tide stations have codes of their own.
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
finds them, and
[`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md)
works for any date, past or future:

``` r

noaa_tide_stations(lat = 40.75, lon = -73.99, radius_km = 20)[c("station", "name", "distance_km")]
#>   station        name distance_km
#> 1 8518750 The Battery        5.86

noaa_tides("8518750", "2027-06-01", "2027-06-02", tz = "America/New_York")
#>   station            datetime prediction type
#> 1 8518750 2027-06-01 00:10:00      0.218    L
#> 2 8518750 2027-06-01 05:49:00      1.259    H
#> 3 8518750 2027-06-01 12:02:00      0.140    L
#> 4 8518750 2027-06-01 18:10:00      1.592    H
#> 5 8518750 2027-06-02 01:00:00      0.115    L
#> 6 8518750 2027-06-02 06:43:00      1.304    H
#> 7 8518750 2027-06-02 12:49:00      0.092    L
#> 8 8518750 2027-06-02 18:56:00      1.700    H
```

Heights are in metres above the average of the lowest tide of each day
(`"MLLW"`), as in NOAA’s own tide tables. `datum` chooses another level.

### 5. How high did Hurricane Sandy push the sea?

[`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md)
gives what the gauge measured. Take away the tide, and what is left is
the storm:

``` r

sea <- noaa_water_level("8518750", "2012-10-28", "2012-10-31", tz = "America/New_York")
tide <- noaa_tides("8518750", "2012-10-28", "2012-10-31", interval = "h", tz = "America/New_York")

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(sea$datetime, sea$water_level, type = "l", lwd = 3, col = "#1f4e79", ylim = c(-1, 5), yaxs = "i",
     xlab = "", ylab = "Metres above MLLW")
title("The sea at the Battery, New York, October 2012", adj = 0, font.main = 1)
lines(tide$datetime, tide$prediction, lwd = 2, col = "grey60")
legend("topright", c("Measured", "Tide table"), col = c("#1f4e79", "grey60"), lwd = c(3, 2), bty = "n")
```

![Line chart of the measured and predicted height of the sea at the
southern tip of Manhattan from 28 to 31 October
2012](reference/figures/README-sandy-1.png)

At 9:00pm on 29 October 2012 the water was 4.3 metres above the usual
low tide, 2.8 metres more than the tide alone would have given.

There is a guide, [Tides and water
levels](https://charlescoverdale.github.io/readnoaa/articles/tides.html),
and an article, [The US coast in five
charts](https://charlescoverdale.github.io/readnoaa/articles/coast.html).

## Functions

### Weather

| Function | Description |
|----|----|
| [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) | Temperature, rain, snow and wind for each day |
| [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) | The same for each month, as averages and totals |
| [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) | The same for each year |
| [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md) | What is usual for each month, day or hour: averages for 1991 to 2020 |

### Tides and the sea

| Function | Description |
|----|----|
| [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md) | Tide predictions for any date |
| [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md) | Measured height of the water, back to the start of each gauge |
| [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md) | Measured temperature of the water |

### Finding a station

| Function | Description |
|----|----|
| [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md) | Weather stations near a place, nearest first |
| [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) | Weather stations by name or area |
| [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md) | What a station has measured, and for which years |
| [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md) | Tide stations by state, name, area or distance |

### Everything else

| Function | Description |
|----|----|
| [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md) | Any other dataset in the same NOAA service, such as reports from ships, or hourly weather in the United States |
| [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md) | The common datasets |
| [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md) | The codes of what a station measures |
| [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md) | Delete the files that the package has saved |

### Good to know

- **Missing days.** A day on which a station reported nothing has no
  row. A day with some readings has `NA` for the others. Count the rows
  before you add up a year
- **How recent.** Stations in the United States are a few days to a week
  behind. Others can be months behind, or closed.
  [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
  shows the last year of each. NOAA replaced its older hourly datasets
  in August 2025. For hourly weather since then, use
  `noaa_get("local-climatological-data-v2", ...)`, which is mostly for
  stations in the United States
- **Doubtful values.** NOAA checks every daily value and marks the ones
  that fail, but publishes them all. So does
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md):
  `include_flags = TRUE` adds the marks, and its help page shows how to
  remove those values. Monthly and annual figures leave them out
- **Positions.** They are NOAA’s, and a few are wrong. Hampstead, in
  north-west London, is listed to the east of Greenwich
- **Units.** Metric unless you ask for `units = "standard"`. Normals are
  always in degrees Fahrenheit and inches
- **Heating degree days** in
  [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md)
  are for a season: north of the equator, 2025 is July 2024 to
  June 2025. For a calendar year, add up
  [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
- **Time.** Tides and water levels are in UTC unless you give `tz`. So
  is the hourly weather in the dataset `global-hourly`, but both
  editions of `local-climatological-data` are in the station’s standard
  time
- **Saved files.** Downloads are kept in
  `tools::R_user_dir("readnoaa", "cache")` and used for 30 days, or for
  one day if they are recent. Tide predictions are kept for good.
  `refresh = TRUE` downloads again
- **When NOAA is down,** you get the saved copy and a warning with its
  date
- **Speed.** The package sends about one request every two seconds.
  Fifty years of daily weather take a minute and a half, and fifty years
  of monthly weather take a moment

## Academic references

- Menne, M. J., Durre, I., Vose, R. S., Gleason, B. E. and
  Houston, T. G. (2012). An overview of the Global Historical
  Climatology Network-Daily database. *Journal of Atmospheric and
  Oceanic Technology*, 29(7), 897-910.
  [doi:10.1175/JTECH-D-11-00103.1](https://doi.org/10.1175/JTECH-D-11-00103.1).
  Where the daily weather comes from and what it cannot tell you. Cite
  it if you use
  [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md).
- Durre, I., Menne, M. J., Gleason, B. E., Houston, T. G. and
  Vose, R. S. (2010). Comprehensive automated quality assurance of daily
  surface observations. *Journal of Applied Meteorology and
  Climatology*, 49(8), 1615-1633.
  [doi:10.1175/2010JAMC2375.1](https://doi.org/10.1175/2010JAMC2375.1).
  The checks behind the marks on doubtful values, and how often they are
  wrong.
- Arguez, A., Durre, I., Applequist, S., Vose, R. S., Squires, M. F.,
  Yin, X., Heim, R. R. and Owen, T. W. (2012). NOAA’s 1981-2010 U.S.
  Climate Normals: An overview. *Bulletin of the American Meteorological
  Society*, 93(11), 1687-1697.
  [doi:10.1175/BAMS-D-11-00197.1](https://doi.org/10.1175/BAMS-D-11-00197.1).
  How normals are worked out, for the edition before the one in
  [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md).

## Related packages

| Package | What it adds |
|----|----|
| [climatekit](https://github.com/charlescoverdale/climatekit) | Climate indices, such as frost days and heatwaves, from daily weather |
| [carbondata](https://github.com/charlescoverdale/carbondata) | Emissions, allowances and auction prices from carbon markets |
| [worldmet](https://CRAN.R-project.org/package=worldmet) | Hourly weather around the world |
| [GSODR](https://CRAN.R-project.org/package=GSODR) | The Global Summary of the Day up to August 2025, with measures of humidity |
| [rtide](https://CRAN.R-project.org/package=rtide) | Tide predictions without the internet |

## Licence

The package is under the MIT licence. It is not made or endorsed by
NOAA. NOAA’s tide and water level data are [in the public
domain](https://tidesandcurrents.noaa.gov/disclaimers.html) unless
marked otherwise. For the weather, NOAA asks you to [cite the
dataset](https://www.ncei.noaa.gov/access/metadata/landing-page/bin/iso?id=gov.noaa.ncdc:C00861),
with the date on which you downloaded it.

Records from outside the United States come with a condition. [NOAA’s
documentation](https://www.ncei.noaa.gov/data/daily-summaries/doc/GHCND_documentation.pdf)
says that they are for research, education and other non-commercial use,
and that neither they nor anything derived from them may be provided to
other users.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/readnoaa/issues).

## Keywords

NOAA, NCEI, GHCN-Daily, CO-OPS, weather data, climate data, temperature,
rainfall, snow, climate normals, weather stations, tides, tide
predictions, water level, sea level, storm surge, water temperature
