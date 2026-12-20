#### Notes toolbar

The persistent formatting toolbar above the always-editable notes document. It keeps Undo, Redo, block type, marks, block commands, Insert timestamp, Improve and Ask visible. At the narrow 624 point column the hidden block commands move into the More formatting panel.

Tier 2, a data-driven Root over `NotesToolbarModel` in `design-system/organisms/muesli-notes-toolbar.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The persistent formatting toolbar above the always-editable notes document. It keeps Undo, Redo, block type, marks, block commands, Insert timestamp, Improve and Ask visible. At the narrow 624 point column the hidden block commands move into the More formatting panel. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `MuesliTheme`.

**Variants and sizes.** One shared component with the variants named in `components.json`. Its sizes follow the notes editor metrics and scale through `rem()`.

**States.** Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `MuesliNotesToolbar` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `MuesliTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

---

## Gallery

![Notes toolbar gallery](../../../assets/screenshots/components/dark/notes-toolbar.png)

## Source

- [`muesli-notes-toolbar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-notes-toolbar.swift)
