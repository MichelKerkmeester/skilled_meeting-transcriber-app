#### Sidebar

The dashboard sidebar: brand mark, app title, collapse toggle, a search row, section headers and rows for the library destinations, folders and capture actions. Tier 1, a single component. Follows Raycast's sidebar and macOS source list.

**Anatomy.** Slots: brand mark, title, toggle, search, section header, row, folder row, folder disclosure, count, shortcut hint, recording dot, update badge and settings row. `SidebarToggleButton` draws the collapse control, and the Settings-row update badge is the shared `MuesliUpdateBadge` atom, drawn as its own button beside the Settings label. The Settings row keeps its label on one line beside the badge, and the badge reads About for an app update and Models for a cleanup model update through the shared `MuesliUpdateBadge.Status` rule, which also feeds the row help, the collapsed dot and the VoiceOver value.

**Variants and sizes.** One axis, `presentation`, with `inline`, `rail` and `overlay`. Inline is the desktop column, rail is the compact collapsed strip and overlay is the narrow window sheet. `DashboardSidebarPresentation` and `DashboardSidebarCommand` hold the model.

**States.** Rest, hover, pressed, focused, selected and disabled. The selected row uses the sidebar feedback fill and the selected trait. Recording marks use the coral dot, update marks use `MuesliUpdateBadge` beside Settings, and the collapsed rail keeps its update dot from the same status value.

**Keyboard and accessibility.** Rows are native buttons with the button role and selected trait. Arrow navigation follows the sidebar order. Command-K offers the same destinations and the toggle shortcut folds the column. The Settings update badge is its own focus stop named View available update for an app update or View available model update for a model update, and its help names the same destination. VoiceOver reads sections as headers and counts with their labels.

**Usage.**

- Use `SidebarView` once in the dashboard.
- Use `DashboardSidebarOverlay` for the overlay presentation in narrow windows.
- Draw the Settings-row update with the shared `MuesliUpdateBadge` atom and `MuesliUpdateBadge.Status`, never a private badge copy.

Swift: `SidebarView(appState:controller:isCollapsed:)` in `sidebar-view.swift`.

---

## Gallery

![Sidebar gallery](../../../assets/screenshots/components/dark/sidebar.png)

## Source

- [`sidebar-view.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift)
