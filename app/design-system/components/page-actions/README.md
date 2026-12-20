#### Page actions

The always-visible page action row with an optional 15 point title and trailing labelled action buttons, including the tinted Ask action.

Tier 1, a single molecule in `design-system/molecules/muesli-page-actions.swift`. Follows the component references named in the approved design notes.

**Anatomy.** The always-visible page action row with an optional 15 point title and trailing labelled action buttons, including the tinted Ask action. The component reads its sizes from `NotesEditorMetrics` and the semantic roles from `MuesliTheme`.

**Variants and sizes.** One shared component with the variants named in `components.json`. Its sizes follow the notes editor metrics and scale through `rem()`.

**States.** Rest, hover, pressed, focused, disabled, selected and active as the shared Button and surface roles provide. Reduce Motion snaps every reveal.

**Keyboard and accessibility.** Every control is a Button with a spoken label and tooltip. The component is operable by click and keyboard and never hides a common action only behind a shortcut menu.

**Usage.**

- Use `MuesliPageActions` for its notes editor surface and keep page-local copies out of screens.
- Read the sizes from `NotesEditorMetrics` and the tokens from `MuesliTheme`.
- Update `components.json`, this page, the README entry and the gallery together with the code.

---

## Gallery

![Page actions gallery](../../../assets/screenshots/components/dark/page-actions.png)

## Source

- [`muesli-page-actions.swift`](../../../muesli-native/sources/muesli-native-app/design-system/molecules/muesli-page-actions.swift)
