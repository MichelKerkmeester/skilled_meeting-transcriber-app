---
title: "Status bar panel"
description: "The status item button opens the custom status panel, which opens the dashboard, controls meeting recording, switches models and reaches settings and updates."
trigger_phrases:
  - "menu bar menu"
  - "status bar menu"
  - "menu bar recording controls"
  - "switch dictation model from menu bar"
version: 1.0.0.0
---

# Status bar panel

## 1. OVERVIEW

The status item button opens the custom status panel, which opens the dashboard, controls meeting recording, switches models and reaches settings and updates.

A person clicks the menu bar icon to reach it. The menu is rebuilt each time it opens.

---

## 2. HOW IT WORKS

`StatusBarController` owns an `NSStatusItem` and opens the Menu panel List variant in the floating host on mouse down. `StatusPanelMenu` builds the root page and its pages from the live state each time it opens, and the panel refreshes while open when the recording state changes. `CalendarMenuMeetingPayload` carries a calendar event into its event page.

When `visibleUpcomingCalendarEvents` holds events, the root page starts with them. Events that start soon get a heading with the time until them, and later events are grouped by day under "Today", "Tomorrow" or a dated heading. Each event row opens a page with "Record meeting", a separator and "Hide from Today". Below the calendar section, the first row opens the dashboard. While a meeting records the recording block shows "Keep recording" during the call-end countdown, "Stop meeting recording" first, "Pause meeting recording" or "Resume meeting recording" and the screen recording controls, then "Stop and discard recording…" alone after a separator. `StatusBarRecordingRow` holds that order. Otherwise it shows "Start meeting recording" beside "Start Vidshot" when Vidshot is on, and "Discard and stop processing…" while a stopped meeting has not saved its notes.

Below those rows sit the "Recent dictations", "Dictation model", "Cleanup model", "Meeting summary backend" and "Time Turner" pages, each in sentence case with the chosen row marked in the mark column. "Recent dictations" copies a stored dictation through `copyRecentDictation`. The model pages change the active dictation, cleanup and meeting models through the controller. The bottom holds "Settings…", "What's New in Skilled Transcriber", "Check for updates…" and "Quit Skilled Transcriber". The panel uses no key caps and the original titles stay title case on the native menu bar menus.

### Settings

`showHotkeyInMenuBar` adds the dictation hotkey cue beside the icon. `showNextMeetingInMenuBar` adds the next meeting title later today. When the start is close, it also adds the time until it. A green capture dot appears while `ambientIndicatorActive` is true.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/status-bar-controller.swift` | Handler | line 44: StatusBarController owns the status item and rebuilds the menu each time it opens |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | Implements the dashboard, recording, model and settings actions that the menu items call |
| `muesli-native/sources/muesli-native-app/menu-bar-icon-renderer.swift` | Shared | Draws the status item image and builds the status title |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | Stores the `showHotkeyInMenuBar` and `showNextMeetingInMenuBar` preferences |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/qol-tests.swift` | Automated test | Checks the `showHotkeyInMenuBar` default and its JSON round trip |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/menu-bar-menu.md`
- Origin: upstream

Related references:
- [menu-bar-icon.md](menu-bar-icon.md) - Chooses the symbol that opens this menu
- [dashboard-window.md](dashboard-window.md) - The window that the top item opens
