# Inspect the readnoaa cache

Lists the cached responses currently on disk, with their size and age.
Useful for checking whether a result is being served from a stale copy.

## Usage

``` r
noaa_cache_info()
```

## Value

A data frame with columns `file`, `size_kb`, and `age_days`, returned
invisibly if the cache is empty.

## Details

Cached responses expire automatically. Requests whose window ends within
the last five weeks are treated as provisional and expire after one day,
because NCEI publishes recent observations with a lag and continues to
revise them. Older windows are treated as settled and expire after 30
days. Both thresholds are configurable through the options
`readnoaa.cache_days_recent` and `readnoaa.cache_days`, and any single
call can bypass the cache entirely with `refresh = TRUE`.

## See also

Other data access:
[`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md),
[`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md),
[`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md),
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = tempdir())
noaa_cache_info()
#>                                                                            file
#> 1                                        bslib-212b6d9daf40e18d5f9f1b3279be9899
#> 2                                                                       downlit
#> 3 global-summary-of-the-year_USW00094728_2020-01-01_2024-01-01_c4a5428276a4.csv
#>   size_kb age_days
#> 1     4.0        0
#> 2     4.0        0
#> 3     3.6        0
options(op)
# }
```
