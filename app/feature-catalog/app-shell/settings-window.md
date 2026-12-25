---
title: "Settings page and panes"
description: "Settings, Models, Shortcuts and About are one regular page in the main window with its own section navigation, a search over every setting and shortcut, section back and forward history and deep links that land on the right section."
trigger_phrases:
  - "settings page and panes"
  - "settings panes"
  - "settings screen"
  - "open settings"
  - "settings page"
version: 1.2.0.0
---

# Settings page and panes

## 1. OVERVIEW

Settings, Models, Shortcuts and About are one regular page in the main window with its own section navigation, a search over every setting and shortcut and section back and forward history.

A person opens it with Command-comma, the "Settings…" item of the app menu or the menu bar menu, the Settings row at the foot of the sidebar, or a link from another screen, such as "Connect a provider…" in Chat's model picker. The Settings row behaves like any other destination and is selected while the page is open.

---

## 2. HOW IT WORKS

The Settings page fills the main window's content area beside the sidebar. Its first row is the Settings header (`TranscriberActionBar`): the gear and "Settings" on the left, then Find with Command-F, Ask with Command-J and Actions with Command-K on the right. Find focuses the page's search. Actions opens the shared action panel under the button with a filter field, Find in settings, Zoom In, Zoom Out and Actual Size with their keys, and the eight sections with the open one checked. It is the only Actions button on the screen and the only owner of Command-K (`SettingsPanelLogic`): Models and Shortcuts list their own commands first in the same panel (`settingsSectionActions`), and keep their direct actions, such as Record shortcut or Set active, on their own bar. Ask stands in this header alone. The button and Command-J open the separate chat window with its history sidebar from every section, and both rest while a shortcut is recorded. One part of the page takes the list keys at a time (`SettingsKeyOwner`): the open panel, else a running search, else the open section. Opening the panel closes Jump to section on Meetings, and Command-K stays with the recorder while a shortcut is recording. Command-F, the header's Find and the panel's Find in settings share one route (`settingsSearchFocusRequest`) that closes the open panel or Jump to section and puts the caret in the page's search. The panel gives the caret back as it closes: to the page's search while a search runs, else to the field that held it (`SettingsCaretKeeper`), such as a field of the open section or an empty settings search. Shortcuts gives it to the page's search when no field held it, and a recording the panel started keeps the caret out of every field. Find, Actions and a click in a search field end a running shortcut recording, which would otherwise keep every key (`cancelShortcutCapture`). The main window's key monitor sends Command-F to the page's search while Settings is open, and Shift-Command-F still opens the global search, so the sidebar's Search row and the icon rail's tooltip show no key there. Under the header a full-width search header holds the search field, styled like the header above it on the page surface behind a hairline. The field takes the width and the edges of the column under it. The page draws its eight sections, "General", "Dictation", "Meetings", "Appearance", "Experimental", "Models", "Shortcuts" and "About" (`SettingsTab`), in one of two ways chosen from the main window's width (`SettingsPageMetrics.usesList`). From a 1024 point window, compared in logical points so a zoom step can cross it, they form a 208 point side list of rows beside the open section. Below 1024 points they form one row of equal header tabs, an icon over a short label, above the search header, and the row scrolls to the open tab when the tabs no longer fit. The open section sits on the selected fill. In the tab row a click, Left or Right, or Home or End opens a section at once, and the list wraps at its ends (`TranscriberToolbarTabs`). VoiceOver reads each tab's name and place, such as "Tab 6 of 8". The page reopens on the section it last showed, kept in UserDefaults under `settings.window.tab.v1`, and a missing or unknown value opens "General". `SettingsSectionHistory` keeps the back and forward stacks behind the computed `appState.selectedSettingsTab`, so every section move, deep link and search hit is a history step. The mouse back and forward buttons and the trackpad swipe on the page call `settingsPageBack` and `settingsPageForward`, and at the ends of the sections they step the app-wide page history.

