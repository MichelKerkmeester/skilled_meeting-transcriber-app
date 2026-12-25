#### Selection bubble

The bar over selected notes text in a column of 460 points or more. A narrower column takes the Notes toolbar.

The 460 point bar above selected notes text in two rows. The first has the block type, the six inline marks, the bulleted and numbered lists, More formatting and Ask at the right. The second spreads the four writing skills Improve writing, Proofread, Shorten and Make action item over the width.

Tier 2, a data-driven Root over `SelectionBubbleModel` in `design-system/organisms/selection-bubble.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The 460 point bar above selected notes text in two rows. The first has the block type, the six inline marks, the bulleted and numbered lists, More formatting and Ask at the right. The second spreads the four writing skills Improve writing, Proofread, Shorten and Make action item over the width. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `TranscriberTheme`.

**Variants and sizes.** `SelectionBubbleModel` supplies `blockType`, `activeMarks`, `skills`, `isVisible`, `isPending` and `reduceMotion`. The view supplies `onBlockType`, `onMark`, `onList`, `onAsk`, `onSkill` and `onMore`. Its sizes follow the notes editor metrics and scale through `rem()`.

**Placement.** Above the selection where the page has room, else below it. Below, it also clears the line of words right under the selection, so it hides none.

**States.** A mark or a list that holds for all of the selected text stands on a plate. Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `TranscriberSelectionBubble` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `TranscriberTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

---

## Gallery

![Selection bubble gallery](../../../assets/screenshots/components/dark/selection-bubble.png)

## Source

- [`selection-bubble.swift`](../../../native/sources/native-app/design-system/organisms/selection-bubble.swift)
