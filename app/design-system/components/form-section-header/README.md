#### Form section header

The heading of a guided form section with an optional tag, caption, note, help line and trailing view. Tier 1, a single component. Follows Untitled UI's form section headers.

**Anatomy.** Slots in drawing order: title, optional tag badge, caption line, optional note and trailing view in the title row, with the help line under it. The title uses the headline role, the caption uses the metadata role (11 point medium) in `textTertiary` ink, the note sits beside the title in the caption role in secondary ink and the help line is plain caption text in `textSecondary`.

**Variants and sizes.** No variant axis. Every slot except the title is optional. One size from the type ramp.

**States.** Rest only. A trailing view owns its own state.

**Keyboard and accessibility.** No widget pattern. The title carries the header trait and the help text is read after the caption.

**Usage.**

- Use it for a section inside a guided form, template editor or settings sheet.
- Use `TranscriberListSectionHeader` in a list and `TranscriberPaneHeader` in a detail pane.

Swift: `TranscriberFormSectionHeader(_:tag:caption:help:note:trailing:)` in `form-parts.swift`.

---

## Gallery

![Form section header gallery](../../../assets/screenshots/components/dark/form-section-header.png)

## Source

- [`form-parts.swift`](../../../native/sources/native-app/design-system/molecules/form-parts.swift)
