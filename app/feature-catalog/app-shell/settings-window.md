---
title: "Settings window and panes"
description: "Settings, Models, Shortcuts and About open in one separate window with a toolbar of tabs and a search over every setting and shortcut, closed with Escape or Command-W."
trigger_phrases:
  - "settings window and panes"
  - "settings panes"
  - "settings screen"
  - "open settings"
  - "settings window"
version: 1.1.0.0
---

# Settings window and panes

## 1. OVERVIEW

Settings, Models, Shortcuts and About open in one separate window with a toolbar of tabs and a search over every setting and shortcut, closed with Escape or Command-W.

A person opens it with Command-comma, the "Settings…" item of the app menu or the menu bar menu, the Settings row at the foot of the sidebar, or a link from another screen, such as "Connect a provider…" in Chat's model picker. The main window keeps its page behind it, and the window comes forward when it is already open.

---

## 2. HOW IT WORKS

The window is 940 by 640 points at 100 percent zoom. It follows the main window's zoom and grows with it, never below that size and never past 90 percent of the screen, and it centres on the screen of the window in front. Minimize and zoom are dimmed, since every setting applies at once. Its toolbar holds eight tabs, an icon over a short label: "General", "Dictation", "Meetings", "Appearance", "Experimental", "Models", "Shortcuts" and "About" (`SettingsTab`). The open tab sits on the selected fill. A click, Left or Right, or Home or End opens a tab at once, and the list wraps at its ends (`MuesliToolbarTabs`). VoiceOver reads each tab's name and place, such as "Tab 6 of 8". The window title follows the tab. The window reopens on the tab it last showed, kept in UserDefaults under `settings.window.tab.v1`, and a missing or unknown value opens "General".

Escape or Command-W closes the window. Escape travels the responder chain, so a page that takes it first keeps it: the shortcut recorder cancels a recording, a list clears its own search and an open action panel closes. The red button closes it too.

The search field at the toolbar's trailing edge searches the settings index and the Shortcuts table at once (`SettingsWindowSearch`). `SettingsSearchIndex` holds every heading with every visible row under it, and each row carries its label, its gray description and the id of the `MuesliSetting` definition its control draws. A row matches when every typed word is in its label, its description, its definition's own label, its section heading or its page, so "floating" finds "Keep visible when idle" through the definition label "Always show floating indicator". While a search runs, each tab shows how many hits it holds as a small count on its glyph, a tab with none dims, the title reads "Search", and the page gives way to the matching settings under their headings, each with its live control and the typed words tinted, then the matching shortcuts with their keys. Return opens the first hit. A setting opens its tab scrolled to its heading, and a shortcut opens the Shortcuts table filtered to the query with its row selected. Escape clears a query, and a second Escape closes the window. With nothing found the page shows "No matching settings" and a Clear search action. A query prints a named header with the result total, the title Return opens and a Clear hint, one source group heading with its tab path and count for every matching group, and quieter unused space instead of an unrelated tab. The first hit draws the same definition and control as its tab: a blocked permission names the actual missing grant with one Review access action, and a model row shows its readable value with View local models. Shortcut results carry scope, On or Off availability, key cap and parent group, and matching includes the parent group name. The shortcut search uses the shared search highlight and reports its filtered row count through `MuesliMatchCount`, while the header total, source group headings and Shortcuts footer count result records (`7 results`, `path · N`, `N shortcuts`). The Shortcuts table highlights matching row titles and shows the filtered count beside the search field. Settings rows, search hits and shortcut rows draw the setting control's label reason and inline Review access recovery slots from the same canonical definition, and the shared `MuesliSettingControl` reads `MuesliSettingAvailability` for the reason and recovery action in the label column.

Every caller opens the window through one route, `openSettings(_:anchor:source:)` on the controller. It selects the tab, the pane or the Models category the caller names and the heading to scroll to, and it never changes the main window's page. Chat's "Connect a provider…" opens the "Meetings" tab at "Meeting summaries", with Chat named as the source. The meeting page's "Configure … in Settings…" does the same. Time Turner opens "Experimental" at "Time Turner", the iCloud button "General" at "iCloud sync", and App formatting "Dictation" at "App formatting". A permission request opens "General" at the permissions section, and "Choose Model…" opens "Models" on Cleanup or Quill. The View menu, a saved state and `muesli-cli ui navigate` still name `settings`, `models`, `shortcuts` and `about`, and each opens the window on its tab, Settings on the last one.

The sidebar keeps the main pages only. Its App group holds "Chat" and "Terminal", which open the chat window, and one "Settings" row sits at the foot of the column behind a hairline. That row is never the selected page and shows Command-comma under the pointer. When the app update is waiting, or a cleanup model has an update, the row carries the "Update" badge and opens the window on "About" or on "Models" at Cleanup. The toolbar marks the same tab with a dot.

