#### Markdown response

Native Markdown responses with headings, nested and task lists, quotes that hold any block, rules, code and GFM-style tables with aligned columns. Tier 1, a single organism.

**Anatomy.** A `blocks` slot rendering the parsed document: headings by level, paragraphs, list items with bullet, number or task marks, quotes with bars, rules, code in a `TranscriberMarkdownBox` and tables on one. Spacing, fonts, indents and quote bars come from the chat theme, and a layout cache keeps the last eight documents so an unchanged answer is not parsed again.

**Variants and sizes.** One size, set by the theme. `inlineContent` overrides inline attribution, so a host enforces its link policy or renders citations. Links otherwise follow the openURL environment, and the view loads no remote media.

**States.** One rest state per block. A streamed answer parses once per new piece of text, since each piece makes a new document.

**Keyboard and accessibility.** The whole answer is selectable text. Task marks are 11 point squares with a strong edge at every depth, done ones filled with a check. Bullets, tasks and one digit numbers share one mark column, so every item's text starts in one line, and a list that reaches two digits widens it for all its numbers. Task marks stay out of the tab order and read Done or Not done as static text. Bullet marks are hidden from VoiceOver. Ordered numbers remain readable.

**Usage.**

- Use `TranscriberMarkdownResponse` for every Markdown answer in chat and for host notes that share the rhythm.
- Pass `inlineContent` to strip or rewrite links, as `TranscriberReasoning` does.

Swift: `TranscriberMarkdownResponse(_:inlineContent:)` in `design-system/organisms/markdown-response.swift`.

---

## Gallery

![Markdown response gallery](../../../assets/screenshots/components/dark/markdown-response.png)

## Source

- [`markdown-response.swift`](../../../native/sources/native-app/design-system/organisms/markdown-response.swift)
