---
title: "Shortcuts screen"
description: "The Shortcuts screen lists every shortcut of the app in one table grouped by prominent area headings and records a new key for a global shortcut in its key-cap cell. One conflict starts Replace shortcut, and several conflicts are visited in table order."
trigger_phrases:
  - "shortcuts screen"
  - "change shortcut"
  - "dictation shortcut"
  - "hotkey settings"
  - "shortcut conflict"
version: 1.0.2.0
---

# Shortcuts screen

## 1. OVERVIEW

The Shortcuts screen lists every shortcut of the app in one table grouped by prominent area headings and records a new key for a global shortcut in its key-cap cell. One conflict starts Replace shortcut, and several conflicts are visited in table order.

It is the "Shortcuts" tab of the Settings page, and a search in that window's toolbar lists matching shortcuts too. A feature tour step can scroll the screen to the recording mode control or to the computer use shortcut.

---

## 2. HOW IT WORKS

The Settings page's one search field, "Search settings and shortcuts…", filters the table by action name, area, scope or key, so "meeting" also finds every row under Meeting page. A key can be typed as glyphs ("⌘J"), and modifier names with one key ("command j") find exactly the rows on that chord. The table has the columns "Action", "Shortcut", "Scope" and "Availability" and groups its 36 point rows by area: Recording, Dictation, Quill and Computer Use, Chat, Meetings, Meeting page, Lists, People, Navigation, Editing and App and window. With words in the field the matching rows stay the table's own, with their recorder cells and switches, and the matching settings follow them in the same list, which the arrow keys walk on into from the last row. When no row matches and a setting does, the settings results take the table's place. The action bar counts the listed rows, such as "3 of 66 shortcuts" while the field filters them. A narrow table lets an action name take two lines. Under 360 points the key column narrows to 96 and the availability column to 40, and a name may take three lines.

Area headings and Options use the prominent shared heading form, with 14 point semibold primary ink and a hairline above every section but the first. The pinned column names stay above them.

The four global shortcuts (meeting recording, dictation, Quill and the computer use command) carry a key-cap recorder cell with one cap per shortcut. A click on the cell, or Return on the selected row, hands the next key press to `HotkeyShortcutRecorder`. The cell then reads "Press keys…" with a coral dot and the modifiers held so far, a gray line under the row says what to press, and the action bar reads "Recording: press the new keys" with Clear and Cancel. The Settings header's Actions button names no key while a recording runs. A click on Actions or Find, or in a search field, ends the recording, so what is typed next goes there. Escape cancels and keeps the saved key. Delete pressed alone clears the shortcut, which turns it off, since a global shortcut cannot be left without a key. A captured key gives way to a spinner and "Saving…" in the same column, without the old cap, until `applySetting` verifies the stored value. A shortcut that is off keeps its key, drawn dimmed and marked "Off".

Every other row is a key the app answers that cannot be changed, marked "Fixed": the key equivalents of the menu bar, read from the app's own main menu and named in sentence case like every other row ("Zoom in", "Close window", while the menu bar keeps "Zoom In"), and the keys the list screens and the meeting page answer themselves. The page is therefore a complete reference of the app's shortcuts.

When the keys of a global shortcut that is on are already taken, the row shows an amber note beside its cap, such as "Conflicts with Ask about meetings in Chat", and a line under the search field shows a count chip such as "1 conflict". With one conflict, a press shows that row and starts Replace shortcut at once, even when the row is already selected and in view. Escape cancels the capture and keeps the old keys. With several conflicts, each press selects the next conflicted row in table order and wraps after the last, without starting a capture. When a search hides the target row, the chip clears the search and the row stays selected. `ShortcutConflictLogic` checks, in order, the other global shortcuts that are on, the menu bar, the list keys and the shortcuts other apps commonly use, such as Command-Space for Spotlight. On a fresh default configuration, the exact shipped meeting-recording key is exempt only from the common-key warning. Other global, menu and list conflicts still apply, and custom chords undergo the common-key check normally. `ShortcutConflictLogic.nextConflict` owns the visiting order.

Command-K, or Actions in the Settings header, opens the Settings page's one action panel with the selected row's commands first: "Record new shortcut", "Reset to default", "Turn off" or "Turn on", "Review access" when permissions are missing, "Ask about meetings" (Command-J), "Recording mode" with a page of its two choices ("Hold to talk" and "Press to toggle", the current one checked), "Turn on hands-free mode" or "Turn off hands-free mode". "Show first conflict" follows while a key is taken and selects the first conflicted row without starting a capture, and "Reset all to defaults" comes last. The page's own commands, Find in settings, zoom and the sections, follow in the same panel. "Recording mode" is unavailable while push to talk is off, as its Options menu is, and "Press to toggle" first records a modifier and a key when the dictation shortcut has none. "Reset to default" saves the shipped key through the same verified setter as a recording.

An "Options" section of its own under the table, which the column headings leave as it scrolls up, holds the "Recording mode" menu for the `dictation_activation` setting, the "Hands-free mode" switch, an "Activation delay" field in milliseconds for each hold shortcut that is on and "Reset all shortcuts to defaults", which calls `resetShortcutDefaults`. Each global shortcut row carries its on/off switch in the Availability column. A shortcut switch whose permissions are missing keeps the table's row height: its reason shows in gray beside the label, and the switch keeps its "Review access" button. A row shows a message from `PushToTalkEnablementPolicy` or `ShortcutFeatureEnablementPolicy` under it while its feature is on and the permissions it needs are missing.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/shortcuts-view.swift` | Handler | line 16: ShortcutsView declares the table, the record and save path, the Options group and the action panel |
| `native/sources/native-app/shortcuts-table-layout.swift` | Shared | `ShortcutsTableLogic` builds the rows from the global shortcuts, the main menu and the list keys. `ShortcutConflictLogic` writes the conflict note and `nextConflict` visits each conflict in table order |
| `native/sources/native-app/shortcuts-table-layout.swift` | Shared | line 715: ShortcutsTableWidthDecisions holds the three width classes and the whole-point width the table decides from its page, so a resize step inside one class and one whole point writes nothing and builds no row again |
| `native/sources/native-app/hotkey-shortcut-recorder.swift` | Shared | `HotkeyShortcutRecorder` captures the key press, reports the held modifiers and a rejected chord, clears on Delete and releases the capture |
| `native/sources/native-app/shortcut-assignment.swift` | Shared | `ShortcutAssignment` names each target with its setting id and its stored key |
| `native/sources/native-app/controller.swift` | Handler | `applySetting` verifies and stores a captured shortcut. `resetShortcutDefaults` restores the defaults |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/hotkey-shortcut-recorder-tests.swift` | Automated test | Checks that the recorder takes a chord, rejects a bare modifier and cancels without saving |
| `native/tests/transcriber-tests/shortcuts-table-tests.swift` | Automated test | Checks the complete row set, the search, the selection kept when the screen clears a search, the conflict notes, the next conflict and its wrap, a single capture from an already selected row, the conflict-free default keys, Delete to clear and the live held modifiers, and that the width decisions hold over 96 steps inside one class and one whole point |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/shortcuts-screen.md`
- Origin: upstream

Related references:
- [settings-window.md](settings-window.md) - The other place where settings controls live
- [permissions.md](permissions.md) - The access these switches report as missing
