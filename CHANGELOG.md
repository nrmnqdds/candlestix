# Changelog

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
