#### Stat strip

One raised card of totals: four equal cells, or a span name above its figures in the same columns. Tier 1, a single component. Follows [Untitled UI's metric cards](https://www.untitledui.com/react/components/metric-card) for the label, value, caption and trend rhythm.

**Anatomy.** Slots: the items with an optional leading glyph, label, value, caption and trend, plus a title and glyph for the inline layout. A trend draws a `TranscriberSparkline` at the trailing edge in its item's `trendColor` and takes the place of the glyph. The strip shows glyphs in every cell or in none, so a cell without a trend stands bare beside cells that draw one. The card uses `backgroundRaised` with a `surfaceBorder` hairline at `cornerLarge` and a `listBorder` divider between cells.

**Variants and sizes.** Axes: `size` (`regular`, `compact`) and `layout` (`cells`, `inline`). A non-stacked single-row cells strip is 116 points high with a 20 point inset, `title1` values, `calloutMedium` labels and `captionMedium` captions. Stacked cells grow to fit their rows and padding. Inline values use `bodyMedium` and the inline card takes its content height plus its vertical padding. `compact` arranges them for a narrow page. Compact cells with trends take two rows of two, so a narrow window keeps every line. All trends in a strip share one width, `sparklineWidth` or `sparklineWidthNarrow`, the widest the tightest cell has room for, where neither fits beside a whole figure, the label takes a line of its own across the cell, the `sparklineWidthNarrow` trend stands beside the value only and the caption runs under both, in a card of the same height. A strip too narrow even for that drops the trends together before a label is cut, then takes fewer columns, down to one. Every cell keeps the card inset on both sides. The inline layout puts its title on a line of its own and the figures in equal columns, four at `regular` and two at `compact`, so they share the text lines of a cells strip above. Where a figure and its words do not fit a column side by side, the two columns stay and the figure stands over its words. The strip reports the columns it chose through `TranscriberStatStripColumnsKey`, so a loading state can draw its shapes in the same columns over a hidden strip.

**States.** Rest, and a trend's hover with its tooltip, which opens below the line so the cell's label stays readable and stays inside the card. Values roll with `contentTransition(.numericText())` when the period changes.

**Keyboard and accessibility.** Static content. Each cell reads its label, value and caption in order and the inline card combines.

**Usage.**

- Use it for the period totals and the lifetime All time card on Insights.
- Use `TranscriberCard` for a free-form panel and `TranscriberListRow` for a ranked breakdown.
- Pass formatted values, captions and trend points from the page's logic rather than formatting inside the strip.

Swift: `TranscriberStatStrip(items:size:layout:title:titleSymbol:accessibilityLabel:restingTrend:)` in `stat-strip.swift`.

---

## Gallery

![Stat strip gallery](../../../assets/screenshots/components/dark/stat-strip.png)

## Source

- [`stat-strip.swift`](../../../native/sources/native-app/design-system/molecules/stat-strip.swift)
