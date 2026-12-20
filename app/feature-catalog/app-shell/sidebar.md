---
title: "Sidebar navigation"
description: "The sidebar lists the app screens and the meeting folders and changes the screen when a person selects a row."
trigger_phrases:
  - "sidebar navigation"
  - "dashboard sidebar"
  - "meeting folders sidebar"
  - "insights sidebar row"
  - "collapse sidebar"
version: 1.0.0.0
---

# Sidebar navigation

## 1. OVERVIEW

The sidebar lists the app screens and the meeting folders and changes the screen when a person selects a row.

A person uses it inside the dashboard window. It can collapse to a narrow rail of icons. Below the compact breakpoint the sidebar starts as the rail and opens the full sidebar as a dismissable overlay above the detail, as the responsive sidebar overlay entry describes.

---

## 2. HOW IT WORKS

The expanded sidebar is 196 points wide and keeps the titlebar's height clear for the traffic lights. A screen that opens on a 48 point bar runs up to the window's top edge beside it, every other screen keeps that strip clear, and the strips move the window. It shows the coral diamond logo and the "muesli" name, with no greeting, then a "Search" row that opens the global search panel and shows its Command-F key cap. Rows are 28 points high (`SidebarMetrics.rowHeight`), one point apart, with 13 point labels, under small gray headers in sentence case from `SidebarSection`: "Library" holds "Meetings", "Templates", "People" and "Dictionary", "Capture" holds "Time Turner", "Dictations", "Vidshots" and "Insights", and "App" follows straight after with "Chat" and "Terminal", which open the chat window. One "Settings" row sits at the foot of the column behind a hairline and opens the Settings page in the main window like any other destination, so it is selected while that page is open. It shows Command-comma under the pointer and carries the "Update" badge when the app or a cleanup model has an update. `SidebarOrder.sections` keeps the saved order inside each section, so "People" still follows "Meetings". Chat keeps its place in the saved order, so an order saved before it moved stays valid, and draws in the App section, where rows are fixed. The Timeline row is gone, since its list lives in Meetings: a saved order that names it drops it and keeps the other rows in order.

A row shows a gray count on its right where it has one: "Meetings" counts every meeting, each folder counts its own, "Dictations" counts the dictations and "Dictionary" its words. With the pointer over a row, the row shows the View menu key that opens it in place of its count, and its tooltip names the key. The keys count the rows from the top as the sidebar draws them, Command-1 to Command-9, so a row that moves takes the number of its new place. In the default order that is Library's "Meetings", "Templates", "People" and "Dictionary", then Capture's "Time Turner", "Dictations", "Vidshots" and "Insights" (Command-8), then "Chat", nine keys in all. "Settings" keeps Command-comma. `SidebarShortcuts` derives the keys from the saved order and the View menu is rebuilt from the same list whenever that order changes, so a hint always names a key that works. The "New" tags on "Time Turner", "Vidshots" and "Chat" stay until the screen is first opened and use the neutral gray tag, not the accent. A saved order from before Insights keeps its arrangement and gains Insights once at the end of Capture.
The Settings row at the foot reserves the icon column and the whole "Settings" label, then draws `MuesliUpdateBadge` beside it. The badge is the compact Mist capsule with an arrow and the word Update in primary ink, and it drops to its indicator size with the arrow alone before the label could wrap or truncate. The row announces the waiting update through its accessibility value and tooltip while keeping the same Settings destination. Counts and shortcut hints share one fixed trailing column (`SidebarRowAccessory.trailingColumnWidth`), so revealing the key on pointer hover or keyboard focus never moves the row, and the same hint shows on both. A New tag retires for good after its destination is visited.


The "Meetings" row opens the whole library and carries the nested, collapsible folder tree indented under it, each folder with its meeting count and a disclosure chevron for subfolders. With the pointer over the row, its count gives way to a chevron that folds the tree away and a plus button that creates a folder named "New Folder" and opens its rename field. A folder click opens that folder in the browser through `controller.openFolderBrowser`, the selected folder takes the selected fill while the browser sits there, and the browser's column 1 keeps its own folders. A folder can be dragged to reorder its siblings through `FolderDropDelegate`, a dragged meeting can be dropped on a folder to move it there, and a folder context menu offers "New Subfolder", "Rename" and "Delete", plus "Move to Top Level" on a subfolder. Renaming edits in place and Escape cancels the name. This tree was restored by operator decision after the merged browser had dropped it.

