#### Block handle

The hover and keyboard-focus strip at the left of a notes block with a 28 point Insert block control and a grip that opens block actions or starts a drag.

Tier 1, a single molecule in `design-system/molecules/block-handle.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The hover and keyboard-focus strip at the left of a notes block with a 28 point Insert block control and a grip that opens block actions or starts a drag. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `TranscriberTheme`.

**Variants and sizes.** The full strip is 46 points wide and needs a margin of 44. With `showsInsert: false` only the 24 point grip is drawn, for a margin that is too small for both, and the block menu then starts with Insert below. The strip stands on the middle of the block's first text line. Its sizes follow the notes editor metrics and scale through `rem()`.

**States.** Hidden for a block that has neither the pointer nor the caret. With `isQuiet` the grip and the plus are drawn one step quieter, for the block with the caret while the pointer is elsewhere. A block whose menu is open or that is dragged shows it active. The grip shows an open hand under the pointer and a closed hand throughout its own drag. Release, cancellation, a hidden handle, a vanished view and a window without the keyboard restore the arrow. The plus keeps the arrow. Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** The grip opens the block menu. While the notes have the keyboard, Command-D duplicates the block with the caret and Option-Command-L copies its link. A template layout leaves both keys to its page. Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `TranscriberGripDots` for the six dots of any other drag grip, such as the ones on a sidebar row and an editable Insights card.
- Use `.dragHandCursor(isDragging:)` for the pointer of a dedicated drag grip or heading. `TranscriberDragHandCursorModifier` and `DragHandCursorOwner` in `design-system/atoms/drag-hand-cursor.swift` own that behavior, and a click-first row does not take it.
- Use `TranscriberBlockHandle` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `TranscriberTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

Swift: `TranscriberBlockHandle` and `TranscriberGripDots` in `design-system/molecules/block-handle.swift`, with `TranscriberDragHandCursorModifier` and `DragHandCursorOwner` in `design-system/atoms/drag-hand-cursor.swift`.

---

## Gallery

![Block handle gallery](../../../assets/screenshots/components/dark/block-handle.png)

## Source

- [`block-handle.swift`](../../../native/sources/native-app/design-system/molecules/block-handle.swift)
- [`drag-hand-cursor.swift`](../../../native/sources/native-app/design-system/atoms/drag-hand-cursor.swift)
