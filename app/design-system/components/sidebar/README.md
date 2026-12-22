#### Sidebar

The dashboard sidebar: brand mark, app title, collapse toggle, a search row, section headers and rows for the library destinations, folders and capture actions. Tier 1, a single component. Follows Raycast's sidebar and macOS source list.

**Anatomy.** Slots: brand mark, title, toggle, search, section header, row, folder row, folder disclosure, count, shortcut hint, recording dot, update badge and settings row. `SidebarToggleButton` draws the collapse control, and the Settings-row update badge is the shared `TranscriberUpdateBadge` atom, drawn as its own button beside the Settings label. The Settings row is selected while the Settings page is open, keeps its label on one line beside the badge, and the badge reads About for an app update and Models for a cleanup model update through the shared `TranscriberUpdateBadge.Status` rule, which also feeds the row help, the collapsed dot and the VoiceOver value. The Meetings row carries the nested, collapsible folder tree with a folder click through `openFolderBrowser`, the selected folder highlight, folder rename and delete menus, folder reorder through `FolderDropDelegate` and meeting drops onto folders. The Capture section carries Insights with its chart glyph, label and numbered Command shortcut.

**Variants and sizes.** One axis, `presentation`, with `inline`, `rail` and `overlay`. Inline is the desktop column, rail is the compact collapsed strip and overlay is the narrow window sheet. `DashboardSidebarPresentation` and `DashboardSidebarCommand` hold the model. The Settings row at the foot reserves the icon column and the whole Settings label, then draws the `TranscriberUpdateBadge` label size while it fits and its indicator size before the label could wrap. Destination rows share one fixed trailing column for their count and the shortcut hint, so revealing the hint on hover or keyboard focus never shifts the row. A New tag retires for good after its destination is visited.

**States.** Rest, hover, pressed, focused, selected and disabled. The selected row uses the sidebar feedback fill and the selected trait. Recording marks use the coral dot, update marks use `TranscriberUpdateBadge` beside Settings, and the collapsed rail keeps its update dot from the same status value.

**Keyboard and accessibility.** Rows are native buttons with the button role and selected trait. Arrow navigation follows the sidebar order. Command-K offers the same destinations and the toggle shortcut folds the column. The rail toggle keeps a 26 point target, rail rows keep named tooltips with their Show or Hide sidebar Control-Command-S hint, and keyboard focus draws the shared 2 point focus ring. The Settings update badge is its own focus stop named View available update for an app update or View available model update for a model update, and its help names the same destination. VoiceOver reads sections as headers, counts with their labels and update availability on the Settings row.

**Usage.**

- Use `SidebarView` once in the dashboard.
- Use `DashboardSidebarOverlay` for the overlay presentation in narrow windows.
- Draw the Settings-row update with the shared `TranscriberUpdateBadge` atom and `TranscriberUpdateBadge.Status`, never a private badge copy.

Swift: `SidebarView(appState:controller:isCollapsed:)` in `sidebar-view.swift`.

---

## Gallery

![Sidebar gallery](../../../assets/screenshots/components/dark/sidebar.png)

## Source

- [`sidebar-view.swift`](../../../native/sources/native-app/design-system/organisms/sidebar-view.swift)
