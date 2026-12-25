---
title: "Dashboard window"
description: "The dashboard window holds every Skilled Transcriber screen in one resizable window and brings the app forward when it opens."
trigger_phrases:
  - "dashboard window"
  - "open Skilled Transcriber window"
  - "main Skilled Transcriber window"
  - "open dashboard"
version: 1.0.0.0
---

# Dashboard window

## 1. OVERVIEW

The dashboard window holds every Skilled Transcriber screen in one resizable window and brings the app forward when it opens.

A person meets it as the main app window. The sidebar and the selected screen live inside it.

---

## 2. HOW IT WORKS

`RecentHistoryWindowController` builds the window once. Later calls order the same window to the front. `buildWindow` creates a titled, closable, miniaturizable and resizable window with `fullSizeContentView`, sets the minimum content size from `DashboardWindowLayout` and hosts `DashboardRootView`. `DashboardFrameStore` saves the frame under `dashboard.window.frame.v1`. On reopen, `buildWindow` opens with `DashboardFrameStore.opening(saved:firstStart:screens:active:)`, returning the saved frame on its screen clamped inside the visible frame or centring the first-start size on the active screen when that screen is gone or too small.

Opening the window applies the one dark appearance through `applyAppearance`, which sets `TranscriberTheme.appKitAppearanceName` and the deep window background whatever macOS draws, calls `syncAppState` and activates the app. The controller counts open windows. `noteWindowOpened` switches the activation policy to `.regular` and `noteWindowClosed` returns it to `.accessory` when the last window closes.

A local key monitor hands Command-F to `find(from:everywhere:)`, which the "Find" menu item calls too. In this window `TranscriptFind.commandFTarget` picks the find bar of an open meeting that has a transcript to search, the settings search on the Settings page, and otherwise the global search panel. A popover or menu panel counts as the window it hangs from, and a sheet leaves the key alone. In the chat window the key opens Find in chat, and in any other titled window of the app it does nothing. The monitor stands aside while a shortcut is recorded, and it comes back each time a closed window reopens. A global search that is already open keeps the key. Shift-Command-F in this window always opens the global search panel. A meeting can open the window in the compact meeting presentation, where `DashboardWindowPlacement.compactTrailingFrame` places it at the top trailing corner of the screen. `applyThemeAppearance` reapplies that appearance without rebuilding the window.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/recent-history-window-controller.swift` | Handler | line 117: RecentHistoryWindowController builds the window, sets its placement and tracks open and close |
| `native/sources/native-app/recent-history-window-controller.swift` | Shared | `DashboardFrameStore` saves the window frame under `dashboard.window.frame.v1` and resolves the reopen frame |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Provides `DashboardRootView` and the `DashboardWindowLayout` size limits |
| `native/sources/native-app/controller.swift` | Handler | Opens the window and updates the activation policy for open and closed windows |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/window-appearance-tests.swift` | Automated test | Opens a live `RecentHistoryWindowController`, checks `DashboardWindowPlacement.compactTrailingFrame` against display frames and checks that the window stays dark while the app is set to the light appearance |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/dashboard-window.md`
- Origin: fork-changed (dark-only-raycast)

Related references:
- [sidebar.md](sidebar.md) - The navigation column inside the window
- [settings-window.md](settings-window.md) - The settings screen that fills the window
