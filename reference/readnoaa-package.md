# readnoaa: Download Weather, Climate and Tide Data from 'NOAA'

Downloads daily, monthly and annual weather, and the 1991 to 2020
climate normals, from the 'National Oceanic and Atmospheric
Administration' ('NOAA') as data frames that are ready to use. Finds the
weather stations near a place and shows what each has measured, and for
which years. Also downloads tide predictions, measured water levels and
water temperatures. No key is needed. Data come from the Data Service of
the 'National Centers for Environmental Information'
<https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation>
and from the 'Center for Operational Oceanographic Products and
Services' <https://api.tidesandcurrents.noaa.gov/api/prod/>. The package
is not endorsed by 'NOAA'.

## Saved copies

Every download is saved, so asking again is quick and does not bother
NOAA. If NOAA's website is down, an old copy is used and a warning gives
its date. A copy is used for:

- 30 days for weather data and lists of stations, or for one day if the
  data end in the last 35 days, which NOAA may still be adding to.

- 30 days for measured water levels and temperatures. Those of the last
  60 days are always downloaded again, because NOAA has not checked them
  yet.

- For ever for tide predictions, which do not change.

`refresh = TRUE` downloads again, `cache = FALSE` saves nothing, and
[`noaa_clear_cache()`](https://charlescoverdale.github.io/readnoaa/reference/noaa_clear_cache.md)
deletes every copy.

## Options

Set these with [`options()`](https://rdrr.io/r/base/options.html):

- `readnoaa.cache_dir`: the folder for saved copies. The default is
  `tools::R_user_dir("readnoaa", "cache")`.

- `readnoaa.cache_days`: use `7`, say, in place of the 30 days above.

- `readnoaa.cache_days_recent`: the same for the one day above.

- `readnoaa.quiet`: `TRUE` for no messages. Warnings and errors still
  show.

## See also

Useful links:

- <https://charlescoverdale.github.io/readnoaa/>

- <https://github.com/charlescoverdale/readnoaa>

- Report bugs at <https://github.com/charlescoverdale/readnoaa/issues>

## Author

**Maintainer**: Charles Coverdale <charlesfcoverdale@gmail.com>
([ORCID](https://orcid.org/0009-0005-0405-6153)) \[copyright holder\]

Authors:

- Charles Coverdale <charlesfcoverdale@gmail.com>
  ([ORCID](https://orcid.org/0009-0005-0405-6153)) \[copyright holder\]
