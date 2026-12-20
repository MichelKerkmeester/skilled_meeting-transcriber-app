---
title: "Meetings list keyboard and actions"
description: "The Meetings list is driven from the keyboard: the arrow keys move a selection, Return runs its primary action, the action bar names it and Command-K opens every action."
trigger_phrases:
  - "meetings list keyboard"
  - "action panel"
  - "command k actions"
  - "action bar"
  - "command j chat"
version: 1.0.0.0
---

# Meetings list keyboard and actions

## 1. OVERVIEW

The Meetings list is driven from the keyboard: the arrow keys move a selection, Return runs its primary action, the action bar names it and Command-K opens every action.

The pieces are built once for every list screen. The Meetings list was the first screen to use them; a meeting page (see [meeting-detail.md](meeting-detail.md)) and the activity feed of the Meetings page (see [meetings-activity.md](meetings-activity.md)) and the Dictations list use the same bar, panel and composer.

---

## 2. HOW IT WORKS

The selection walks the visible order of the current view: in Columns the last column's places and meeting rows, in List the place rows and then the meeting rows in their date groups, in Icons the pinned places, the folder tiles and then the meeting rows. Up and down move one step and stop at either end, from the search field as well as from no field, so typing in the search field and moving through the results need no mouse. `MuesliListSelection.reconciled` keeps the selection through a refresh: a surviving item stays selected and a removed one hands the selection to the item that took its place. A new search selects the first result. The search field takes the keyboard as the list appears. Control-Command-P opens the person card of the selected meeting's first person, see [folder-browser.md](folder-browser.md).

The search line is the shared `MuesliSearchBar` every list screen draws: the magnifying glass, the bare field at 14 points, a gray circled x at the field's trailing edge while it holds text and the scope chip, with only the caret on focus and no focus ring or border. The x empties the query, keeps the caret in the field and brings the whole list back, the same as the first Escape. While a search is typed, each listed meeting ends its gray accessories with how often the words appear in its title, notes and transcript, such as "3 matches", and the bar shows the total after the field. The counts come from one read of the search index once the typing settles, the same count global search shows, and never from a scan per row. Escape empties the field, and a second Escape gives the keyboard back to the list.

`MuesliKeyRouting.command` decides which key presses the list takes. A key a menu item owns is never taken, so Command-period stays the Meeting menu's Stop Recording. A one-line field keeps typing and its editing keys and gives up only the arrows, Return, Escape and Command or Control shortcuts. The chat composer keeps every key except Command-J. Sheets, alerts, other windows and the global search panel floating over the window never reach the list.

A live meeting is a row like any other. Return on it opens its notes, and Stop in its actions, the meeting page, the floating pill, Command-period and the menu bar all open one warning that names the meeting before the recording is finalized, with Cancel as the default button and Stop recording taking a click or Command-Delete. No Stop key is added to `MeetingsBottomEdge.listShortcuts`.

The action bar heads the page as its first row, 38 points tall, joined to the header row beneath it with no second rule: on the left the meeting count with an active date range, sort or source, such as "9 meetings", or a toast such as "Moved to Client projects" for three seconds; on the right "Move" with Shift-Command-M while a meeting is selected, the selected item's primary action with its Return key cap, "Ask" with Command-J and "Actions" with Command-K, the last ones in gray. A shortcut is one key cap, "⇧⌘M": Graphite with a white glyph, a Slate edge, a 4 point radius and the inset top highlight. The list opens with its first row selected, and Command-T runs the armed join or Add to meetings action of the Up next line at All meetings.

Command-J opens the separate non-modal chat window over the library, with the same "Ask about your meetings, @ a meeting, / for skills…" composer the floating Ask panel draws, so the list stays reachable behind it. The window takes the caret, and Command-J again or Escape closes it while keeping the draft. It is one composer instance, so a draft keeps its text, selection and undo history across close and reopen and between the list and a meeting page. The Meetings activity feed and the Dictations list open the same window from their Ask actions (see [meetings-activity.md](meetings-activity.md)); the floating panel remains on the bottom edge over the action bar.

