#### Markdown box

A code block or a table on a raised surface with one hairline edge. Tier 1, a single organism. Wider content scrolls sideways inside the box with no scroll bar, and a fade at the trailing edge shows that more is there.

**Anatomy.** One `content` slot, drawn once as it fits and once inside the scroller. The surface and the edge sit outside the scroll view, so the rounded edge stays whole while the content moves, and room as wide as the fade follows the content so the last column clears the fade at the scroll end.

**Variants and sizes.** One size set by the theme. `fillsWidth` chooses a box that spans the full width, as a code block does, or hugs its content, as a table does. `surface`, `edge`, `edgeWidth`, `cornerRadius` and `fadeWidth` take the theme's values.

**States.** Fitting, drawn as it is, and overflowing, drawn in the sideways scroller under the trailing fade.

**Keyboard and accessibility.** The content keeps its own accessibility, and the fade overlay never takes hits.

**Usage.**

- Use `TranscriberMarkdownBox` for code blocks and tables inside `TranscriberMarkdownResponse`.
- Do not rebuild the surface and scroller in a page.

Swift: `TranscriberMarkdownBox(surface:edge:edgeWidth:cornerRadius:fadeWidth:fillsWidth:content:)` in `design-system/organisms/markdown-layout.swift`.

---

## Gallery

![Markdown box gallery](../../../assets/screenshots/components/dark/markdown-box.png)

## Source

- [`markdown-layout.swift`](../../../native/sources/native-app/design-system/organisms/markdown-layout.swift)
