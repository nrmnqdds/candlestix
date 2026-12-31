# Changelog

## [1.0.2](https://github.com/nrmnqdds/candlestix/compare/v1.0.1...v1.0.2) (2026-12-31)


### Bug Fixes

* **build:** synchronize release versions and automate Windows releases ([a266fcc](https://github.com/nrmnqdds/candlestix/commit/a266fcc6bb27a6865b1f41c9cdd209626f2f2bf8))
* keep chart drawings selectable above candle canvas ([#3](https://github.com/nrmnqdds/candlestix/issues/3)) ([46d12fa](https://github.com/nrmnqdds/candlestix/commit/46d12faf2aadc672339cc54c3436a0fc02eb0d08))
* limit custom candles to second-most zoomed-out level ([#1](https://github.com/nrmnqdds/candlestix/issues/1)) ([3d4cbb0](https://github.com/nrmnqdds/candlestix/commit/3d4cbb074ad520a636112b9f119537d737259c47))
* prevent drag panning from distorting candle spacing ([#5](https://github.com/nrmnqdds/candlestix/issues/5)) ([981abd5](https://github.com/nrmnqdds/candlestix/commit/981abd5e7342e4e8b77d6f089d289eea3e0b3ba9))

## [1.0.1](https://github.com/nrmnqdds/candlestix/compare/v1.0.0...v1.0.1) (2026-12-31)


### Bug Fixes

* **build:** synchronize release versions and automate Windows releases ([a266fcc](https://github.com/nrmnqdds/candlestix/commit/a266fcc6bb27a6865b1f41c9cdd209626f2f2bf8))
* keep chart drawings selectable above candle canvas ([#3](https://github.com/nrmnqdds/candlestix/issues/3)) ([46d12fa](https://github.com/nrmnqdds/candlestix/commit/46d12faf2aadc672339cc54c3436a0fc02eb0d08))
* limit custom candles to second-most zoomed-out level ([#1](https://github.com/nrmnqdds/candlestix/issues/1)) ([3d4cbb0](https://github.com/nrmnqdds/candlestix/commit/3d4cbb074ad520a636112b9f119537d737259c47))
* prevent drag panning from distorting candle spacing ([#5](https://github.com/nrmnqdds/candlestix/issues/5)) ([981abd5](https://github.com/nrmnqdds/candlestix/commit/981abd5e7342e4e8b77d6f089d289eea3e0b3ba9))

## v1.0 — 2026-12-31

First release of Candlestix for MetaTrader 5, derived from ThickWick.mq4.

- Configurable candle body and wick widths, with separate bull and bear colors.
- Dedicated high/low wick color for exact dojis, without an open/close body.
- Transparent canvas rendering to keep widths fixed in pixels when zooming.
- Cached chart projection, unchanged-frame detection, and a 16 ms redraw interval
  to reduce repeated work during scrolling and live updates.
- Automatic native-candle hiding and restoration of saved chart settings on removal.
- Retained original seven inputs and six data-buffer indices.

The release includes a compiled `Candlestix.ex5`. MT5 is required; this file
cannot run in MT4. For the visually matched setup, use candle width `2`, wick
width `1`, blue bull candles, and red bear candles.
