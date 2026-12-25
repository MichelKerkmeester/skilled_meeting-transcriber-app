#### Notes toolbar

The one-row formatting bar that floats over a text selection in the always-editable notes document when the column is narrower than 460 points. A wider column shows the Selection bubble. It shows only while text is selected, just above the selection or just below it when the editor's top edge leaves no room, and it is never wider than the prose column. One 32 point row holds the block type, the six inline marks, the two list commands, More formatting and Ask with its word. More formatting starts with Improve writing, Proofread, Shorten and Make action item, then holds the blocks that do not fit. Undo and redo stay on the keyboard and the Edit menu.

Tier 2, a data-driven Root over `NotesToolbarModel` in `design-system/organisms/notes-toolbar.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The one-row formatting bar that floats over a text selection in the always-editable notes document when the column is narrower than 460 points. A wider column shows the Selection bubble. It shows only while text is selected, just above the selection or just below it when the editor's top edge leaves no room, and it is never wider than the prose column. One 32 point row holds the block type, the six inline marks, the two list commands, More formatting and Ask with its word. More formatting starts with Improve writing, Proofread, Shorten and Make action item, then holds the blocks that do not fit. Undo and redo stay on the keyboard and the Edit menu. In a narrower column the list commands and the marks move into More formatting, one at a time. No control loses its word and Ask never leaves. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `TranscriberTheme`.

**Variants and sizes.** To-do, Quote, Callout and Divider sit in More formatting at every width. In a template layout, where `showsMeetingActions` is false, Insert timestamp, the Ask button and the four writing skills of More formatting all stay out. A template layout clips nothing, so its bar may reach past the last line. Numbered, Bulleted and the six marks move there one at a time in `overflowOrder` as the row stops fitting. `NotesToolbarModel.fittingSteps` lists the rows and the view draws the widest one that fits. In a meeting the toolbar shows only below the 460 points of `NotesEditorMetrics.selectionBubbleWidth`. A wider column shows the Selection bubble. Only a template layout draws the toolbar at any width. Sizes follow the notes editor metrics and scale through `rem()`.

**States.** Hidden with no selection or with a caret alone. Shown over a selection, where each button takes rest, hover, pressed, focused, disabled and active from the shared Button and surface roles. Its own panels open directly under it. The floating bar always applies `.transition(.opacity)`.

**Keyboard and accessibility.** The help text of a mark names its key. Link's help names no key because Command-K opens Actions elsewhere on the page, but Command-K still applies Link to selected text. Every button is at least 24 points wide. Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `TranscriberNotesToolbar` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `TranscriberTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

Swift: `TranscriberNotesToolbar(model:onMore:onCommand:)` in `design-system/organisms/notes-toolbar.swift`. `onMore` runs before More opens with the model of the row on screen, so the panel lists its hidden commands. `onCommand` receives the chosen command.

---

## Gallery

![Notes toolbar gallery](../../../assets/screenshots/components/dark/notes-toolbar.png)

## Source

- [`notes-toolbar.swift`](../../../native/sources/native-app/design-system/organisms/notes-toolbar.swift)
