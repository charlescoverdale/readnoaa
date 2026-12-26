# Deprecated functions in readnoaa

These functions were renamed in readnoaa 0.3.0 so that every export
carries the `noaa_` prefix and no longer clashes with functions of the
same name in other packages. The old names still work but warn, and will
be removed in a future release.

## Usage

``` r
cache_info()

clear_cache()

list_datasets()

list_datatypes(...)
```

## Arguments

- ...:

  Arguments passed to the replacement function.

## Value

The value of the replacement function.

## Details

- `cache_info()` is now
  [`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md).

- `clear_cache()` is now
  [`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md).

- `list_datasets()` is now
  [`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md).

- `list_datatypes()` is now
  [`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md).

## Examples

``` r
# Use the new names instead:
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
#>                                                          description
#> 1          Daily weather observations (TMAX, TMIN, PRCP, SNOW, etc.)
#> 2                                       Monthly aggregated summaries
#> 3                                        Annual aggregated summaries
#> 4                          30-year daily climate normals (1991-2020)
#> 5                        30-year monthly climate normals (1991-2020)
#> 6            30-year annual and seasonal climate normals (1991-2020)
#> 7                         30-year hourly climate normals (1991-2020)
#> 8                                  Hourly weather observations (ISD)
#> 9                        Daily summary of global observations (GSOD)
#> 10                                       Marine surface observations
#> 11 Local climatological data (hourly, daily, monthly), in local time
#> 12                         Cooperative observer hourly precipitation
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
