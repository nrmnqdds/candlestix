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

Defaults are `CandleWidth=2`, `WickWidth=1`, `BullCandle=Blue`,
`BearCandle=Red`, and black for `BullWick`, `BearWick`, and `HighLowColor`.
All seven inputs are configurable.

The custom candles appear only at the second-most zoomed-out level
(`CHART_SCALE=1`, one zoom-in step from fully zoomed out). Other zoom levels
use the chart's native candles and settings. The transparent canvas redraws
on ticks, scrolling, zooming, and resizing. Native chart prices are hidden
only while the custom candles are active, and saved chart settings are
restored when leaving that zoom level or removing the indicator.
Exact dojis draw only their high/low wick. The original
six data-buffer indices remain available through `CopyBuffer`.

Rendering uses a cached chart projection, skips unchanged bitmap uploads, and
coalesces rapid events at a 16 ms frame interval.
The canvas uses a lower mouse-click priority than chart drawings so horizontal
lines, rectangles, and other annotations remain selectable.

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
