# readnoaa

[![R-CMD-check](https://github.com/charlescoverdale/readnoaa/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/charlescoverdale/readnoaa/actions/workflows/R-CMD-check.yaml)
[![test-coverage](https://github.com/charlescoverdale/readnoaa/actions/workflows/test-coverage.yaml/badge.svg)](https://github.com/charlescoverdale/readnoaa/actions/workflows/test-coverage.yaml)
[![CRAN
status](https://www.r-pkg.org/badges/version/readnoaa)](https://CRAN.R-project.org/package=readnoaa)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/readnoaa)](https://CRAN.R-project.org/package=readnoaa)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/readnoaa)](https://CRAN.R-project.org/package=readnoaa)
[![Project Status:
Active](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

**readnoaa** provides clean, tidy access to climate and weather data
from [NOAA](https://www.noaa.gov/) (the National Oceanic and Atmospheric
Administration) directly from R. No API key required.

## What is NOAA?

The National Oceanic and Atmospheric Administration is a US federal
agency responsible for monitoring weather, oceans, and the atmosphere.
Its [National Centers for Environmental Information
(NCEI)](https://www.ncei.noaa.gov/) is the world’s largest archive of
weather and climate data, hosting observations from over 100,000
stations across 180 countries, with some records stretching back to the
1700s.

NCEI maintains the [Data Service
API](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation),
which provides free, open access to this archive. Unlike many government
data APIs, it requires no API key: you can start pulling data
immediately.

## Types of data

NOAA’s archive covers a wide range of weather and climate variables.
Daily observations include maximum and minimum temperature,
precipitation, snowfall, snow depth, and wind speed. Monthly and annual
summaries aggregate these into averages and totals. The data spans
land-based weather stations, marine buoys, and airport observation sites
worldwide.

Beyond current observations, NOAA publishes 30-year climate normals:
statistical baselines calculated from the 1991-2020 period that
represent typical weather for a given location. These are widely used in
agriculture, energy, construction, and climate research to understand
how current conditions compare to long-term averages. The archive also
includes hourly observations, precipitation data, and local
climatological records for more specialised use cases.

## Why readnoaa?

readnoaa targets NOAA’s current [NCEI Data Service
API](https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation),
which needs no API key, together with the GHCN-Daily station and element
inventories. It focuses on station-based daily, monthly and annual
summaries and the 1991-2020 climate normals, and on finding stations by
location, name and the variables they actually record.

Related packages cover neighbouring ground:

| Package | Source | Main focus |
|----|----|----|
| [rnoaa](https://github.com/ropensci/rnoaa) | Several NOAA APIs, including Climate Data Online v2 | Archived on CRAN in February 2024; readnoaa covers its GHCN-Daily and normals use cases |
| [GSODR](https://docs.ropensci.org/GSODR/) | Global Surface Summary of the Day | Cleaned GSOD daily data; NCEI retired GSOD in August 2025 |
| [worldmet](https://openair-project.github.io/worldmet/) | Integrated Surface Database and GHCN | Hourly surface meteorology, designed to pair with openair |
| [noaa](https://cran.r-project.org/package=noaa) | Climate Data Online v2 (token required) | Several CDO endpoints through one interface |

Choose readnoaa when you want GHCN-Daily summaries or climate normals
without an API key, with station discovery and a local cache built in.

## Installation

``` r

install.packages("readnoaa")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/readnoaa")
```

## Quick start

### Daily temperature for Central Park, NYC

``` r

library(readnoaa)

df <- noaa_daily("USW00094728", "2024-01-01", "2024-01-31",
                 datatypes = c("TMAX", "TMIN"))
head(df, 4)
#>      station                        name       date tmax tmin
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  8.3  1.7
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  5.6 -1.6
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  6.1  1.1
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  7.2 -2.1
```

### Find stations near London

``` r

near <- noaa_nearby(51.5, -0.1, radius_km = 40)
near[, c("station", "name", "latitude", "longitude", "distance_km")]
#>      station      name latitude longitude distance_km
#>  UKE00105915 HAMPSTEAD  51.5608    0.1789    20.44295
#>  UKM00003772  HEATHROW  51.4780   -0.4610    25.11402
#>  UKE00107650  HEATHROW  51.4789    0.4489    38.07617
```

Not every station in the list is still reporting. Add `datatypes` and
`active_since` to keep only those that currently record the variable you
need:

``` r

near <- noaa_nearby(51.5, -0.1, radius_km = 40,
                    datatypes = "TMAX", active_since = 2025)
near[, c("station", "name", "latitude", "longitude", "distance_km")]
#>      station     name latitude longitude distance_km
#>  UKM00003772 HEATHROW  51.4780   -0.4610    25.11402
#>  UKE00107650 HEATHROW  51.4789    0.4489    38.07617
```

GHCN-Daily lists some stations from the European Climate Assessment (IDs
beginning `UKE`) with the longitude sign reversed. Hampstead
(`UKE00105915`) and the second Heathrow entry (`UKE00107650`) are west
of Greenwich, not east of it as their metadata say, so their distances
are computed from coordinates that are wrong at source. The `UKM`
Heathrow entry is correct.

### Monthly precipitation summary

``` r

df <- noaa_monthly("USW00094728", "2024-01", "2024-12", datatypes = "PRCP")
head(df, 3)
#>      station                        name       date  prcp
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01 134.1
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-02-01  52.1
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-03-01 230.3
```

### Climate normals

``` r

nrm <- noaa_normals("USW00094728", "monthly",
                    datatypes = c("MLY-TAVG-NORMAL", "MLY-PRCP-NORMAL"))
# Normals are published in US customary units: inches and Fahrenheit
head(nrm[, c("station", "month", "mly_prcp_normal", "mly_tavg_normal")], 3)
#>      station month mly_prcp_normal mly_tavg_normal
#>  USW00094728     1            3.64            33.7
#>  USW00094728     2            3.19            35.9
#>  USW00094728     3            4.29            42.8
```

Normals carry a climatological pseudo-date rather than a calendar date
(`"01"` for a month, `"01-31"` for a day of the year), so integer
`month`, `day`, and `hour` columns are added alongside for filtering and
joining. Four periods are available: `"monthly"`, `"daily"`, `"hourly"`,
and `"annual"`. The daily and hourly periods accept `start_date` and
`end_date` to narrow the window.

The NCEI normals datasets are published in US customary units
(Fahrenheit and inches), and unlike the observational functions
[`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md)
has no metric option: asked for metric units, the API converts some
variables and not others (monthly average temperature stays in
Fahrenheit) and turns temperature ranges negative, so the package always
requests the published units.

### Multiple stations in one call

``` r

df <- noaa_monthly(c("USW00094728", "USW00023174", "USW00094846"),
                   "2024-01", "2024-03", datatypes = "PRCP")
head(df, 4)
#>      station                                     name       date  prcp
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-01-01  49.6
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-02-01 254.7
#>  USW00023174 LOS ANGELES INTERNATIONAL AIRPORT, CA US 2024-03-01  83.5
#>  USW00094728              NY CITY CENTRAL PARK, NY US 2024-01-01 134.1
```

### Annual temperature trends

``` r

df <- noaa_annual("USW00094728", "2020-01-01", "2024-01-01",
                  datatypes = "TAVG")
head(df, 3)
#>      station                        name       date tavg
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2020-01-01 14.1
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2021-01-01 13.8
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2022-01-01 13.5
```

### Tides and water levels

``` r

# High and low tides at Fort Pulaski, Georgia, in local time
noaa_tides("8670870", "2027-01-01", "2027-01-02", tz = "America/New_York")
#>   station            datetime prediction type
#> 1 8670870 2026-12-31 20:27:00      0.051    L
#> 2 8670870 2027-01-01 02:53:00      2.052    H
#> 3 8670870 2027-01-01 09:16:00      0.185    L
#> 4 8670870 2027-01-01 15:00:00      1.835    H
#> ...

# Hourly observed water level at San Francisco
noaa_water_level("9414290", "2025-01-01", "2025-01-31")

# Hourly water temperature at Valdez, Alaska
noaa_water_temperature("9454240", "2025-08-01", "2025-08-31")
#>   station            datetime water_temperature x n r
#> 1 9454240 2025-08-01 00:00:00              13.4 0 0 0
#> 2 9454240 2025-08-01 01:00:00              13.4 0 0 0
#> ...
```

Tide stations use their own seven-digit IDs: find them with
[`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md)
(water temperature sensors with `type = "watertemp"`). See the “Tides
and water levels” vignette.

### Hourly data with the generic fetcher

[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
reaches any NCEI dataset, including those without a dedicated function.
Note that the hourly datasets use ISD station identifiers rather than
the GHCN-Daily identifiers used elsewhere, and their `date` column is a
`POSIXct` timestamp in UTC. The exception is
`local-climatological-data`, whose times are the station’s local
standard time.

``` r

df <- noaa_get("global-hourly", station = "72505394728",
               start_date = "2024-07-01", end_date = "2024-07-01",
               datatypes = c("TMP", "WND"))
df[1:3, c("station", "date", "tmp", "wnd")]
#>      station                date     tmp            wnd
#>  72505394728 2024-07-01 00:04:00 +0228,5 999,9,C,0000,5
#>  72505394728 2024-07-01 00:41:00 +0228,5 999,9,C,0000,5
#>  72505394728 2024-07-01 00:49:00 +0230,5 999,9,V,0015,5
```

## Finding stations

Every NOAA data request needs a station ID. There are three ways to work
with them.

**1. Search by location** using
[`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md):

``` r

syd <- noaa_nearby(-33.87, 151.21, radius_km = 30,
                   datatypes = "TMAX", active_since = 2025)
syd[, c("station", "name", "wmo_id", "distance_km")]
#>      station                           name wmo_id distance_km
#>  ASN00066196 SYDNEY HARBOUR (WEDDING CAKE W  95766    5.859814
#>  ASN00066037             SYDNEY AIRPORT AMO  94767    9.162697
#>  ASN00066194      CANTERBURY RACECOURSE AWS  94766    9.760497
#>  ASN00066124 PARRAMATTA NORTH (MASONS DRIVE  94764   19.748268
#>  ASN00066059               TERREY HILLS AWS  94759   19.976242
#>  ASN00066137          BANKSTOWN AIRPORT AWS  94765   21.319963
```

**2. Search by name or bounding box** using
[`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md):

``` r

noaa_stations(text = "Heathrow")[, c("station", "name", "latitude", "longitude", "wmo_id")]
#>      station     name latitude longitude wmo_id
#>  UKE00107650 HEATHROW  51.4789    0.4489   <NA>
#>  UKM00003772 HEATHROW  51.4780   -0.4610  03772

# Search by bounding box (south, west, north, east)
noaa_stations(bbox = c(35, -120, 40, -115))
```

Text is matched literally, so punctuation in a station name is safe.
Pass `regex = TRUE` if you want a regular expression instead.

**3. Check what a station records** using
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md):

``` r

noaa_coverage("USW00094728", datatypes = c("TMAX", "TMIN", "PRCP", "SNOW"))
#>      station element first_year last_year years
#>  USW00094728    PRCP       1869      2026   158
#>  USW00094728    SNOW       1869      2026   158
#>  USW00094728    TMAX       1869      2026   158
#>  USW00094728    TMIN       1869      2026   158
```

### How current is the data?

This is the question worth asking before any analysis. NCEI publishes US
station data with a lag of only a few days, but coverage elsewhere
varies enormously: some international stations lag by months, and others
remain in the station list years after they stopped reporting. Sydney
Observatory Hill (`ASN00066062`), for example, is still listed but its
record ends in 2020.

[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
reads NOAA’s own element inventory and gives you the first and last year
for every variable a station records, so you can check before requesting
a window the station never covered.

### Common station IDs

| Station       | Location                          |
|---------------|-----------------------------------|
| `USW00094728` | New York City (Central Park)      |
| `USW00023174` | Los Angeles International Airport |
| `USW00094846` | Chicago O’Hare                    |
| `USW00014739` | Boston Logan                      |
| `UKM00003772` | London Heathrow                   |
| `ASN00066037` | Sydney Airport                    |
| `JA000047662` | Tokyo                             |
| `GME00111445` | Berlin-Tempelhof                  |
| `FRM00007156` | Paris-Montsouris                  |

## Common variables

| Variable | Code | Unit (metric) | Function |
|----|----|----|----|
| Maximum temperature | `TMAX` | °C | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| Minimum temperature | `TMIN` | °C | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| Precipitation | `PRCP` | mm | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md), [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) |
| Snowfall | `SNOW` | mm | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| Snow depth | `SNWD` | mm | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| Average temperature | `TAVG` | °C | [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md), [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) |
| Wind speed | `AWND` | m/s | [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) |
| Normal temperature | `MLY-TAVG-NORMAL` | °F | [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md) |
| Normal precipitation | `MLY-PRCP-NORMAL` | inches | [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md) |

[`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md)
reports what a particular station records, drawn from NOAA’s element
inventory (or, for datasets other than `daily-summaries`, from the
station’s own data) rather than the dataset schema. Supply a date window
to see only what it still records:

``` r

noaa_datatypes("daily-summaries", "USW00094728")
#>  [1] "ACMH" "ACSH" "ADPT" "ASLP" "ASTP" "AWBT" "AWND" "DAEV" "DASF" "DAWM"
#> [11] "EVAP" "FMTM" "MDEV" "MDSF" "MDWM" "PGTM" "PRCP" "PSUN" "RHAV" "RHMN"
#> [21] "RHMX" "SNOW" "SNWD" "TAVG" "TMAX" "TMIN" "TOBS" "TSUN" "WDF1" "WDF2"
#> [31] "WDF5" "WDFG" "WDFM" "WDMV" "WESD" "WSF1" "WSF2" "WSF5" "WSFG" "WSFM"
#> [41] "WT01" "WT02" "WT03" "WT04" "WT05" "WT06" "WT07" "WT08" "WT09" "WT11"
#> [51] "WT13" "WT14" "WT15" "WT16" "WT17" "WT18" "WT19" "WT21" "WT22"

noaa_datatypes("daily-summaries", "USW00094728", start_date = "2025-01-01")
#>  [1] "AWND" "PGTM" "PRCP" "SNOW" "SNWD" "TMAX" "TMIN" "WDF2" "WDF5" "WSF2"
#> [11] "WSF5" "WT01" "WT02" "WT03" "WT04" "WT06" "WT08" "WT09"
```

By default, a request that does not name `datatypes` drops columns that
hold no data at all, because an unfiltered `daily-summaries` request
returns the whole GHCN-Daily element set as columns and few stations
report more than a handful. Pass `drop_empty = FALSE` to keep them.

## Data quality flags

NCEI applies automated quality control checks to all observations,
flagging approximately 0.3% of values. You can include these flags by
setting `include_flags = TRUE`:

``` r

noaa_daily("USW00094728", "2024-01-01", "2024-01-05",
           datatypes = "TMAX", include_flags = TRUE)
#>      station                        name       date tmax tmax_attributes
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-01  8.3             ,,W
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-02  5.6             ,,W
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-03  6.1             ,,W
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-04  7.2             ,,W
#>  USW00094728 NY CITY CENTRAL PARK, NY US 2024-01-05  2.8             ,,W
```

This adds attribute columns alongside each data column containing
measurement and quality flag codes. Flags are useful for filtering
suspect observations in research workflows.

To include station coordinates (latitude, longitude, elevation) with
each observation, use `include_location = TRUE`.

## Functions

| Function | Description |
|----|----|
| [`noaa_daily()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_daily.md) | Daily weather observations |
| [`noaa_monthly()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_monthly.md) | Monthly summaries |
| [`noaa_annual()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_annual.md) | Annual summaries |
| [`noaa_normals()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_normals.md) | 30-year climate normals (1991-2020) |
| [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md) | Generic fetcher for any NCEI dataset |
| [`noaa_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_stations.md) | Search for stations by bounding box or text |
| [`noaa_nearby()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_nearby.md) | Find stations near a point |
| [`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md) | Which elements a station records, and for which years |
| [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md) | Curated table of common datasets |
| [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md) | Data types a station records |
| [`noaa_tides()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tides.md) | Tide predictions: high/low, hourly or six-minute |
| [`noaa_water_level()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_level.md) | Observed water level from tide gauges |
| [`noaa_water_temperature()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_water_temperature.md) | Water temperature from coastal sensors |
| [`noaa_tide_stations()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_tide_stations.md) | Find tide and water-level stations |
| [`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md) | Inspect the local cache |
| [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md) | Clear the local cache |

## Caching

Data is cached locally in `tools::R_user_dir("readnoaa", "cache")` on
first download, and the location can be changed with
`options(readnoaa.cache_dir = ...)`.

Progress messages can be silenced with `options(readnoaa.quiet = TRUE)`.
Warnings and errors still show.

Cached responses expire, which matters because NCEI publishes recent
observations with a lag and continues to revise them. A request whose
window reaches into the last five weeks is treated as provisional and
expires after a day; older windows are treated as settled and expire
after 30 days. Both thresholds are configurable through
`readnoaa.cache_days_recent` and `readnoaa.cache_days`.

Any single call can bypass the cache with `refresh = TRUE`, or skip it
entirely with `cache = FALSE`.
[`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md)
lists what is currently stored along with its age, and
[`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
deletes it (only files readnoaa wrote; anything else in the folder is
left alone).

Responses that contain no observations are never cached, so a request
made while NCEI is still publishing a window will not freeze that gap in
place.

## Data sources

Daily observations come from the [Global Historical Climatology
Network - Daily
(GHCN-Daily)](https://www.ncei.noaa.gov/products/land-based-station/global-historical-climatology-network-daily),
which integrates data from over 100,000 stations across 180 countries.
Monthly and annual summaries are derived from the Global Summary of the
Month and Year datasets. Climate normals follow the WMO guidelines
(WMO-No. 1203, *Guidelines on the Calculation of Climate Normals*) for
calculating 30-year averages.

Station discovery uses the GHCN-Daily station list, and
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
uses the GHCN-Daily element inventory. The inventory is around 36 MB, so
it is downloaded only when a coverage-aware function needs it, and
cached thereafter.

## Related packages

| Package | Description |
|----|----|
| [`climatekit`](https://github.com/charlescoverdale/climatekit) | Climate indices computed from weather data (frost days, degree days, SPI/SPEI drought, Huglin/Winkler, heat stress) |
| [`carbondata`](https://github.com/charlescoverdale/carbondata) | Carbon market data (EU/UK ETS, voluntary registries) |
| [`cer`](https://github.com/charlescoverdale/cer) | Clean Energy Regulator data (Australia) |

## Licence and limitations

NOAA data is produced by the US federal government and is in the public
domain. There are no restrictions on its use, redistribution, or
modification.

The NCEI Data Service API is free and requires no API key, but it does
enforce rate limits. This package automatically throttles requests and
retries on transient errors. Daily data requests spanning more than one
year are automatically split into yearly chunks to avoid API timeouts.

Station coverage varies: some stations have gaps, some record only a few
variables, and some stopped reporting years ago while remaining in the
station list. Use
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
to check before relying on a station. This package is not affiliated
with or endorsed by NOAA.

## Issues

Please report bugs or requests at
<https://github.com/charlescoverdale/readnoaa/issues>.

## Keywords

NOAA, weather data, climate data, NCEI, GHCN, temperature,
precipitation, meteorology, environmental data, API, R package
