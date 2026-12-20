#### Stat strip

One raised card of totals: four equal cells with a label, a large tabular value and a caption, or one inline row that names a span and lists its figures. Tier 1, a single component. Follows Untitled UI's metric cards for the label, value and caption rhythm and its inline summary row.

**Anatomy.** Slots: the items, each with an optional leading glyph, a label, a value and a caption, and for the inline layout a title with an optional leading glyph. The card draws `backgroundRaised` with a `surfaceBorder` hairline at `cornerMedium`, and a `listBorder` divider between cells.

**Variants and sizes.** Axes: `size` with `regular` (136 point card, 32 point values) and `compact` (112 point card, 24 point values for the narrow layout), and `layout` with `cells` (equal cells across the width) and `inline` (one row of figures under a span name). Values use semibold weight and tabular digits.

**States.** Rest only. Values roll with `contentTransition(.numericText())` when the period changes. The strip never takes hover, selected or disabled. A page that needs an action beside a total places a button outside it.

**Keyboard and accessibility.** Static content. Each cell is one accessibility element that reads its label, value and caption in order, and the inline layout combines the row. Nothing depends on colour alone because every value carries its label and caption.

**Usage.**

- Use it for the period totals and the lifetime All time row on Insights.
- Use `MuesliCard` for a free-form panel and `MuesliListRow` for a ranked breakdown.
- Pass formatted values and captions from the page's logic rather than formatting inside the strip.

Swift: `MuesliStatStrip(items:size:layout:title:titleSymbol:accessibilityLabel:)` in `design-system/molecules/muesli-stat-strip.swift`.

---

## Gallery

![Stat strip gallery](../../../assets/screenshots/components/dark/stat-strip.png)

## Source

- [`muesli-stat-strip.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stat-strip.swift)
