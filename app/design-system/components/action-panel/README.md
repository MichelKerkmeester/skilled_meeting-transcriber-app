#### Action panel

The Command-K panel of every list screen: a searchable, grouped command list that draws on the Menu panel surface. Tier 2, a behaviour model plus a Root view with named slots. Follows Raycast's ActionPanel and React Aria's Menu collection model.

**Anatomy.** Parts in drawing order: optional back row, optional filter field, an optional `header` slot such as the slash list's Insert skill row or the model picker's pinned current model, optional notice, sections with optional title and note, rows with mark, icon, title, badges, subtitle, value, shared highlight and trailing glyph, an empty message, an optional preview, an optional footer key hint and an optional fixed `footer actions` slot of clickable buttons. `TranscriberActionPanelOverlay` places the panel over the bottom trailing corner with a click-away layer. `TranscriberActionPanelState.overlay(root:panel:)` builds that overlay for a screen whose panel owns one root list, resolving the page, filter and selection from the root and routing the chosen row back through the state. The list scrolls independently between fixed header and footer slots, keeps whole rows at rest, and the reorderable row part (`TranscriberReorderableRow`) draws the In menu checkbox column of the skills manager with drag handles and separate keyboard Move up and Move down actions.

**Variants and sizes.** `TranscriberActionPanelState` holds the open state, page stack, query and selection, with open, close, toggle and back. `TranscriberActionSection` groups actions with a `plain`, `radio` or `checkbox` kind. `TranscriberAction` carries title, symbol, shortcut, role, enabled, children page, chosen mark, badges, search terms, alternate command, detail page, subtitle, preview, value, highlight terms and identifier. Width is `TranscriberListMetrics.actionPanelWidth` or the wider picker width. One row height and one panel radius from the design-system metrics. A host that bounds the whole panel passes `maximumHeight` in unzoomed points, and `TranscriberActionPanelLogic.listHeight` keeps the filter field, back row, preview and footer visible while only the command list scrolls, never below `TranscriberListMetrics.minimumActionPanelListHeight`.

**States.** Rest, hover, selected, pressed, focused, disabled and page. The selected row draws the selection plate, hover fills the row, disabled dims ink, a chosen radio or checkbox row shows its mark and a destructive row uses the destructive text role. Search matches in a row title or description draw through the shared `TranscriberSearchHighlightLogic`, never a private tint. Open and close follow the overlay and the trigger.

**Keyboard and accessibility.** The panel maps to the WAI-ARIA menu pattern through an AppKit menu accessibility tree. Arrows move and wrap, Option arrows jump by section, Home and End go to the ends, typing selects by prefix, Return runs, Command-Return runs the alternate, Right opens a page or detail, Left and Escape go back one level or close, Command-K closes. A bounded list scrolls the highlighted row into view as the arrows move, keeping its filter field and footer in place. `TranscriberActionPanelLogic.checkedID(in:)` returns the row marked on (including the chosen flag), so an anchored choice menu seeds its initial keyboard focus from the checked row before the first enabled row and Return keeps the current choice. Search filters by title, terms and badges and marks matches through the shared highlight. The skills manager's In menu checkbox, row detail target and reorder handle are separate keyboard targets, and focus returns to the opener after Done. VoiceOver reads the panel title, section labels, row title, value, shortcut and enabled state.

**Usage.**

- Use `TranscriberActionPanel` with `TranscriberActionSection` for the Command-K commands of a list screen.
- Use `TranscriberMenuButton` or `TranscriberMenuTrigger` for a pull-down that opens the same panel family.
- Use `TranscriberActionPanelOverlay` for the floating placement over a screen instead of a local wrapper.
- Use `TranscriberActionPanelState.overlay(root:panel:)` for a screen with one root action list, so no page assembles its own overlay.

Swift: `TranscriberActionPanel(pageTitle:sections:selectedID:query:placeholder:footer:width:notice:header:queryLabel:emptyMessage:showsFilterField:onBack:drawsSurface:maximumHeight:onHover:onRun:)`, `TranscriberActionPanelOverlay(...)`, `TranscriberActionPanelState.overlay(root:panel:)`, `TranscriberActionPanelState`, `TranscriberActionSection`, `TranscriberAction` and `TranscriberActionPanelLogic.listHeight(maximumHeight:showsFilterField:hasBackRow:hasPreview:footerReserved:)` in `design-system/organisms/action-panel.swift`.

---

## Gallery

![Action panel gallery](../../../assets/screenshots/components/dark/action-panel.png)

## Source

- [`action-panel.swift`](../../../native/sources/native-app/design-system/organisms/action-panel.swift)
