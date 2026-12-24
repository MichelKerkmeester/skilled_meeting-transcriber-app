#### Model uses

The one list of every feature sharing a downloaded model file: one row per use with its glyph, its name and its state in words. Tier 1, a single component over a pure use list. Follows the Models inspector's shared download card, where a file that serves several tasks names all of them before anyone switches or removes it.

**Anatomy.** Rows of three slots in drawing order: the `feature glyph` in `textSecondary` at `glyphSmall`, the `feature name` in `body` `textPrimary`, and the `use state` trailing. An active use reads `Active` in plain `caption` `successText` behind a 6 point `success` dot, as a Models row does, a downloaded use reads `Downloaded` in `caption` `textSecondary`, and an absent use reads `Not downloaded` in `caption` `textTertiary`. Hairline rules in `listHairline` separate the rows.

**Variants and sizes.** One axis, `use state`, with `active`, `downloaded` and `notDownloaded`. The list takes the inspector's width and draws one row per use in feature order. It has no size variant.

**States.** Rest only per row. A row with a selection action takes the shared plain button pressed and focus behaviour. The state is always written in words beside the glyph, so a reader never tells the states apart by hue alone.

**Keyboard and accessibility.** Each row is one accessibility element reading the feature name and its state word together, with the row's own switch hint when it can be activated. The decorative glyph is hidden. Tab reaches an actionable row in list order and Return runs it.

**Usage.**

- Use `TranscriberModelUseList` in the Models inspector's shared download card for every feature that reads the selected file.
- Write every state as plain text, with the dot on `Active` only and no filled plate.
- Never copy a feature-use row into a screen-private list.

Swift: `TranscriberModelUseList` in `design-system/molecules/model-use-list.swift`.

---

## Gallery

![Model uses gallery](../../../assets/screenshots/components/dark/model-uses.png)

## Source

- [`model-use-list.swift`](../../../native/sources/native-app/design-system/molecules/model-use-list.swift)
