# Clear the readnoaa cache

Deletes all locally cached NOAA data files. The next call to any data
function will re-download from the NCEI API.

## Usage

``` r
noaa_clear_cache()
```

## Value

Invisible `NULL`.

## See also

[`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md)
to inspect the cache before clearing it.

Other data access:
[`noaa_cache_info()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_cache_info.md),
[`noaa_datasets()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datasets.md),
[`noaa_datatypes()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_datatypes.md),
[`noaa_get()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_get.md)

## Examples

``` r
# \donttest{
op <- options(readnoaa.cache_dir = tempdir())
noaa_clear_cache()
#> ✔ Cache cleared.
options(op)
# }
```
