# Scope: NOAA CO-OPS tides and water levels in readnoaa

Drafted 2026-12-13. Target release: readnoaa 0.3.0.

## Why

Two independent users load readnoaa and then call the CO-OPS API another way because readnoaa does not cover it:

- Dean Hardy (Assistant Professor, University of South Carolina), `deanhardy/sapelo`, `scripts/flood_patrol.R`: high/low tide predictions to flag spring tides on Sapelo Island. Hand-rolls httr2 calls.
- UC Davis ECS289 student, `amritanand-sudheer/SF_Bay_Tides_LSTM`: hourly observed water level for San Francisco Bay to train an LSTM. Falls back to `noaaoceans`.

(The Washington College Watershed Innovation Lab script loads readnoaa for weather, not tides.)

The alternatives are poor: `rnoaa` (which had `coops_search()`) was archived from CRAN on 2024-02-24, and `noaaoceans` was last released in April 2021. No maintained CRAN package wraps CO-OPS.

## API facts (verified live 2026-12-13)

- Data: `https://api.tidesandcurrents.noaa.gov/api/prod/datagetter`, no key. Params: `station`, `product`, `begin_date`/`end_date` (YYYYMMDD), `datum`, `units`, `time_zone`, `interval`, `format`, `application`.
- Station metadata: `https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json?type=waterlevels` (303 stations) or `type=tidepredictions` (3,502). Each record carries lat/lon, state, timezone, datums and other details.
- Range limits per request: 6-minute `water_level` 31 days; `hourly_height` 365 days; `monthly_mean` 10+ years work. Exceeding the limit returns an error, not a truncated result, so the client must chunk.
- Errors: HTTP 400 with a JSON `{"error":{"message":...}}` body for a bad station. A product the station does not offer returns `Error: No data was found...` as the CSV body. Both must become `cli_abort()`s that carry NOAA's message.
- Water level columns: `Date Time, Water Level, Sigma, O or I, F, R, L, Quality` (`Quality` is `v` verified or `p` preliminary). Predictions with `interval=hilo` add a `type` H/L column.
- Meteorological products (`air_temperature`, `wind`, `water_temperature`, `air_pressure`) use the same endpoint, but coverage varies by station.

## Proposed exports (3)

| Function | Purpose |
|---|---|
| `noaa_tide_stations(state = NULL, type = c("waterlevels", "tidepredictions"), text = NULL)` | Station list from the metadata API, cached 30 days, with fixed-string search like `noaa_stations()` |
| `noaa_tides(station, start, end, interval = c("6", "h", "hilo"), datum = "MLLW", units = "metric", tz = c("gmt", "lst_ldt", "lst"))` | Tide predictions |
| `noaa_water_level(station, start, end, interval = c("6", "h", "monthly"), datum = "MLLW", units = "metric", tz = "gmt")` | Observed water level mapped to `water_level` / `hourly_height` / `monthly_mean`, with `quality` and the flag columns kept |

Each returns a data.frame with a `POSIXct` `datetime` in the requested zone, numeric `value`, a `station` column, and `datum`/`units` attributes. Requests longer than the product limit are split into chunks and bound together, with a cli progress bar above about 12 chunks.

Out of scope for 0.3.0: currents, meteorological products, harmonic constituents, datums tables, and the NOAA high-tide flooding outlook. Add met products later if anyone asks.

## Implementation notes

- New `R/coops.R`, with `coops_request()` reusing `noaa_request()` for timeouts and user agent, and adding `application=readnoaa`.
- Cache: reuse `noaa_cache_dir()`/the TTL logic. Predictions never change, so cache them indefinitely. Preliminary observations become verified within weeks, so observed water levels use the 30-day TTL, and data under 60 days old is never cached.
- Station IDs are 7-digit character strings. Read every column as character first (the GHCN leading-zero lesson).
- `datum` validated against the station's datums when the metadata is cached. Not all stations support `MLLW`, and `STND`/`NAVD` vary.
- Bounding-box search (`noaa_tide_nearby(lat, lon, radius_km)`) can come almost free from the metadata lat/lon. Include it if cheap.

## Tests and docs

- Offline: fixtures for each product's CSV/JSON, the two error shapes, chunk boundaries (31/365 days, leap years), and the DST transition when `tz = "lst_ldt"`.
- Live (skip on CRAN): Charleston `8665530`, San Francisco `9414290`, Sapelo Island area `8670870`.
- Vignette section: "Tides and water levels". Use the spring-tide example, which mirrors the Sapelo use case.
- Add the new exports to `_pkgdown.yml` (CI fails otherwise) and to llms.txt / llms-full.txt and the four package listings.

## Effort

About a day of build plus a day of testing and docs. No new dependencies.

## After release

Tell the two users with a short note or issue on each repo: their code becomes a single call, which would turn both into confirmed users.