The search field in the full-width search header searches the settings index and the Shortcuts table at once (`SettingsWindowSearch`). Escape clears a query in the field. `SettingsSearchIndex` holds every heading with every visible row under it, and each row carries its label, its gray description and the id of the `TranscriberSetting` definition its control draws. A row matches when every typed word is in its label, its description, its definition's own label, its section heading or its page, so "floating" finds "Keep visible when idle" through the definition label "Always show floating indicator". While a search runs, each section tab shows how many hits it holds as a small count on its glyph and each side list row shows its count, a tab with none dims, and the page gives way to the matching settings under their headings, each group in a card with its live controls and the typed words tinted, then the matching shortcuts with their keys. Up and Down move the selected result through every hit in display order (`SettingsResultTarget`), and Return or the Go to setting hint opens it. Models and Shortcuts filter their own rows from this field and list the other matches after them. A counted section in the navigation moves the selection to that section's first hit and keeps the query, and from Models or Shortcuts, where the section's own rows show, it also opens that section, and Back to results in the search header restores the last query after a hit opened its section. A setting opens its section scrolled to its heading, and a shortcut opens the Shortcuts section filtered to the query with its row selected. Escape clears a query. With nothing found the page shows "No settings found", "Try another word or clear your search." and a Clear search button. A query prints a named header with the query in quotes and its record count, such as `“micro” 1 result`, the Go to setting hint with its Return cap while a hit can open, and the Clear hint with its Escape cap, one source group heading with its tab path and count for every matching group, and quieter unused space instead of an unrelated tab. The first hit draws the same definition and control as its tab: a blocked permission names the actual missing grant with one Review access action, and a model row shows its readable value with View local models. Shortcut results carry scope, On or Off availability, key cap and parent group, and matching includes the parent group name. The shortcut search uses the shared search highlight, and the header total and source group headings count result records (`7 results`, `path · N`). The Shortcuts table highlights matching row titles, and its action bar reads `N of M shortcuts` while filtered. Settings rows, search hits and shortcut rows draw the setting control's label reason and inline Review access recovery slots from the same canonical definition, and the shared `TranscriberSettingControl` reads `TranscriberSettingAvailability` for the reason and recovery action in the label column.

Every caller opens the page through one route, `openSettings(_:anchor:source:)` on the controller. It selects the section, the pane or the Models category the caller names, the heading to scroll to and the main window's Settings page, and records the move in the section history. Chat's "Connect a provider…" opens the "Meetings" section at "Meeting summaries", with Chat named as the source. The meeting page's "Configure … in Settings…" does the same. The iCloud button opens "General" at "iCloud sync", and App formatting opens "Dictation" at "App formatting". A permission request opens "General" at the permissions section, and "Choose Model…" opens "Models" on Cleanup or Quill. The View menu, a saved state and `transcriber-cli ui navigate` still name `settings`, `models`, `shortcuts` and `about`, and each opens the Settings page on its section, Settings on the last one. Command-comma keeps opening the page on its last section.

The sidebar keeps the main pages and draws the Settings row at the foot of the column behind a hairline. The row is selected while the Settings page is open and shows Command-comma under the pointer. An available app update shows a text-only Update capsule and a downloaded app update shows Ready. Otherwise a pending cleanup-model update shows Update, with the app update winning when both exist. The badge opens the page on "About" or on "Models" at Cleanup, and the section navigation marks the same section with a dot.

### Panes

