#### Form section header

The heading of a guided form section with an optional tag, caption, help line and trailing view. Tier 1, a single component. Follows Untitled UI's form section headers.

**Anatomy.** Slots in drawing order: title, optional tag badge, caption line, help line and trailing view. The title uses the headline role, the caption the caption role in secondary ink and the help line sits under a small help glyph.

**Variants and sizes.** No variant axis. Every slot except the title is optional. One size from the type ramp.

**States.** Rest only. A trailing view owns its own state.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait and the help text is read after the caption. The help glyph is hidden.

**Usage.**

- Use it for a section inside a guided form, template editor or settings sheet.
- Use `MuesliListSectionHeader` in a list and `MuesliPaneHeader` in a detail pane.

Swift: `MuesliFormSectionHeader(_:tag:caption:help:trailing:)` in `muesli-form-parts.swift`.

---

## Gallery

![Form section header gallery](../../../assets/screenshots/components/dark/form-section-header.png)

## Source

- [`muesli-form-parts.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift)
