#### Bar chart

The shared vertical bar chart: one bar per day, week or month with a dashed grid, axis labels, a peak bar, a hover crosshair and tooltip and the bklit motion roles. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's bar chart for the plot and axis labels and bklit's chart chrome and motion for the grid, crosshair, reveal stagger and range morph.

**Anatomy.** Slots in drawing order: the plot points, the plot height, the grid and y-axis labels, the bars, the active crosshair, series dot, date pill and tooltip, the x-axis tick labels and the empty state sentence. The peak bar draws in `textPrimary`, other non-zero bars in `chartSeries`, zero days as a 2 point baseline in `chartGrid`, the grid in `chartGrid`, the labels in `chartAxisLabel` and the crosshair and dot in `chartCrosshair`.

**Variants and sizes.** No variant axis. The Root takes the points, a plot height (`MuesliChartMetrics.plotHeight` regular, `plotHeightNarrow` compact), the interval count and the empty message. The line height follows the app type scale with tabular digits. Every motion value comes from `MuesliChartMotion`.

**States.** Rest, hover or keyboard focus at one bar, reveal on first load, morph on a data or range change, empty range and Reduce Motion. Hovering or focusing a bar dims the others to 0.3, draws the vertical crosshair, the dot on the bar top, the date pill on the x axis and the tooltip panel, and leaving hides the tooltip after the 120 ms delay. Reduce Motion snaps the bars, skips the springs and morphs and turns the reveal off.

**Keyboard and accessibility.** The plot is one focusable element with an adjustable action: the left and right arrows move the active bar, and the accessibility value names the active bar's date, value and unit or the total. Hover and focus share one tooltip. Meaning never rests on hue alone: values sit beside each bar and in the axis labels.

**Usage.**

- Use it for Daily activity on Insights and any later time series of one measure.
- Use `MuesliCalendarHeatmap` for a calendar of daily counts and `MuesliStatStrip` for one row of totals.
- Keep the aggregation, domain, tick and hover rules in `MuesliBarChartLogic` rather than a page-local copy.

Swift: `MuesliBarChart(points:plotHeight:intervals:accessibilityLabel:emptyMessage:unitName:restingIndex:)` in `design-system/organisms/muesli-bar-chart.swift`.

---

## Gallery

![Bar chart gallery](../../../assets/screenshots/components/dark/bar-chart.png)

## Source

- [`muesli-bar-chart.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-bar-chart.swift)
