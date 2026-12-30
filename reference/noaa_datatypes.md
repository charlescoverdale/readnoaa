# What a station measures

The codes of the variables that a station has in one dataset, to use as
`datatypes`.

## Usage

``` r
noaa_datatypes(
  dataset,
  station,
  start_date = NULL,
  end_date = NULL,
  cache = TRUE
)
```

## Source

For daily data, NOAA's
[inventory](https://www.ncei.noaa.gov/pub/data/ghcn/daily/ghcnd-inventory.txt).

## Arguments

- dataset:

  Name of the dataset, such as `"daily-summaries"`. See
  [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md).

- station:

  One station ID.

- start_date, end_date:

  Only list variables measured in this period.

- cache:

  If `TRUE` (the default), save each download and use it again. See
  [readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
  for how long.

## Value

Codes in alphabetical order. If nothing is found, there are none, and a
warning says so.

## Details

For `daily-summaries` the codes come from NOAA's inventory, a file of 36
MB that is downloaded the first time. Many stations stopped measuring
some things long ago: give `start_date` to leave those out.
[`noaa_coverage()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_coverage.md)
shows the years.

For other datasets, a sample of the station's data is downloaded and the
columns with data in them are listed. The sample is the whole record for
the monthly and annual summaries, and otherwise the 31 days up to
`end_date`. Without one, they are the 31 days up to ten days ago, or up
to 20 August 2025 for the datasets that ended that month. Monthly, daily
and hourly normals describe one year with no date, so for them it is the
whole year, or the part of it up to `end_date`.

## See also

Other datasets:
[`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
try(noaa_datatypes("global-summary-of-the-month", "USW00094728"))
#> Downloading global-summary-of-the-month (1750-01-01 to 2026-12-20) from NOAA.
#>  [1] "ADPT" "ASLP" "ASTP" "AWBT" "AWND" "CDSD" "CLDD" "DP01" "DP10" "DP1X"
#> [11] "DSND" "DSNW" "DT00" "DT32" "DX32" "DX70" "DX90" "DYFG" "DYHF" "DYNT"
#> [21] "DYSD" "DYSN" "DYTS" "DYXP" "DYXT" "EMNT" "EMSD" "EMSN" "EMXP" "EMXT"
#> [31] "EVAP" "HDSD" "HTDD" "PRCP" "PSUN" "RHAV" "RHMN" "RHMX" "SNOW" "TAVG"
#> [41] "TMAX" "TMIN" "TSUN" "WDF1" "WDF2" "WDF5" "WDFG" "WDFM" "WDMV" "WSF1"
#> [51] "WSF2" "WSF5" "WSFG" "WSFM"
options(op)
# }
```