Each Settings pane opens with the section's name as its title over a stack of `settingsSection` groups, drawn as the form in cards (`SettingsGroupStyle.formCard`): an 11 point semibold gray heading over one raised card of 46 point rows, a 14 point label left and the control right, with a hairline between rows. The groups sit in a centred column that stops at 784 points. Until the first model availability scan lands, a pane keeps its title and shows a loading placeholder of heading and row bars in cards (`SettingsFormSkeleton`) instead of rows whose availability is not known yet, and VoiceOver hears "Loading settings". Bounded controls stack under their labels when the form column is narrower than 540 points. "General" holds "Startup" with "Launch at login" and "Open dashboard on launch", iCloud sync, permissions, "Local storage" and "Data". "Appearance" holds the recording indicator and the appearance settings, including "Menu bar icon". "Dictation" holds transcription, cleanup, "App formatting" and advanced rows. "Meetings" holds meeting context, summaries, notes, recording, export, notifications, calendars and advanced rows. "Experimental" holds Computer Use, Quill and Cotypist. The "Transcription" section of the "Meetings" pane also holds "Remember voices", "Name speakers automatically" and "Show live speaker names", after "Identify in-room speakers". The Meeting summaries section places the summary provider, an amber warning notice naming the provider and the data that may leave this Mac (transcripts, notes and participant names) and the Meeting context state above the provider credentials, and the notice updates live when the provider or context changes. The Meetings title stays "Meetings" whatever group shows and carries a Jump to section trigger that opens a TranscriberActionPanel section list with the last chosen section checked, moves focus to the chosen heading and restores trigger focus on Escape. The mic bleed threshold reads as a percent with one explanation nested under its filter, and muted apps sit under a Muted apps disclosure with its count and positive selection wording. The "Models" tab draws the Models list with its own "Search models…" field and category chip, and the "Shortcuts" and "About" sections draw their screens unchanged.

A status line under a Settings menu ends on the control's right edge, the word and then its button. A warning stands in the page's fixed head, and a found history row carries Clear… with the same question as the form. Past a 1920 window the section list and its page stand centred as one group.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/settings-page.swift` | Handler | line 611: SettingsPageView draws the Settings header, the side list or header tabs, the search header, the open section and the search results |
| `native/sources/native-app/settings-page.swift` | Shared | line 139: SettingsPageMetrics holds the side list width, the 784 point form column and the 1024 point threshold |
| `native/sources/native-app/settings-page.swift` | Shared | line 571: SettingsResultTarget orders every search hit for Up, Down and Return |
| `native/sources/native-app/settings-page.swift` | Shared | line 17: SettingsTab lists the eight sections and maps a destination and a moved main window page to its section |
| `native/sources/native-app/settings-page.swift` | Shared | line 379: SettingsSectionHistory keeps the section back and forward stacks |
| `native/sources/native-app/settings-page.swift` | Shared | line 427: SettingsWindowSearch searches the settings index and the Shortcuts table and counts hits per section |
| `native/sources/native-app/design-system/molecules/toolbar-tabs.swift` | Shared | line 162: TranscriberToolbarTabs draws the tab list with its keys, badges and VoiceOver reading |
| `native/sources/native-app/controller.swift` | Handler | line 7550: openSettings is the one route into the Settings page for every caller, and settingsPageBack and settingsPageForward step its section history |
| `native/sources/native-app/settings-section-list.swift` | Shared | line 468: open selects the section, pane, Models category and heading of a destination and asks the Settings page to come forward |
| `native/sources/native-app/settings-view.swift` | Handler | line 156: SettingsView draws the selected pane content in the form and the speaker rows of the "Transcription" section |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 91: add defines `speaker_voice_memory` with the label "Remember voices", plus `speaker_auto_naming` and `speaker_live_names` after it |
| `native/sources/native-app/design-system/organisms/setting-row.swift` | Shared | Draws a settings row and group in the card, the form or the form in cards style |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | line 1548: settingsFootItem draws the Settings row at the foot of the sidebar with its selected state and update badge |
| `native/sources/native-app/app-state.swift` | Shared | Declares `SettingsPane`, `selectedSettingsPane`, `selectedSettingsTab`, `settingsSectionHistory` and the Settings page presenter |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/settings-window-tests.swift` | Automated test | Suites "Settings page tabs", "Settings page routing", "Settings page search" and "Toolbar tabs keyboard": section order, destination and moved page mapping, the last section store, deep links that open the page on their section, section history, the update badge route, the page section navigation, the 1024 point threshold, the result order and the results header copy |
| `native/tests/transcriber-tests/computer-use-settings-tests.swift` | Automated test | Checks that Settings opens without changing the main page and that a permissions request returns to the general pane |
| `native/tests/transcriber-tests/settings-section-list-tests.swift` | Automated test | Checks the row-level search matches by label, description and definition label, the page hit counts, that every indexed setting id names a definition, opening a result in the window, that the index names every heading and row label, and the form row height |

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
