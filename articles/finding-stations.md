# Finding weather stations

Every readnoaa data request starts with a station ID, and picking the
wrong one is the most common way to get an empty result or a short,
patchy series. NOAA’s station list includes every station that has ever
reported, so most of what it holds is history. This guide shows how to
find a station that records what you need and is still doing it.

``` r

library(readnoaa)
```

## The station list is mostly history

[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
searches the full GHCN-Daily list. With `limit = Inf` it returns
everything; `active_since` keeps only stations that have reported in or
after a given year.

``` r

all_stations <- noaa_stations(limit = Inf)
active       <- noaa_stations(active_since = 2025, limit = Inf)

c(listed = nrow(all_stations), reporting_since_2025 = nrow(active))
#>               listed reporting_since_2025 
#>               133041                43703
```

![World map of all 133,041 stations in the GHCN-Daily list. Grey dots
are stations that have stopped reporting; blue dots are the 43,703 that
have reported since the start of 2025. Active stations are densest in
the United States, Canada, Europe and Australia; much of Africa, South
America and Asia is grey.](figures/finding-stations-world-map-1.png)

## The nearest station is usually the wrong one

[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
searches by distance from a point and returns the closest stations
first, 25 by default. Here are the stations nearest central Sydney:

``` r

syd <- noaa_nearby(-33.87, 151.21, radius_km = 30)
head(syd[, c("station", "name", "distance_km")], 5)
#>       station                          name distance_km
#> 1 ASN00066006        SYDNEY BOTANIC GARDENS   0.6967202
#> 2 ASN00066062     SYDNEY (OBSERVATORY HILL)   1.1324809
#> 3 ASN00066139                    PADDINGTON   1.6030305
#> 4 ASN00066015           CROWN ST. RESERVOIR   1.7433853
#> 5 ASN00066149 GLEBE POINT SYD. WATER SUPPLY   2.4923022
```

[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
reads NOAA’s station inventory and reports, for each station and
variable, the first and last year with data. Run it on all 25 at once:

``` r

cov <- noaa_coverage(syd$station)
cov <- cov[cov$element %in% c("PRCP", "TMAX"), ]

table(cov$element)
#> 
#> PRCP TMAX 
#>   23    4
cov[cov$element == "TMAX", ]
#>         station element first_year last_year years
#> 9   ASN00066009    TMAX       1966      1967     2
#> 40  ASN00066062    TMAX       1859      2020   162
#> 82  ASN00066160    TMAX       1968      1975     8
#> 101 ASN00066196    TMAX       1997      2026    30
```

Of the 25 stations nearest the city centre, 23 have ever recorded
rainfall and only four have ever recorded temperature. Observatory Hill,
Sydney’s reference station since 1859, stopped reporting to GHCN-Daily
in 2020. The only one still recording temperature is Wedding Cake West,
a light structure in the harbour, 5.9 km out.

![Timeline of the record held by each of the 25 stations nearest central
Sydney, ordered by distance. Most are thin grey rainfall-only records
that ended decades ago. Four have temperature records, drawn thick:
Observatory Hill from 1859 to 2020, two short records in the 1960s and
1970s, and Sydney Harbour Wedding Cake West from 1997 to 2026, the only
one still running.](figures/finding-stations-sydney-chart-1.png)

## Filter before you fetch

[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md)
and
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md)
take the same two filters as the example above: `datatypes` keeps
stations that have ever recorded the variables you name, and
`active_since` keeps stations that have reported them in or after a
given year. Together they turn the 25 nearest stations into the stations
you can use:

``` r

noaa_nearby(-33.87, 151.21, radius_km = 30, datatypes = "TMAX",
            active_since = 2025)[, c("station", "name", "distance_km")]
#>       station                           name distance_km
#> 1 ASN00066196 SYDNEY HARBOUR (WEDDING CAKE W    5.859814
#> 2 ASN00066037             SYDNEY AIRPORT AMO    9.162697
#> 3 ASN00066194      CANTERBURY RACECOURSE AWS    9.760497
#> 4 ASN00066124 PARRAMATTA NORTH (MASONS DRIVE   19.748268
#> 5 ASN00066059               TERREY HILLS AWS   19.976242
#> 6 ASN00066137          BANKSTOWN AIRPORT AWS   21.319963
```

## Searching by name

`text` matches station names, ignoring case. It is a plain text match
unless you set `regex = TRUE`:

``` r

noaa_stations(text = "Tokyo")[, c("station", "name", "latitude", "longitude")]
#>       station  name latitude longitude
#> 1 JA000047662 TOKYO   35.683  139.7670
#> 2 JAW00043311 TOKYO   35.550  139.7667
```

Names are as NOAA records them: capitals, cut at 30 characters and often
abbreviated. Searching for `"CENTRAL PARK"` misses New York’s station,
which the list calls `"NY CITY CNTRL PARK"`, so search for a short
fragment and check the coordinates:

``` r

noaa_stations(text = "CNTRL PARK")[, c("station", "name")]
#>       station                    name
#> 1 USC00052221 DENVER CNTRL PARK 1 SSE
#> 2 USW00094728      NY CITY CNTRL PARK
```

## What a station records

Stations differ a great deal in what they measure.
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
with no `datatypes` lists everything:

``` r

cp <- noaa_coverage("USW00094728")
nrow(cp)
#> [1] 59
head(cp[order(cp$first_year), ], 8)
#>        station element first_year last_year years
#> 17 USW00094728    PRCP       1869      2026   158
#> 22 USW00094728    SNOW       1869      2026   158
#> 25 USW00094728    TMAX       1869      2026   158
#> 26 USW00094728    TMIN       1869      2026   158
#> 9  USW00094728    DASF       1877      1911    35
#> 14 USW00094728    MDSF       1877      1911    35
#> 23 USW00094728    SNWD       1888      2026   139
#> 44 USW00094728    WT04       1891      2026   136
```

For a short list of variables, missing rows mean the station never
recorded them. Heathrow, for example, has no snowfall record:

``` r

noaa_coverage("UKM00003772", datatypes = c("TMAX", "TMIN", "PRCP", "SNOW"))
#>       station element first_year last_year years
#> 1 UKM00003772    PRCP       1949      2025    77
#> 2 UKM00003772    TMAX       1973      2025    53
#> 3 UKM00003772    TMIN       1973      2025    53
```

## A reusable helper

Putting the pieces together, this function returns the nearest station
that is still recording a variable, with its record length:

``` r

nearest_active <- function(lat, lon, variable = "TMAX", radius_km = 50) {
  near <- noaa_nearby(lat, lon, radius_km = radius_km, datatypes = variable,
                      active_since = as.integer(format(Sys.Date(), "%Y")) - 1)
  if (!nrow(near)) return(NULL)
  best <- near[1, c("station", "name", "distance_km")]
  cbind(best, noaa_coverage(best$station, datatypes = variable)[, -1])
}

rbind(
  nearest_active(52.52, 13.40),    # Berlin
  nearest_active(-1.29, 36.82),    # Nairobi
  nearest_active(19.43, -99.13)    # Mexico City
)
#>       station              name distance_km element first_year last_year years
#> 1 GME00111445  BERLIN-TEMPELHOF    5.754838    TMAX       1931      2026    96
#> 2 KEM00063741 NAIROBI/DAGORETTI    7.860701    TMAX       1984      2025    42
#> 3 MXM00076680       MEXICO CITY    6.482406    TMAX       1975      2026    52
```

The result’s `station` column goes straight into
[`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md),
[`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md)
or
[`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md).

## Well-known stations

Long, continuous records that make good starting points:

| Station       | Location                |
|---------------|-------------------------|
| `USW00094728` | New York (Central Park) |
| `USW00023174` | Los Angeles (LAX)       |
| `USW00094846` | Chicago (O’Hare)        |
| `USW00014739` | Boston (Logan)          |
| `UKM00003772` | London (Heathrow)       |
| `FRM00007156` | Paris (Montsouris)      |
| `GME00111445` | Berlin (Tempelhof)      |
| `JA000047662` | Tokyo                   |
| `ASN00066037` | Sydney (Airport)        |

Coverage varies even among these. US stations are current to within a
few days; some others lag by a year or more, which
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
will show before you request data that is not there.

Chart styling is hidden from this page to keep it readable. The full
source is [on
GitHub](https://github.com/charlescoverdale/readnoaa/blob/main/vignettes/finding-stations.Rmd.orig).
