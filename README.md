<img src="assets/icon.svg" width="64" height="64" alt="">

# Candlestix

Created in [T3 Code](https://t3.codes).

An MT5 candle indicator derived from ThickWick.mq4, with configurable candle
and wick colors, fixed pixel widths, and a dedicated color for doji wicks.

Download `Candlestix.ex5` from [GitHub Releases](https://github.com/nrmnqdds/candlestix/releases),
copy it into the terminal's `MQL5/Indicators` folder, refresh Navigator, and
attach **Candlestix** to a chart. The repository is private; downloads require
repository access.

To build from source, compile `Candlestix.mq5` in MT5 MetaEditor.
The indicator uses MT5's standard-library `Canvas/Canvas.mqh`; no third-party
runtime dependencies are needed. Compiled `.ex5` files are excluded from Git.

For the visually matched MT4 setup, use `CandleWidth=2`, `WickWidth=1`,
`BullCandle=Blue`, and `BearCandle=Red`. The original input defaults remain in
the source; all seven inputs are configurable.

The transparent canvas redraws on ticks, scrolling, zooming, and resizing.
Native chart prices are hidden while attached, and saved chart settings are
restored on removal. Exact dojis draw only their high/low wick. The original
six data-buffer indices remain available through `CopyBuffer`.

Rendering uses a cached chart projection, skips unchanged bitmap uploads, and
coalesces rapid events at a 16 ms frame interval.

The release binary was compiled with zero errors and zero warnings. Candle
transitions, pixel widths, and redraw scheduling were also checked in an
extracted-source harness. Visual equivalence and scrolling performance need
verification in the target terminal.

See [CHANGELOG.md](CHANGELOG.md) for release history and
[the release guide](docs/RELEASING.md) for the automated release process.
The existing `v1.0` is the baseline; future releases are prepared by
release-please and compiled on the repository's self-hosted Windows VM.

Project-local development skills and their upstream license are in
`.agents/skills/`. They are not required to compile or run the indicator.
