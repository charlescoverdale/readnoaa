# Clear the readnoaa cache

Deletes the data files readnoaa has cached. The next call to any data
function will download again. Anything else in the cache folder is left
alone.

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
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
noaa_clear_cache()
#> ✔ Cache cleared (1 file).
options(op)
# }
```