Selecting a row sets `appState.selectedTab`. Meetings, Chat and the Settings row route through controller methods such as `showMeetingsHome`, `showMeetingChatIndex` and `openSettings`, and a folder row also calls `openFolderBrowser`. The "People" row is a plain row, so it only sets `appState.selectedTab`. `SidebarToggleButton` collapses the sidebar to an icon rail, which keeps the screen icons in section order, their keys in the tooltips, and the search button. Its label reads Hide sidebar or Show sidebar and its tooltip adds the key, such as **Hide sidebar ⌃⌘S**. Control-Command-S does the same from anywhere in the dashboard window, through the View menu's **Show Sidebar** or **Hide Sidebar** item, and each dashboard page's Command-K panel ends with the same row and its key cap. `DashboardSidebarCommand` holds the key and the words for all of them. The column keeps its pinned leading edge, so no row is clipped on the left.

Below the compact breakpoint of 760 points at actual size, compared in unzoomed points like `usesCompactQuickNotes`, the sidebar starts as the 68 point icon rail whatever the regular collapse choice is. The rail's expand toggle opens the full 196 point sidebar as an overlay above the detail in a raised surface with a shadow and a scrim. The overlay closes on a click or tap outside it through `MuesliOverlayDismissLayer`, the collapse toggle, Escape, choosing a destination row, and the window growing past the breakpoint. The detail keeps its width and does not reflow. The regular collapse choice is remembered across the round trip. `DashboardSidebarPresentation` owns the mode, the regular choice and the overlay open state. See [sidebar-overlay.md](sidebar-overlay.md).

While a meeting records, the "Meetings" row carries a red dot and the time since the capture started, or an amber dot alone while the capture is paused, read to VoiceOver as "Recording paused", and the collapsed rail shows the dot on the "Meetings" icon because the rail has no room for the time. Selecting the row or the icon during a recording calls `openActiveMeetingNotes` and brings the live meeting back instead of leaving it for the list, so the row never hides the meeting that is still running.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | Handler | line 54: SidebarView draws the expanded and collapsed sidebar, its surface, toggle focus and row selections |
| `muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | Automated test | line 15: DesignReviewExperimentalTests covers the sidebar update row, count column, New tag retirement and overlay contract |
| `muesli-native/sources/muesli-native-app/design-system/atoms/muesli-update-badge.swift` | Shared | line 12: MuesliUpdateBadge draws the update capsule at its label and indicator sizes |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | line 114: DashboardContentLayout places the sidebar or the rail and compact overlay beside the detail content |
| `muesli-native/sources/muesli-native-app/dashboard-sidebar-presentation.swift` | Shared | line 41: DashboardSidebarPresentation owns the regular or compact mode, the remembered regular collapse choice and the compact overlay open state |
| `muesli-native/sources/muesli-native-app/design-system/organisms/dashboard-sidebar-overlay.swift` | Shared | line 26: DashboardSidebarOverlay draws the compact overlay scrim, raised panel, shadow, motion and accessibility region |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-overlay-dismiss-layer.swift` | Shared | line 38: MuesliOverlayDismissLayer consumes outside clicks and Escape for an in-window overlay |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Shared | Supplies the saved tab order, the drag and drop reorder modifiers, `SidebarSection` with the three headers, `SidebarShortcuts` with the View menu keys and `SidebarRowAccessory` with the count or key a row shows |
| `muesli-native/sources/muesli-native-app/new-feature-badge.swift` | Shared | `NewFeatureBadge` draws the gray "New" tag |
| `muesli-native/sources/muesli-native-app/app-delegate.swift` | Handler | Builds the View menu items from `SidebarShortcuts` |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | Provides the navigation methods for the meetings, chat and models rows, and `openSidebarDestination` for the View menu keys |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | Declares `DashboardTab` and `selectedTab` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/window-appearance-tests.swift` | Automated test | Hosts `SidebarView` with a long folder tree and checks `SidebarToggleButton` in the production dashboard |
| `muesli-native/tests/muesli-tests/sidebar-layout-tests.swift` | Automated test | Checks the sections and their saved order, drops and moves within a section, that every hint is a View menu key and the count or key a row shows |
| `muesli-native/tests/muesli-tests/responsive-sidebar-tests.swift` | Automated test | Checks the breakpoint at two zoom factors, the compact start state, the overlay open and close paths, wide memory and detail width |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/sidebar.md`
- Origin: fork-changed (people-page)

Related references:
- [sidebar-order.md](sidebar-order.md) - Changes the order of the sidebar rows
- [dashboard-window.md](dashboard-window.md) - The window that contains the sidebar
- [people-page.md](../meetings-library/people-page.md) - The People page that the "People" row opens
