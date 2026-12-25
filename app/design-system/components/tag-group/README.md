#### Tag group

A titled group of tags in insert, removable or count-trigger style. `DictionaryTagsCell` is the current app-screen caller of `TranscriberTagGroup` and uses its removable and count-trigger forms. Tier 1, a single component. Follows Untitled UI's Tags and the React Aria TagGroup contract.

**Anatomy.** Slots: optional title, row of `TranscriberInsertTag` caps, optional trailing insert control, removable chips with an optional trailing add button, or one count trigger. Each tag is a small rounded chip with a glyph and label. The count trigger is one button labelled `3 tags` in `captionMedium` with a trailing chevron, on `surfacePrimary` at `cornerSmall` with a `surfaceBorder` hairline.

**Variants and sizes.** One axis, `style`, with `insert`, `removable` and `countTrigger`. In the insert style `tags` carries the ids, labels and optional symbols, and `onInsert` receives the chosen tag. In the removable style tags walk with the arrow keys, Delete removes them and `visibleLimit` folds the rest into the overflow count. `DictionaryListLogic.tagCell` keeps empty tags as chips. With `columnWidth` nil, three or more tags use `countButton`. With a measured `columnWidth`, nonempty tags use chips whenever `DictionaryTable.chipsWidth(tags) <= columnWidth`, including three or more tags. They use `countButton` only when that width is insufficient. The count trigger opens the full tag names in the shared Action panel through `onOpen`, so truncated chips never replace names.

**States.** Insert tags are plain Buttons with rest and custom hover feedback. Removable tags are focusable chips, not buttons. They have rest and focus-ring feedback. Delete removes them and VoiceOver offers a Remove action. The count trigger uses the shared quiet button style and its states.

**Keyboard and accessibility.** Each insert tag is a native button labelled "Insert <tag>", with the tag's help as its hint. Removable tags move focus with Left and Right, remove with Delete and offer a VoiceOver remove action. The count trigger is one button labelled "3 tags" with the hint "Opens the full tag names", so Tab and VoiceOver reach the panel from the Tags cell. VoiceOver reads the group title then each tag. The insertion caret stays in the editor after insert.

**Usage.**

- Use the removable style for the Dictionary tags cell and any later tag set with an add button.
- Templates inserts placeholders through `TranscriberMenuTrigger` and `TemplateLayoutText.placeholderSection`. The insert form is unused by current app screens.
- Use the count trigger style when `DictionaryListLogic.tagCell` returns `countButton`.
- Use `TranscriberBadge` for a static tag and a filter chip for a toggled filter.

Swift: `TranscriberTagGroup(title:tags:onInsert:)`, `TranscriberTagGroup(title:tags:style:onRemove:onAdd:showsAdd:visibleLimit:)` or `TranscriberTagGroup(tags:onOpen:)` in `form-parts.swift`.

---

## Gallery

![Tag group gallery](../../../assets/screenshots/components/dark/tag-group.png)

## Source

- [`form-parts.swift`](../../../native/sources/native-app/design-system/molecules/form-parts.swift)
