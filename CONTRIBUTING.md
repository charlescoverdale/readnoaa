# Contributing to readnoaa

Thanks for your interest in improving readnoaa.

## Reporting a problem

Open an [issue](https://github.com/charlescoverdale/readnoaa/issues)
with a minimal reproducible example (the
[reprex](https://reprex.tidyverse.org) package helps). Include the
station ID, dataset and date range, and the output of
[`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html). If NCEI
returned an error, paste the full message.

## Proposing a change

1.  Open an issue first for anything beyond a small fix, so we can agree
    on the approach.
2.  Fork the repository and create a branch from `main`.
3.  Add or update tests in `tests/testthat/`. They use no internet:
    requests are answered with the short extracts of NOAA’s replies in
    `tests/testthat/fixtures/`, as `tests/testthat/helper.R` explains.
    Tests of NOAA’s websites themselves go in `test-live.R`. They run
    every week on GitHub, and on your computer if you set
    `LIVE_CHECKS=true`.
4.  Document changes with roxygen2 and run `devtools::document()`.
5.  Run `devtools::check()` and make sure it is clean.
6.  Add a bullet to `NEWS.md` under the development version.
7.  Open a pull request describing the change and why it is needed.

## Code style

Follow the [tidyverse style guide](https://style.tidyverse.org).
Exported functions use the `noaa_` prefix.

## Code of conduct

Please be respectful and constructive in all interactions.
