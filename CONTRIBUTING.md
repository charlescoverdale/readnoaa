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
3.  Add or update tests in `tests/testthat/`. Tests run offline against
    the recorded responses in `tests/testthat/fixtures/`; see
    `tests/testthat/helper-mock.R`. Tests that need the live API should
    call `skip_on_cran()` and `skip_if_offline()`.
4.  Document changes with roxygen2 and run `devtools::document()`.
5.  Run `devtools::check()` and make sure it is clean.
6.  Add a bullet to `NEWS.md` under the development version.
7.  Open a pull request describing the change and why it is needed.

## Code style

Follow the [tidyverse style guide](https://style.tidyverse.org).
Exported functions use the `noaa_` prefix.

## Code of conduct

Please be respectful and constructive in all interactions.
