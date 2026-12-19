#### Tag group

A titled group of insertable placeholder tags with a plus action. Tier 1, a single component. Follows Untitled UI's Tags and the React Aria TagGroup insertion contract, adapted for the template placeholder picker.

**Anatomy.** Slots: optional title, row of `MuesliInsertTag` caps, and an optional trailing insert control. Each tag is a small rounded chip with a glyph and label.

**Variants and sizes.** No variant axis. `tags` carries the ids, labels and optional symbols, and `onInsert` receives the chosen tag. Wraps across rows. A removable group with three or more tags collapses to one count trigger such as `3 tags` (`MuesliTagGroupLogic.collapsesToCountTrigger` and `countTriggerLabel`) that opens the full tag names in the shared Action panel, so truncated chips never replace names.

**States.** Rest, hover, pressed, focused and disabled on each tag through the button style. The group is static.

**Keyboard and accessibility.** Each tag is a native button with its label and an Insert hint. VoiceOver reads the group title then each tag. The insertion caret stays in the editor after insert.

**Usage.**

- Use it for the placeholder groups of the Templates editor.
- Use `MuesliBadge` for a static tag and a filter chip for a toggled filter.

Swift: `MuesliTagGroup(title:tags:onInsert:)` in `muesli-form-parts.swift`.

---

## Gallery

![Tag group gallery](../../../assets/screenshots/components/dark/tag-group.png)

## Source

- [`muesli-form-parts.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift)