### Panes

Each Settings pane is a stack of `settingsSection` groups, drawn as the form style: an 11 point semibold gray heading over 46 point rows, a 14 point label left and the control right, with a hairline under each row. Bounded controls stack under their labels when the form column is narrower than 540 points. "General" holds "Launch at login", "Open dashboard on launch", iCloud sync, permissions, "Local storage" and "Data". "Appearance" holds the recording indicator and the appearance settings, including "Menu bar icon". "Dictation" holds transcription, cleanup, "App formatting" and advanced rows. "Meetings" holds meeting context, summaries, notes, recording, export, notifications, calendars and advanced rows. "Experimental" holds Vidshot, Time Turner, Computer Use, Quill and Cotypist. The "Transcription" section of the "Meetings" pane also holds "Remember voices", "Name speakers automatically" and "Show live speaker names", after "Identify in-room speakers". The Meeting summaries section places the summary provider, an amber warning notice naming the provider and the data that may leave this Mac (transcripts, notes and participant names) and the Meeting context state above the provider credentials, and the notice updates live when the provider or context changes. The Meetings header carries a Jump to section trigger that opens a MuesliActionPanel section list, moves focus to the chosen heading and restores trigger focus on Escape. The mic bleed threshold reads as a percent with one explanation nested under its filter, and muted apps sit under a Muted apps disclosure with its count and positive selection wording. The "Models" tab draws the Models list with its own "Search models…" field and category chip, and the "Shortcuts" and "About" tabs draw their screens unchanged.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/settings-window.swift` | Handler | line 622: SettingsWindowController builds the 940 by 640 point window, follows the zoom, keeps the last tab and closes on Escape |
| `muesli-native/sources/muesli-native-app/settings-window.swift` | Shared | line 275: SettingsWindowContent draws the toolbar of tabs, the search field, the open tab and the search results |
| `muesli-native/sources/muesli-native-app/settings-window.swift` | Shared | line 18: SettingsTab lists the eight tabs and maps a destination and a moved main window page to its tab |
| `muesli-native/sources/muesli-native-app/settings-window.swift` | Shared | line 182: SettingsWindowSearch searches the settings index and the Shortcuts table and counts hits per tab |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-toolbar-tabs.swift` | Shared | line 87: MuesliToolbarTabs draws the tab list with its keys, badges and VoiceOver reading |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7070: openSettings is the one route into the window for every caller |
| `muesli-native/sources/muesli-native-app/settings-section-list.swift` | Shared | line 400: open selects the tab, pane, Models category and heading of a destination and asks the window to come forward |
| `muesli-native/sources/muesli-native-app/settings-view.swift` | Handler | line 97: SettingsView draws the selected pane content in the form and the speaker rows of the "Transcription" section |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Shared | line 92: add defines `speaker_voice_memory` with the label "Remember voices", plus `speaker_auto_naming` and `speaker_live_names` after it |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-setting-row.swift` | Shared | Draws a settings row and group in the card or the form style |
| `muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | Handler | line 548: settingsFootItem draws the Settings row at the foot of the sidebar with its update badge |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | Declares `SettingsPane`, `selectedSettingsPane`, `selectedSettingsTab` and the window presenter |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/settings-window-tests.swift` | Automated test | Suites "Settings window tabs", "Settings window routing", "Settings window search" and "Toolbar tabs keyboard": tab order, destination and moved page mapping, the last tab store, deep links that leave the main page alone, the update badge route, Escape, the title, the zoomed size, the search hits per tab and the tab keys |
| `muesli-native/tests/muesli-tests/computer-use-settings-tests.swift` | Automated test | Checks that Settings opens without changing the main page and that a permissions request returns to the general pane |
| `muesli-native/tests/muesli-tests/settings-section-list-tests.swift` | Automated test | Checks the row-level search matches by label, description and definition label, the page hit counts, that every indexed setting id names a definition, opening a result in the window, that the index names every heading and row label, and the form row height |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/settings-window.md`
- Origin: fork-changed (settings-modal)

Related references:
- [launch-at-login.md](launch-at-login.md) - The login item switch in the General pane
- [menu-bar-menu.md](menu-bar-menu.md) - The menu that opens Settings
- [sidebar.md](sidebar.md) - The Settings row at the foot of the sidebar
- [shortcuts-screen.md](shortcuts-screen.md) - The Shortcuts tab
- [about-screen.md](about-screen.md) - The About tab
- [models-page.md](../transcription-models/models-page.md) - The Models tab
- [voice-memory.md](../meeting-recording/voice-memory.md) - The "Remember voices" setting that keeps the voice samples
