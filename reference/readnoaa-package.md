# readnoaa: Access 'NOAA' Climate and Weather Data

Provides clean, tidy access to climate and weather data from the
'National Oceanic and Atmospheric Administration' ('NOAA') via the
'National Centers for Environmental Information' ('NCEI') Data Service
API
<https://www.ncei.noaa.gov/support/access-data-service-api-user-documentation>.
Covers daily weather observations, monthly and annual summaries, and
30-year climate normals from over 100,000 stations across 180 countries,
plus tide predictions, observed water levels and water temperature from
the 'NOAA' 'CO-OPS' API
<https://api.tidesandcurrents.noaa.gov/api/prod/>. No API key is
required. Dedicated functions handle the most common datasets, while a
generic fetcher provides access to all 'NCEI' datasets. Station
discovery functions help users find stations by location or name. Data
is downloaded on first use and cached locally for subsequent calls. This
package is not endorsed or certified by 'NOAA'.

## Package options

readnoaa reads these options, set with
[`options()`](https://rdrr.io/r/base/options.html):

- `readnoaa.quiet`: `TRUE` suppresses progress and status messages.
  Warnings and errors are still shown. Defaults to `FALSE`.

- `readnoaa.cache_dir`: the directory used for the local cache. Defaults
  to `tools::R_user_dir("readnoaa", "cache")`.

- `readnoaa.cache_days`: how many days a cached response is reused
  (default 30).

- `readnoaa.cache_days_recent`: the same for requests ending within the
  last 35 days, which NCEI may still be filling in (default 1).

- `readnoaa.timeout`: a hard limit, in seconds, on each request. By
  default a request is abandoned only if the connection takes over 20
  seconds to open or the transfer stalls for 60 seconds.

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
