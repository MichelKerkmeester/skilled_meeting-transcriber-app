---
title: "Sidebar navigation"
description: "The sidebar lists the app screens and the meeting folders and changes the screen when a person selects a row."
trigger_phrases:
  - "sidebar navigation"
  - "dashboard sidebar"
  - "meeting folders sidebar"
  - "collapse sidebar"
version: 1.0.0.0
---

# Sidebar navigation

## 1. OVERVIEW

The sidebar lists the app screens and the meeting folders and changes the screen when a person selects a row.

A person uses it inside the dashboard window. It can collapse to a narrow rail of icons.

---

## 2. HOW IT WORKS

The expanded sidebar is 196 points wide and keeps the titlebar's height clear for the traffic lights. A screen that opens on a 48 point bar runs up to the window's top edge beside it, every other screen keeps that strip clear, and the strips move the window. It shows the coral diamond logo and the "muesli" name, with no greeting, then a "Search" row that opens the global search panel and shows its Command-F key cap. Rows are 28 points high (`SidebarMetrics.rowHeight`), one point apart, with 13 point labels, under small gray headers in sentence case from `SidebarSection`: "Library" holds "Meetings", "People" and "Dictionary", "Capture" holds "Time Turner", "Dictations" and "Vidshots", and "App" follows straight after with "Chat" and "Terminal", which open the chat window. One "Settings" row sits at the foot of the column behind a hairline and opens the separate Settings window, which holds Settings, Models, Shortcuts and About. It is never the selected page, shows Command-comma under the pointer and carries the "Update" badge when the app or a cleanup model has an update. `SidebarOrder.sections` keeps the saved order inside each section, so "People" still follows "Meetings". Chat keeps its place in the saved order, so an order saved before it moved stays valid, and draws in the App section, where rows are fixed. The Timeline row is gone, since its list lives in Meetings: a saved order that names it drops it and keeps the other rows in order.

A row shows a gray count on its right where it has one: "Meetings" counts every meeting, each folder counts its own, "Dictations" counts the dictations and "Dictionary" its words. With the pointer over a row, the row shows the View menu key that opens it in place of its count, and its tooltip names the key. The keys count the rows from the top as the sidebar draws them, Command-1 to Command-9, so a row that moves takes the number of its new place. In the default order that is Library's "Meetings", "People" and "Dictionary", then Capture's "Time Turner", "Dictations" and "Vidshots", then "Chat", eight keys in all. "Settings" keeps Command-comma. `SidebarShortcuts` derives the keys from the saved order and the View menu is rebuilt from the same list whenever that order changes, so a hint always names a key that works. The "New" tags on "Time Turner", "Vidshots" and "Chat" stay until the screen is first opened and use the neutral gray tag, not the accent.

The "Meetings" row opens the whole library and carries its folders indented under it, each with its meeting count and a disclosure chevron for subfolders. With the pointer over the row, its count gives way to a chevron that folds the folders away and a plus button that creates a folder named "New Folder" and opens its rename field. A folder context menu offers "New Subfolder", "Rename" and "Delete", plus "Move to Top Level" on a subfolder.

Selecting a row sets `appState.selectedTab`. Meetings and Chat route through controller methods such as `showMeetingsHome` and `showMeetingChatIndex`. The "People" row is a plain row, so it only sets `appState.selectedTab`. `SidebarToggleButton` collapses the sidebar to an icon rail, which keeps the screen icons in section order, their keys in the tooltips, and the search button. The column keeps its pinned leading edge, so no row is clipped on the left.

While a meeting records, the "Meetings" row carries a red dot and the time since the capture started, or an amber dot alone while the capture is paused, read to VoiceOver as "Recording paused", and the collapsed rail shows the dot on the "Meetings" icon because the rail has no room for the time. Selecting the row or the icon during a recording calls `openActiveMeetingNotes` and brings the live meeting back instead of leaving it for the list, so the row never hides the meeting that is still running.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/sidebar-view.swift` | Handler | line 35: SidebarView draws the expanded and collapsed sidebar and routes row selections |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Places the sidebar beside the detail content, shows the People page for the "People" row and toggles its collapsed state |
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
