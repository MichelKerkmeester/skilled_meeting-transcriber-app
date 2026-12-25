#### Page actions

The always-visible page action row with an optional 15 point title and trailing labelled action buttons.

Tier 1, a single molecule in `design-system/molecules/page-actions.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The always-visible page action row with an optional 15 point title and trailing labelled action buttons. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `TranscriberTheme`.

**Variants and sizes.** `TranscriberPageAction` supplies `id`, `title`, `symbol`, `showsChevron`, `emphasis`, `isEnabled`, `isActive`, `help` and `action`. The row supplies `title`, `actions`, `rowHeight` and `wordInset`. Its sizes follow the notes editor metrics and scale through `rem()`. `wordInset` says how far the first and the last word stand from the ends of the row. At 0 the words end on the edge of the column under them and the hover plate hangs outside it, as the meeting page needs. A resting action draws no plate.

**States.** Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. An action with `isActive` stays filled in `surfaceSelected` with `textPrimary` ink while what it opened is open, reads as selected, and closes it on a second click. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** Every control is a Button spoken by the word on it, with its help as tooltip and hint. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `TranscriberPageActions` for the notes editor and for the action row of a wide Meetings page, which holds New folder, Move, Copy notes, Export and Ask, and keep page-local copies out of screens.
- Show an action once. A page with this row leaves the same actions out of its bottom bar.
- Read the sizes from `NotesEditorMetrics` and the tokens from `TranscriberTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

---

## Gallery

![Page actions gallery](../../../assets/screenshots/components/dark/page-actions.png)

## Source

- [`page-actions.swift`](../../../native/sources/native-app/design-system/molecules/page-actions.swift)
