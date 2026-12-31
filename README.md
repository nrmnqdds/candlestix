<img src="assets/icon.svg" width="64" height="64" alt="">

# Candlestix

An MT5 candle indicator derived from ThickWick.mq4, with configurable candle
and wick colors, fixed pixel widths, and a dedicated color for doji wicks.

## Download & install

[![Download Candlestix for MT5](https://img.shields.io/badge/Download_Candlestix_for_MT5-2563EB?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/nrmnqdds/candlestix/releases/latest/download/Candlestix.ex5)

**Click the button to download the latest ready-to-use indicator. No coding or compiling required.**

1. Download **Candlestix.ex5** using the button above.
2. In MetaTrader 5, select **File > Open Data Folder**.
3. Open **MQL5 > Indicators** and copy **Candlestix.ex5** into that folder.
4. Back in MetaTrader 5, open **View > Navigator**, right-click **Indicators**, and select **Refresh**.
5. Drag **Candlestix** from Navigator onto your chart, then click **OK**.
6. Zoom all the way out, then zoom in **once** to see the custom candles.

The repository is private. Sign in to GitHub with an account that has repository
access to download. You can also find the file on the [latest release page](https://github.com/nrmnqdds/candlestix/releases/latest).

## Preview

> **Chart screenshot coming soon.**
>
> This space is reserved for a screenshot of Candlestix running in MetaTrader 5.

<!-- To add your screenshot: edit this README on GitHub, select the placeholder
blockquote above, and drag or paste your screenshot into the editor to replace it.
Give the image descriptive alt text, e.g. "Candlestix indicator on an MT5 chart". -->

## Build from source

To build from source, compile `Candlestix.mq5` in MT5 MetaEditor.
The indicator uses MT5's standard-library `Canvas/Canvas.mqh`; no third-party
runtime dependencies are needed. Compiled `.ex5` files are excluded from Git.

## Settings & behavior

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

## Development & releases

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

Created in [T3 Code](https://t3.codes).
