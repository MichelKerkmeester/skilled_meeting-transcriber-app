#### Sidebar

The dashboard sidebar: brand mark, app title, collapse toggle, a search row, section headers and rows for the library destinations, folders and capture actions. Tier 1, a single component. Follows Raycast's sidebar and macOS source list.

**Anatomy.** Slots: brand mark, title, toggle, search, section header, row, folder row, folder disclosure, count, shortcut hint, recording dot, update badge and settings row. `SidebarToggleButton` draws the collapse control.

**Variants and sizes.** One axis, `presentation`, with `inline`, `rail` and `overlay`. Inline is the desktop column, rail is the compact collapsed strip and overlay is the narrow window sheet. `DashboardSidebarPresentation` and `DashboardSidebarCommand` hold the model. The Settings row at the foot reserves the icon column and the whole Settings label, then draws the `MuesliUpdateBadge` label size while it fits and its indicator size before the label could wrap. Destination rows share one fixed trailing column for their count and the shortcut hint, so revealing the hint on hover or keyboard focus never shifts the row. A New tag retires for good after its destination is visited.

**States.** Rest, hover, pressed, focused, selected and disabled. The selected row uses the sidebar feedback fill and the selected trait. Recording marks use the coral dot and update marks use the badge.

**Keyboard and accessibility.** Rows are native buttons with the button role and selected trait. Arrow navigation follows the sidebar order. Command-K offers the same destinations and the toggle shortcut folds the column. The rail toggle keeps a 26 point target, rail rows keep named tooltips with their Show or Hide sidebar Control-Command-S hint, and keyboard focus draws the shared 2 point focus ring. VoiceOver reads sections as headers, counts with their labels and update availability on the Settings row.

**Usage.**

- Use `SidebarView` once in the dashboard.
- Use `DashboardSidebarOverlay` for the overlay presentation in narrow windows.

Swift: `SidebarView(appState:controller:isCollapsed:)` in `sidebar-view.swift`.

---

## Gallery

![Sidebar gallery](../../../assets/screenshots/components/dark/sidebar.png)

## Source

- [`sidebar-view.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift)
