#### Calendar heatmap

A numbered calendar of daily counts: Monday to Sunday weekday columns, week rows, five sequential steps from the empty neutral to the peak, today outlined, a hover or focus tooltip and month paging for long ranges. Tier 2, a behaviour model and a Root with named slots. Follows Untitled UI's calendar grid for the weekday columns and numbered cells and bklit's heatmap for the sweep, sequential scale and dimming.

**Anatomy.** Slots: the numbered day cells, the Monday to Sunday weekday labels, the optional month pager, the in-surface tooltip and the `MuesliCalendarHeatmapLegend` key from Fewer words to More. Each cell is a 24 point rounded rectangle at regular size or 20 points at compact size, with 4 point corners and 4 point gaps. The cells draw the five `chartSequential1` to `chartSequential5` steps and today takes the `textPrimary` outline.

**Variants and sizes.** One axis, `size`, with `regular` and `compact`. Regular uses the 298 point grid and 24 point cells, compact the 266 point grid and 20 point cells for the narrow layout. The day numbers are 11 point semibold with tabular digits. The default copy names dictation words, and `unitName`, `singularUnitName` and `accessibilityLabel` let another count reuse the same calendar.

**States.** Rest, hover, keyboard focus, today, dimmed neighbours, the reveal sweep and Reduce Motion. While a day is active the other cells dim to 0.3 and the tooltip names that day's count and date. Cells sweep in left to right over the sweep window with a 450 ms settle. Reduce Motion places the cells at once.

**Keyboard and accessibility.** The grid is one focusable element: the left and right arrows move the focused day by one day and the up and down arrows by one week, and its accessibility value reads the focused day's date and count. Every cell is its own accessibility element with the date and count in words, so the number never depends on the colour step alone.

**Usage.**

- Use it for Dictation streaks on Insights and any later calendar of daily counts.
- Use `MuesliBarChart` for a bar series over time and `MuesliStatStrip` for the streak figures above it.
- Keep the week rows, paging, level scale and streak calculations in `MuesliCalendarHeatmapLogic`.

Swift: `MuesliCalendarHeatmap(days:now:calendar:size:showsLegend:width:restingDate:accessibilityLabel:unitName:singularUnitName:)` in `design-system/organisms/muesli-calendar-heatmap.swift`.

---

## Gallery

![Calendar heatmap gallery](../../../assets/screenshots/components/dark/calendar-heatmap.png)

## Source

- [`muesli-calendar-heatmap.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-calendar-heatmap.swift)
