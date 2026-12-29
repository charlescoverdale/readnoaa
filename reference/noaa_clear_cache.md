# Delete the saved copies of NOAA data

Every download is saved in `tools::R_user_dir("readnoaa", "cache")`, or
in the folder set with `options(readnoaa.cache_dir = )`. Only files that
readnoaa saved are deleted. Anything else in the folder is left alone.

## Usage

``` r
noaa_clear_cache()
```

## Value

The number of files deleted, invisibly.

## See also

[readnoaa-package](https://charlescoverdale.github.io/readnoaa/reference/readnoaa-package.md)
for how long copies are used.

## Examples

``` r
op <- options(readnoaa.cache_dir = file.path(tempdir(), "readnoaa"))
noaa_clear_cache()
#> Deleted 1 saved file from /tmp/RtmpFDEilN/readnoaa.
options(op)
```
