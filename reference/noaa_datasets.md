# Common datasets

The datasets that
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)
is most often used for. The list comes with the package, so nothing is
downloaded.

## Usage

``` r
noaa_datasets()
```

## Value

A data frame with one row for each dataset:

- dataset:

  The name to use in
  [`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md).

- description:

  What it holds.

- frequency:

  How often.

- requires:

  What NOAA needs besides a station: `"dates"`, or `"bbox"` for an area
  in place of a station.

## See also

Other datasets:
[`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md)

## Examples

``` r
noaa_datasets()
#>                             dataset
#> 1                   daily-summaries
#> 2       global-summary-of-the-month
#> 3        global-summary-of-the-year
#> 4           normals-daily-1991-2020
#> 5         normals-monthly-1991-2020
#> 6  normals-annualseasonal-1991-2020
#> 7          normals-hourly-1991-2020
#> 8                     global-hourly
#> 9         global-summary-of-the-day
#> 10                    global-marine
#> 11        local-climatological-data
#> 12        coop-hourly-precipitation
#>                                                                             description
#> 1                             Daily weather observations (TMAX, TMIN, PRCP, SNOW, etc.)
#> 2                                                          Monthly aggregated summaries
#> 3                                                           Annual aggregated summaries
#> 4                                             30-year daily climate normals (1991-2020)
#> 5                                           30-year monthly climate normals (1991-2020)
#> 6                               30-year annual and seasonal climate normals (1991-2020)
#> 7                                            30-year hourly climate normals (1991-2020)
#> 8                                  Hourly weather observations (ISD), up to August 2025
#> 9                        Daily summary of global observations (GSOD), up to August 2025
#> 10                                                          Marine surface observations
#> 11 Local climatological data (hourly, daily, monthly), in local time, up to August 2025
#> 12                                            Cooperative observer hourly precipitation
#>               frequency requires
#> 1                 Daily    dates
#> 2               Monthly    dates
#> 3                Annual    dates
#> 4                 Daily    dates
#> 5               Monthly         
#> 6                Annual         
#> 7                Hourly    dates
#> 8                Hourly    dates
#> 9                 Daily    dates
#> 10             Variable     bbox
#> 11 Hourly/Daily/Monthly    dates
#> 12               Hourly    dates
```
