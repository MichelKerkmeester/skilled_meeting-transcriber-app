---
title: "Application menus"
description: "The app builds the macOS menu bar with the application menu and the Edit, View, Meeting and Window menus."
trigger_phrases:
  - "application menus"
  - "macos menu bar menus"
  - "edit menu"
  - "meeting menu"
  - "window menu"
version: 1.0.0.0
---

# Application menus

## 1. OVERVIEW

The app builds the macOS menu bar with the application menu and the Edit, View, Meeting and Window menus.

Every user meets these menus in the menu bar. Their commands open Settings, move between dashboard tabs, present the search field and act on the meeting in progress.

---

## 2. HOW IT WORKS

`applicationDidFinishLaunching` calls `installStandardEditMenu`. That method asks `standardMenus` for a main menu and a window menu, then assigns them to `NSApp.mainMenu` and `NSApp.windowsMenu`. The application menu opens with "About Skilled Transcriber", "What's New in Skilled Transcriber" and "Check for Updates…", then "Settings…" with the comma key equivalent in its own group, the system Services submenu, the hide commands and the quit command. About opens the About page in the Settings page.

The Edit menu holds "Undo", "Redo", "Cut", "Copy", "Paste", "Delete", "Select All" and "Find". "Find" calls `find(from:everywhere:)` with the window that has the keyboard, the same route the Command-F key takes. In the dashboard it opens the find bar of a meeting with a transcript, the settings search on the Settings page or the global search. In the chat window it opens Find in chat. With no app window in front it opens the dashboard and its global search. `validateMenuItem` disables it while a sheet, the terminal or another window with no search has the keyboard (`findOwner`), so it never pulls the dashboard forward.

The View menu lists the sidebar rows in sidebar order with Command-1 to Command-8, so the first row takes Command-1 and a row moved in the sidebar takes the number of its new place. In the default order "Widgets" is Command-5, and "Dictations", "Insights" and "Chat" are Command-6, Command-7 and Command-8. These come from `SidebarShortcuts`, the list the sidebar rows show as hints, and the menu renumbers as soon as a drag saves a new order. "Dictations" and "Meetings" keep their own commands and every other row calls `openSidebarDestination`, which lands where the sidebar row would. Below a separator, "Hide Sidebar" or "Show Sidebar" toggles the dashboard sidebar with Control-Command-S, the macOS sidebar key, from `DashboardSidebarCommand`, which [Responsive sidebar overlay](sidebar-overlay.md) describes. `validateMenuItem` names it for the sidebar's current state and enables it only while the dashboard is the key window with no sheet attached and the sidebar is not hidden by compact quick notes. Below another separator it holds "Zoom In", "Zoom Out", "Actual Size" and a disabled "Zoom Level: N%" line, which [Main window zoom](zoom.md) describes. The Meeting menu stops the current recording with Command-period. Below a separator, "Stop and Discard Recording…" discards it after confirmation with Option-Command-period, and it is never an Option alternate of Stop. After a plain Stop it reads "Discard and Stop Processing…" until the meeting's notes are saved. The Window menu holds "Minimize", "Zoom", "Close Window" and "Bring All to Front". `validateMenuItem` disables "Stop Recording" unless a meeting records, and the discard item unless a meeting records or a stop can still be discarded, and both while a modal window or attached sheet is open. It also disables "Check for Updates…" while `updaterController` is nil.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/app-delegate.swift` | Handler | line 327: standardMenus declares the menu tree with its titles and key equivalents |
| `native/sources/native-app/controller.swift` | Handler | Runs what the menu commands ask for: opens Settings, the dashboard tabs and the search field, starts the latest feature tour, checks for updates and stops or discards a meeting |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/standard-menu-shortcut-tests.swift` | Automated test | Checks the View, Window and Meeting items with their key equivalents. Checks that meeting commands stay disabled behind a sheet |
| `native/tests/transcriber-tests/sidebar-layout-tests.swift` | Automated test | Checks that Command-1 to Command-8 each name one destination and that the View menu binds every one |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/app-menus.md`
- Origin: fork-changed (raycast-layout-search-sidebar)

Related references:
- [whats-new.md](whats-new.md) - The item that starts the latest feature tour
- [updates.md](updates.md) - The item that runs an update check
