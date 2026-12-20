#### Model picker header

The pinned line above the model picker results: the model the surface uses now stays visible whichever page or filter the results show. Tier 1, a single static component. It follows the pinned current-value header of a Menu panel picker.

**Anatomy.** Slots in drawing order: the `label` in the metadata ink, such as `Current model`, and the model `name` in `captionMedium` `textPrimary` on one line, with a flexible spacer after it. The row is 28 points high with 16 points of horizontal padding. VoiceOver reads it as one combined element named `<label>, <name>`.

**Variants and sizes.** No variant axis. One size and one row height from `rem(28)`. The component receives both strings from the picker that hosts it, so the copy stays with the chat sections that own the picker.

**States.** Rest only. The header is static and has no hover, focus, pressed or disabled state.

**Keyboard and accessibility.** No key of its own. The row combines its children so VoiceOver reads the label and model name in one stop above the list, and the name never truncates the label.

**Usage.**

- Use it in the `header` slot of `MuesliMenuTrigger` for the chat model picker, above the grouped model rows.
- Use `MuesliActionSection` titles for provider group headings and keep this header for the current model only.
- Do not add a page-local copy of the pinned header, and do not place a menu row in it.

Swift: `MuesliModelPickerHeader(label:name:)` in `design-system/molecules/muesli-model-picker-header.swift`.

---

## Gallery

![Model picker header gallery](../../../assets/screenshots/components/dark/model-picker-header.png)

## Source

- [`muesli-model-picker-header.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-model-picker-header.swift)
