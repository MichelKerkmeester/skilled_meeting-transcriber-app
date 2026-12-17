---
title: "Settings window and panes"
description: "The Settings screen groups the app settings into panes that a person chooses from a section list on the left, under a search field that finds a heading or a setting."
trigger_phrases:
  - "settings window and panes"
  - "settings panes"
  - "settings screen"
  - "open settings"
version: 1.0.0.0
---

# Settings window and panes

## 1. OVERVIEW

The Settings screen groups the app settings into panes that a person chooses from a section list on the left, under a search field that finds a heading or a setting.

A person opens it with the "Settings…" menu item. It fills the dashboard window and does not open a separate window.

---

## 2. HOW IT WORKS

The screen opens on a 48 point "Search settings…" field. Below it a 190 point section list lists `SettingsPane.allCases` with the titles "General", "Dictations", "Meetings", "Appearance" and "Experimental", then a "Models" heading with one "Models" row. A pane row opens that pane, and the Models row opens the Models screen on the category it last showed; a search result for a Models category opens the screen with that category's first model selected. The form beside the list draws each group as an 11 point semibold gray heading over 46 point rows, a 14 point label left and the control right, with a hairline under each row. When the list would leave the form under 320 points, as in the 520 point minimum window, the list gives way to a section menu at the right of the search field with the same panes and the Models row. Settings stays in the dashboard window; it does not open a window of its own on Command-comma.

Typing in the search field finds individual settings, not only pages. `SettingsSearchIndex` holds every heading with every visible row under it, and each row carries its label, its gray description and the id of the `MuesliSetting` definition its control draws. A row matches when every typed word is in its label, its description, its definition's own label, its section heading or its page, so "floating" finds "Keep visible when idle" through the definition label "Always show floating indicator". The labels come from the definitions the page already holds, never from a scan of the views. While a search runs, the left column lists only the pages that hold a match, each with its number of hits in gray, and the form gives way to only the matching rows, each under its heading and page, with the typed words tinted the way search excerpts are (`SettingsSearchResults`). A row found only through its definition's label shows that label as its gray line, so "floating" lists "Keep visible when idle" over "Always show floating indicator" with "floating" tinted (`SettingsSearchIndex.detail`). A found row carries its live control when its setting has a definition, and a click on the row opens its page scrolled to its heading. A section whose heading or page holds every word shows all its rows. Rows that repeat under each summary provider, such as "Account" and "Model", are found through their heading. With nothing found the form shows "No matching settings". Return or a click on a page opens it at its first matching heading. Escape or the clear button empties the field. Bounded controls still stack under their labels when the form column is narrower than 540 points.

The chosen pane lives in `selectedSettingsPane` of the app state. The view keeps its own copy of it, and `paneContent` switches on that copy. Changing the picker writes the pane back to app state, and a change from app state updates the picker. `showPermissionsSettings` selects the general pane and sets `requestsPermissionsSettings`, which scrolls to the permissions section.

### Panes

Each pane is a stack of `settingsSection` groups. "General" holds "Launch at login", "Open dashboard on launch", iCloud sync, permissions, "Local storage" and "Data". "Appearance" holds the recording indicator and the appearance settings, including "Menu bar icon". "Dictations" holds transcription, cleanup, "App formatting" and advanced rows. "Meetings" holds meeting context, notes, recording, export, notifications, calendars and advanced rows. "Experimental" holds Vidshot, Time Turner, Computer Use, Quill and Cotypist. The "Transcription" section of the "Meetings" pane also holds "Remember voices", "Name speakers automatically" and "Show live speaker names", after "Identify in-room speakers". "Remember voices" keeps one voice sample per speaker of a finished meeting. "Name speakers automatically" applies a name only when a voice clearly matches a known person, and "Show live speaker names" shows a provisional name on a system audio line while a meeting runs, and only when "Remember voices" is on at the start.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/settings-view.swift` | Handler | line 99: SettingsView draws the selected pane content in the form and the speaker rows of the "Transcription" section |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Shared | line 643: add defines `speaker_voice_memory` with the label "Remember voices", plus `speaker_auto_naming` and `speaker_live_names` after it |
| `muesli-native/sources/muesli-native-app/settings-section-list.swift` | Shared | Draws the search field and section list beside the form, holds `SettingsSearchIndex` and draws `SettingsSearchResults` |
| `muesli-native/sources/muesli-native-app/settings-row-layout.swift` | Shared | Draws a settings row and group in the card or the form style |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | Places `SettingsView` in the dashboard window for the settings tab |
| `muesli-native/sources/muesli-native-app/app-state.swift` | Shared | Declares `SettingsPane` and `selectedSettingsPane` |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | Opens the Settings screen and selects a pane for a permission request |
| `muesli-native/sources/muesli-native-app/preferences-window-controller.swift` | Handler | Opens the Settings screen through `openHistoryWindow` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/computer-use-settings-tests.swift` | Automated test | Sets `selectedSettingsPane` and checks that a permissions request returns to the general pane |
| `muesli-native/tests/muesli-tests/settings-section-list-tests.swift` | Automated test | Checks the section list order, the row-level search matches by label, description and definition label, the page hit counts, that every indexed setting id names a definition, opening a result, that the index names every heading and row label, and the form row height and section menu width |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/settings-window.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [launch-at-login.md](launch-at-login.md) - The login item switch in the General pane
- [menu-bar-menu.md](menu-bar-menu.md) - The menu that opens Settings
- [voice-memory.md](../meeting-recording/voice-memory.md) - The "Remember voices" setting that keeps the voice samples