Command-K opens the action panel above the bar: 330 points wide with a 12 point radius, a Slate edge and a deep shadow, its "Search actions…" field at the top under a hairline. It lists the selected item's actions and the screen's actions in groups split by a hairline, with icons and shortcuts, the highlighted row showing the Return key cap, and filters them by every word typed in its field. The arrow keys move its selection, Return runs it, Escape steps back a page or closes it. A meeting has "Open meeting" (Return), "Copy summary", or "Copy notes" when the notes have no summary section (Shift-Command-C, see [meetings-screen.md](meetings-screen.md)), "Pause recording" and "Stop recording" (Command-period, shown and left to the menu) while it records, "Rename…" (Command-R), "Move to folder…" (Shift-Command-M, a page of Unfiled, every folder and "New folder…") and "Delete meeting…" (Control-X, coral, with the confirmation). A calendar event has its join actions, "Add to meetings", "Add to folder…" and "Hide from Today". The View section has "Icons", "List" and "Columns" with Control-Command-1, 2 and 3, "Date range" and "New folder", followed by the Sort by, Order and Icon size sections and "Use as defaults". There is no Group by choice. The screen section has "New meeting" (Command-N), "Ask about meetings" (Command-J), "Import audio file…", "Import from Granola…", "Meeting templates…", "Date range", "Show people" and, with a filter on, "Clear filters". Every listed shortcut also works with the panel closed.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 12: MuesliListSelection moves the selection and keeps it through a refresh |
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 45: MuesliKeyRouting decides which key presses a list takes |
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 112: MuesliKeyMonitor watches key presses in its own window |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 14: MuesliShortcut models a shortcut and checks the menu bar for it |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-bar.swift` | Shared | line 44: MuesliActionBar draws the page header row |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 123: MuesliActionPanelLogic filters the actions and matches their shortcuts |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 412: MuesliActionPanel draws the action list and its filter field |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 272: MuesliActionPanelState keeps the open panel's pages, filter and selection for each screen |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 345: MeetingsBottomEdge decides whether the action bar or the composer shows and names the list shortcuts |
| `muesli-native/sources/muesli-native-app/today-card-action.swift` | Handler | line 60: TodayCardActionLogic resolves the Today card row action, the hit routing and the Stop warning |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1890: folderActionSections builds the actions of the selected item and the screen |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2105: handleFolderKey routes the list keys, the panel keys and the shortcuts |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 52: MeetingsListLogic orders active cards, the finished disclosure, expanded finished rows and the list rows and resolves Command-T |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-search-bar.swift` | Shared | `MuesliSearchBar` draws the search line, and `MuesliSearchFieldLogic` decides what Escape does |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | `bottomEdge` keeps the one composer mounted, folds it on the Meetings list and a meeting page, floats it as a panel and draws the action bar under it |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 438: MeetingsListChrome shares the bar, the chat panel and the bar requests between the list and the dashboard |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meetings-list-layout-tests.swift` | Automated test | Checks the selection, the key routing, that no list shortcut collides with the app menu or another list key, that `listShortcuts` excludes the Stop key, the Today card row action and hit routing, the stop warning presenter, the panel filter and shortcuts, that Copy summary's key reaches the list from the search field, and that the composer stays reachable |
| `muesli-native/tests/muesli-tests/muesli-search-bar-tests.swift` | Automated test | Checks Escape, the count labels and the count at the end of a meeting row's accessories |
| `muesli-native/tests/muesli-tests/meeting-detail-chrome-tests.swift` | Automated test | Checks that the composer panel floats and folds back into the one composer, and the panel page stack |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meetings-list-keyboard.md`
- Origin: fork-added (raycast-layout-pilot)

Related references:
- [meetings-screen.md](meetings-screen.md) - The Meetings list
- [today-overview.md](today-overview.md) - The day overview behind the Up next line
- [../meeting-recording/quick-note.md](../meeting-recording/quick-note.md) - New meeting starts a quick note
