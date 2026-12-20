#### Selection bubble

The 460 point floating bubble above selected notes text with the block type, inline marks, Ask and the four writing skills Improve writing, Proofread, Shorten and Make action item.

Tier 2, a data-driven Root over `SelectionBubbleModel` in `design-system/organisms/muesli-selection-bubble.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The 460 point floating bubble above selected notes text with the block type, inline marks, Ask and the four writing skills Improve writing, Proofread, Shorten and Make action item. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `MuesliTheme`.

**Variants and sizes.** One shared component with the variants named in `components.json`. Its sizes follow the notes editor metrics and scale through `rem()`.

**States.** Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `MuesliSelectionBubble` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `MuesliTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

---

## Gallery

![Selection bubble gallery](../../../assets/screenshots/components/dark/selection-bubble.png)

## Source

- [`muesli-selection-bubble.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-selection-bubble.swift)
