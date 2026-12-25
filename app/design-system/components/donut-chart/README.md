#### Donut chart

A donut of shares with its legend. Tier 2, a behaviour model and a Root with named slots. Follows [Untitled UI's Pie charts](https://www.untitledui.com/react/components/charts) for the ring, centre figure and legend rows and bklit's pie chart for the clockwise sweep, tick ring and hover growth.

**Anatomy.** Slots: the tick ring, the slices, the centre figure and caption, the legend rows with dot, label, count and share, and an optional footer for an action that belongs to the chart. Side by side, the footer stands under the ring and ends on the bottom of the legend's last row, so it adds no row to a card. A legend at its own pitch spreads its rows where the ring's column is the taller one. Stacked, the footer follows the legend. The legend is at most 300 points wide, so a figure stays near its name in a wide card. Slices draw the categorical roles `chartCategory1` to `chartCategory6` in breakdown order, with `chartCategoryRest` for the folded remainder. The tick ring uses `chartGrid`.

**Variants and sizes.** No variant axis. The `narrow` flag swaps the `donutSize` ring for the `donutSizeNarrow` ring in a narrow window, and the `stacked` flag sets the legend under the ring in a card too tight to hold them side by side. The ring is `donutThickness` wide with a `donutSliceGap` between slices.

**States.** Rest, the sweep reveal over `pieTick`, hover on a slice or its legend row and Reduce Motion. Hovering grows that slice by `donutHoverGrowth`, dims every other slice and every other legend row to `dimmedOpacity` and names the slice and its count in the centre. Reduce Motion shows the slices at once and skips the growth.

**Keyboard and accessibility.** The ring is one element that reads its caption and every slice with its count. Each legend row reads its label, count and share in words, so no slice relies on its hue.

**Usage.**

- Use it for Meetings by type on Insights and any later breakdown of five or six shares.
- Use the list row meters for a ranked breakdown with many rows, such as Dictations by app.
- Keep angles, hit testing, shares and dimming in `TranscriberDonutLogic`.

Swift: `TranscriberDonutChart(slices:caption:narrow:stacked:restingHighlight:footer:)` in `design-system/organisms/donut-chart.swift`.

---

## Gallery

![Donut chart gallery](../../../assets/screenshots/components/dark/donut-chart.png)

## Source

- [`donut-chart.swift`](../../../native/sources/native-app/design-system/organisms/donut-chart.swift)
