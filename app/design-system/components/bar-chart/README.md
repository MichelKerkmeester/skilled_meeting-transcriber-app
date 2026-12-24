#### Bar chart

The shared vertical bar chart for a measure over time. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Bar charts](https://www.untitledui.com/react/components/charts) for the plot, axis labels and value rhythm and bklit's chart chrome and motion for the dashed grid, crosshair, reveal stagger and range morph.

**Anatomy.** Slots: the points, the plot height, the dashed horizontal grid with y-axis labels, the bars, the active crosshair, series dot, date pill and tooltip, the x-axis ticks and the empty sentence. Each bar fills with a gradient from its colour to `barGradientFloor` at the base. Zero days draw a 2 point baseline and the grid uses `chartGrid`. The date pill sits on the axis row, and the pill and the tooltip slide inside the plot by their own width, so neither covers the footer or is cut at an edge. A tick label the pill touches fades out whole, so no half date shows beside it.

**Variants and sizes.** Axis `ramp`: `heat` and `cool`. Heat climbs `chartSequential2` deep teal, `chartSequential3` teal, `chartSequential4` green and `chartSequential5` lime. A point that carries a `level` draws that step, so Daily activity uses the calendar's own word bands, and a point without one takes the step from its share of the peak. Cool climbs `chartCategory1` blue to `chartCategory5` violet by share of the peak and marks a measure of its own, such as meetings per day. The Root takes points, a plot height (`TranscriberChartMetrics.plotHeight` regular, `plotHeightNarrow` compact), interval count, unit name and empty message. All motion values come from `TranscriberChartMotion`.

**States.** Rest, hover or keyboard focus on one bar, a pinned bar, first-load reveal, data or range morph, empty range and Reduce Motion. The bar the pointer or the arrow keys reached last is active, then the pinned one. An active bar dims the others to 0.3 and draws the crosshair, dot, date pill and tooltip, which fades in over `tooltipFadeIn` and out over `tooltipFadeOut`. A pinned bar's tooltip says Pinned and stays until a second press, Escape or a new period. Reduce Motion snaps bars, skips springs and morphs and turns the reveal off.

**Keyboard and accessibility.** The plot is one focusable adjustable element: the left and right arrows move the active bar on from the last one reached, Return or Space pins it, and Escape clears the pin. The value names the active bar's date, value and unit or the total. Meaning never rests on hue alone, because every value has its tooltip, its height and the axis labels.

**Usage.**

- Use it for Daily activity on Insights and any later time series of one measure.
- Use `TranscriberCalendarHeatmap` for a calendar of daily counts and `TranscriberStatStrip` for rows of totals.
- Keep aggregation, domain, tick and colour rules in `TranscriberBarChartLogic` and the active position in `TranscriberChartCursor`.

Swift: `TranscriberBarChart(points:plotHeight:intervals:accessibilityLabel:emptyMessage:unitName:ramp:pinned:restingIndex:)` in `bar-chart.swift`.

---

## Gallery

![Bar chart gallery](../../../assets/screenshots/components/dark/bar-chart.png)

## Source

- [`bar-chart.swift`](../../../native/sources/native-app/design-system/organisms/bar-chart.swift)
