#### Action bar

The header row of a list page, joined to the page header under it, the foot of a floating panel, document page or history column, or the onboarding footer: a count, toast or notice with the item actions in the list style, or a leading secondary, quiet skip and trailing primary action in the setup style. Tier 1, a single component with two styles. Follows Raycast's ActionBar with the app's one action panel and Untitled UI's button group for the setup footer.

**Anatomy.** The `list` style is a 38 point bar whose `placement` sets its surface. As a page header (`header`, the default) it fills `backgroundBase` and draws no rule, so it and the page's search row or pane header beneath read as one header block, never two stacked bars. `headerWithRule` adds a bottom `listHairline` on a page with no header row of its own, such as Templates and Models. `footer` keeps the raised `backgroundRaised` fill with the hairline along the top for global search, the meeting page and the chat history column. The label uses `calloutSemibold`, 13 semibold, the secondary heading role, and scales once with the window zoom. Its left slot shows a count label with an optional leading detail glyph such as a lock before a privacy note, a toast from `MuesliNotice`, a standing notice or a screen invitation, and an optional saved status after the title. The right side holds a hint action, a secondary action, the primary action with Return, Ask with Command-J, Actions with Command-K, optional Close with Escape and their dividers. Each action is a quiet button with a `MuesliShortcutHint`. The `setup` style is a 71 point bar with `backgroundRaised` fill, a 1 point `listHairline` top edge, 32 point horizontal padding and 12 point gaps. Its slots are `setup leading` (a 32 point secondary Back button with a 15 point arrow), `setup quiet` (a 13 point medium `textSecondary` skip link 8 points before the primary) and `setup primary` (a 32 point primary button with a 13 point semibold label and an optional 16 point arrow).

**Variants and sizes.** Axes `style` has `list` and `setup`, `placement` has `header`, `headerWithRule` and `footer`, and `barHeight` is in unzoomed points, 38 by default from `MuesliActionBar.height` and 36 for the chat history footer. In the list style `detailSymbol` adds a leading glyph beside the detail line, `toast` and `toastActionLabel` feed the toast through `MuesliNotice`, `notice` takes a standing view such as the formatting invitation, `allowsCompactActions` switches to a `ViewThatFits` layout that drops hints before the last action, `dropsSecondaryWhenTight` drops the secondary action first while keeping the primary action and Actions as the Dictionary bar does with Add word, `primaryEscapeHint` draws an Escape cancel hint beside the primary action and `primaryShortcut` chooses its key cap, with one height from `MuesliActionBar.height` at 38 points. In the setup style the height is 71 points from `MuesliActionBar.SetupMetrics`, and leading, quiet and primary actions can each be enabled or hidden.
**States.** Rest, hover, pressed, focused and disabled through the shared button styles. The toast announces updates frequently. The setup primary and quiet actions take their disabled look from the shared button style. The bar itself has no interaction state.

**Keyboard and accessibility.** Each action is a native button with the shortcut label appended to its accessibility label in the list style. Return runs the primary action, Ask opens Chat, Actions opens the panel, Escape closes it when the screen names Close. The setup style keeps every action a visible native button, so no onboarding action is reachable only through a shortcut menu. The bar names the screen through its count label in the list style.

**Usage.**

- Use the `list` style as the header of every list page: Meetings, Dictations, People, Time Turner, Vidshots, Dictionary, Templates, Models, Shortcuts and Insights. The dashboard draws it once for its list screens, along the top of the detail column.
- Use `footer` placement where the bar belongs to a floating surface or a document: global search, the meeting page and the chat history column.
- Pass the bar's placement to `MuesliActionPanelOverlay` so the Command-K panel drops from the header bar's Actions button, or rises over a footer bar.
- Use the `setup` style for the onboarding footer on every view.
- Use `MuesliNotice` for a toast or invitation inside the list bar.
- Use `MuesliActionPanel` for the full Command-K commands.

Swift: `MuesliActionBar(title:detail:detailSymbol:toast:toastActionLabel:onToastAction:notice:hintLabel:hintShortcut:onHint:secondaryLabel:secondaryShortcut:onSecondary:savedStatus:savedStatusShowsCheck:hintInk:primaryLabel:onPrimary:onAsk:onActions:onClose:closeLabel:actionsShortcut:style:placement:setupLeadingLabel:setupLeadingShowsArrow:setupLeadingEnabled:onSetupLeading:setupQuietLabel:setupQuietEnabled:onSetupQuiet:setupPrimaryLabel:setupPrimaryShowsArrow:setupPrimaryEnabled:onSetupPrimary:allowsCompactActions:barHeight:)` in `design-system/organisms/muesli-action-bar.swift`.

---

## Gallery

![Action bar gallery](../../../assets/screenshots/components/dark/action-bar.png)

## Source

- [`muesli-action-bar.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift)
