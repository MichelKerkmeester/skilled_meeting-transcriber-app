#### Sidebar

The dashboard sidebar: brand mark, app title, collapse toggle, a search row, section headers and rows for the library destinations, folders and capture actions. Tier 1, a single component. Follows Raycast's sidebar and macOS source list.

**Anatomy.** Slots: brand mark, title, toggle, search, section header, row, folder row, folder disclosure, count, shortcut hint, recording dot, update badge and settings row. `SidebarToggleButton` draws the collapse control.

**Variants and sizes.** One axis, `presentation`, with `inline`, `rail` and `overlay`. Inline is the desktop column, rail is the compact collapsed strip and overlay is the narrow window sheet. `DashboardSidebarPresentation` and `DashboardSidebarCommand` hold the model.

**States.** Rest, hover, pressed, focused, selected and disabled. The selected row uses the sidebar feedback fill and the selected trait. Recording marks use the coral dot and update marks use the badge.

**Keyboard and accessibility.** Rows are native buttons with the button role and selected trait. Arrow navigation follows the sidebar order. Command-K offers the same destinations and the toggle shortcut folds the column. VoiceOver reads sections as headers and counts with their labels.

**Usage.**

- Use `SidebarView` once in the dashboard.
- Use `DashboardSidebarOverlay` for the overlay presentation in narrow windows.

Swift: `SidebarView(appState:controller:isCollapsed:)` in `sidebar-view.swift`.

---

## Gallery

![Sidebar gallery](../../../assets/screenshots/components/dark/sidebar.png)

## Source

- [`sidebar-view.swift`](../../../muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift)
