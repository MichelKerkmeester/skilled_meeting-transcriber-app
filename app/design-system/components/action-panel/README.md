#### Action panel

The Command-K panel of every list screen: a searchable, grouped command list that draws on the Menu panel surface. Tier 2, a behaviour model plus a Root view with named slots. Follows Raycast's ActionPanel and React Aria's Menu collection model.

**Anatomy.** Parts in drawing order: optional back row, optional filter field, an optional `header` slot such as the slash list's Insert skill row or the model picker's pinned current model, optional notice, sections with optional title and note, rows with mark, icon, title, badges, subtitle, value, shared highlight and trailing glyph, an empty message, an optional preview, an optional footer key hint and an optional fixed `footer actions` slot of clickable buttons. `MuesliActionPanelOverlay` places the panel over the bottom trailing corner with a click-away layer. The list scrolls independently between fixed header and footer slots, keeps whole rows at rest, and the reorderable row part (`MuesliReorderableRow`) draws the In menu checkbox column of the skills manager with drag handles and separate keyboard Move up and Move down actions.

**Variants and sizes.** `MuesliActionPanelState` holds the open state, page stack, query and selection. `MuesliActionSection` groups actions with a `plain`, `radio` or `checkbox` kind. `MuesliAction` carries title, symbol, shortcut, role, enabled, children page, chosen mark, badges, search terms, alternate command, detail page, subtitle, preview, value, highlight terms and identifier. Width is `MuesliListMetrics.actionPanelWidth` or the wider picker width. One row height and one panel radius from the design-system metrics.

**States.** Rest, hover, selected, pressed, focused, disabled and page. The selected row draws the selection plate, hover fills the row, disabled dims ink, a chosen radio or checkbox row shows its mark and a destructive row uses the destructive text role. Search matches in a row title or description draw through the shared `MuesliSearchHighlightLogic`, never a private tint. Open and close follow the overlay and the trigger.

**Keyboard and accessibility.** The panel maps to the WAI-ARIA menu pattern through an AppKit menu accessibility tree. Arrows move and wrap, Option arrows jump by section, Home and End go to the ends, typing selects by prefix, Return runs, Command-Return runs the alternate, Right opens a page or detail, Left and Escape go back or close, Command-K closes. Search filters by title, terms and badges and marks matches through the shared highlight. The skills manager's In menu checkbox, row detail target and reorder handle are separate keyboard targets, and focus returns to the opener after Done. VoiceOver reads the panel title, section labels, row title, value, shortcut and enabled state.

**Usage.**

- Use `MuesliActionPanel` with `MuesliActionSection` for the Command-K commands of a list screen.
- Use `MuesliMenuButton` or `MuesliMenuTrigger` for a pull-down that opens the same panel family.
- Use `MuesliActionPanelOverlay` for the floating placement over a screen instead of a local wrapper.

Swift: `MuesliActionPanel(pageTitle:sections:selectedID:query:onRun:)`, `MuesliActionPanelOverlay(...)`, `MuesliActionPanelState`, `MuesliActionSection` and `MuesliAction` in `design-system/organisms/muesli-action-panel.swift`.

---

## Gallery

![Action panel gallery](../../../assets/screenshots/components/dark/action-panel.png)

## Source

- [`muesli-action-panel.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift)
