#### Sparkline

A small trend curve beside a figure. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Line and bar charts](https://www.untitledui.com/react/components/charts) for the metric card sparkline and bklit's sparkline for the draw-on reveal, rounded line, area fade and hover dot.

**Anatomy.** Slots: the points, the line, the area fill, the hover crosshair, the hover dot and the tooltip. The line is the smoothed trend: each sample averaged with its neighbours, wider for a longer period, and joined by a curve that never rises above or dips below its samples. A week draws its own days. The line keeps `sparklineFloor` of the height free under its lowest point, so the area always shows. It draws in one categorical chart colour such as `chartCategory2`, the area fades from that colour at `sparklineFillOpacity` to clear, the crosshair uses `chartCrosshair` and the tooltip sits on `backgroundBase` with a `surfaceBorder` edge.

**Variants and sizes.** One axis, `tooltipSide` (`above`, `below`), with `above` as the default. A stat strip takes `below`, so the tooltip leaves its cell's label readable. The height is `sparklineHeight` and the width is `sparklineWidth` unless the caller passes one, as a stat strip does to give all its cells the same width. The colour is the caller's categorical chart role.

**States.** Rest, the draw-on reveal over `sparklineDraw`, hover on a sample and Reduce Motion. Hovering pins the dot on the nearest sample and shows that day's own date and value in the tooltip. Where the line is smoothed, a second line names the window and its value, such as "7-day trend 1,540". Above, the tooltip stands clear of the plot. Below, it starts in the free room under the line, so it covers no sample. The tooltip slides inside the card that names itself `TranscriberChartTooltip.bounds`. Below, it also starts no further left than the line does, so near the start it grows to the right of its point instead of over the figure's words. Where the tooltip is wider than the room from the line to the card's edge, the edge wins. Leaving fades the tooltip. Reduce Motion shows the line at once and skips the spring.

**Keyboard and accessibility.** None, static content inside its stat cell. VoiceOver reads the trend label and the last sample's date and value. The figure beside it carries the number, so meaning never rests on the line alone.

**Usage.**

- Use it inside `TranscriberStatStrip` cells for a period trend under a total.
- Use `TranscriberBarChart` when the values themselves need axes and a tooltip per bar.
- A period with no activity passes no points, and the cell draws no line.

Swift: `TranscriberSparkline(points:color:accessibilityLabel:restingIndex:width:tooltipSide:)` in `sparkline.swift`.

---

## Gallery

![Sparkline gallery](../../../assets/screenshots/components/dark/sparkline.png)

## Source

- [`sparkline.swift`](../../../native/sources/native-app/design-system/molecules/sparkline.swift)
