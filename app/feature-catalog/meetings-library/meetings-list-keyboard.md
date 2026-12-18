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

The selection walks the active Today cards first in time order, then one finished disclosure stop when meetings are finished, then its expanded finished rows only while the group is open, then every row in display order. Up and down move one step and stop at either end, from the search field as well as from no field, so typing in the search field and moving through the results need no mouse. `MuesliListSelection.reconciled` keeps the selection through a refresh: a surviving item stays selected and a removed one hands the selection to the item that took its place. A new search selects the first result. The search field takes the keyboard as the list appears.

On a day with finished meetings, the finished disclosure toggles open or closed by one click, by Return or Space while it is the selected stop, or by its VoiceOver default action, and it never opens a meeting. Space reaches it while the empty search field holds the focus (`MeetingsListLogic.takesSpaceFromSearch`); once the field holds text, Space types into the search. A finished row selects on one click and opens the meeting on a double click or Return ("Open meeting"); it exposes no Stop, join or capture control. When a selected or focused finished row collapses with the group, selection reconciles and focus returns to the disclosure. Hidden rows are not in the accessibility tree.

The search line is the shared `MuesliSearchBar` every list screen draws: the magnifying glass, the bare field at 14 points, a gray circled x at the field's trailing edge while it holds text and the scope chip, with only the caret on focus and no focus ring or border. The x empties the query, keeps the caret in the field and brings the whole list back, the same as the first Escape. While a search is typed, each listed meeting ends its gray accessories with how often the words appear in its title, notes and transcript, such as "3 matches", and the bar shows the total after the field. The counts come from one read of the search index once the typing settles, the same count global search shows, and never from a scan per row. Escape empties the field, and a second Escape gives the keyboard back to the list.

`MuesliKeyRouting.command` decides which key presses the list takes. A key a menu item owns is never taken, so Command-period stays the Meeting menu's Stop Recording. A one-line field keeps typing and its editing keys and gives up only the arrows, Return, Escape and Command or Control shortcuts. The chat composer keeps every key except Command-J. Sheets, alerts, other windows and the global search panel floating over the window never reach the list.

On a Today card the action row is its own button: a click on the row runs Stop on a live card or the armed join or Add to meetings action on an upcoming card with hover and pressed feedback, while a click on the card body only selects it and a double click or Return runs the card's primary action. Return on a live card still opens its notes, and the Stop row, the action panel, the meeting page, the floating pill, Command-period and the menu bar all open one warning that names the meeting before the recording is finalized, with Cancel as the default button and Stop recording taking a click or Command-Delete. The capture mode control keeps its own hit area, so a click on either segment switches the mode and never runs the row action, and no Stop key is added to `MeetingsBottomEdge.listShortcuts`.

The action bar takes the bottom edge, 38 points tall: on the left the meeting count with an active date range, sort or source, such as "9 meetings", or a toast such as "Moved to Client projects" for three seconds; on the right "Move" with Shift-Command-M while a meeting is selected, the selected item's primary action with its Return key cap, "Ask" with Command-J and "Actions" with Command-K, the last ones in gray. A shortcut is one key cap, "⇧⌘M": Graphite with a white glyph, a Slate edge, a 4 point radius and the inset top highlight. The list opens with its first row selected, and Command-T selects the next meeting in the Today band, the live one, else the next active card that has not ended, else it opens the finished group and selects its latest finished row (or the last card when nothing is finished).

Command-J opens the separate non-modal chat window over the library, with the same "Ask about your meetings, @ a meeting, / for skills…" composer the floating Ask panel draws, so the list stays reachable behind it. The window takes the caret, and Command-J again or Escape closes it while keeping the draft. It is one composer instance, so a draft keeps its text, selection and undo history across close and reopen and between the list and a meeting page. The Meetings activity feed and the Dictations list open the same window from their Ask actions (see [meetings-activity.md](meetings-activity.md)); the floating panel remains on the bottom edge over the action bar.

Command-K opens the action panel above the bar: 330 points wide with a 12 point radius, a Slate edge and a deep shadow, its "Search actions…" field at the top under a hairline. It lists the selected item's actions and the screen's actions in groups split by a hairline, with icons and shortcuts, the highlighted row showing the Return key cap, and filters them by every word typed in its field. The arrow keys move its selection, Return runs it, Escape steps back a page or closes it. A meeting has "Open meeting" (Return), "Copy summary", or "Copy notes" when the notes have no summary section (Shift-Command-C, see [meetings-screen.md](meetings-screen.md)), "Pause recording" and "Stop recording" (Command-period, shown and left to the menu) while it records, "Rename…" (Command-R), "Move to folder…" (Shift-Command-M, a page of Unfiled, every folder and "New folder…") and "Delete meeting…" (Control-X, coral, with the confirmation). A calendar event has its join actions, "Add to meetings", "Add to folder…" and "Hide from Today". The View section has "Group by Date", "Group by Folder" and "Sort order", with the active grouping checked and "Group by Folder" disabled while the library holds no folder; the same two Group by choices also sit in the scope menu beside the search field. The screen section has "New meeting" (Command-N), "Ask about meetings" (Command-J), "Import audio file…", "Import from Granola…", "Meeting templates…", "Date range", "Show people" and, with a filter on, "Clear filters". Every listed shortcut also works with the panel closed.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 12: MuesliListSelection moves the selection and keeps it through a refresh |
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 45: MuesliKeyRouting decides which key presses a list takes |
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Shared | line 110: MuesliKeyMonitor watches key presses in its own window |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 14: MuesliShortcut models a shortcut and checks the menu bar for it |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 561: MuesliActionBar draws the bottom edge |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 785: MuesliActionPanelLogic filters the actions and matches their shortcuts |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 1022: MuesliActionPanel draws the action list and its filter field |
| `muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Shared | line 911: MuesliActionPanelState keeps the open panel's pages, filter and selection for each screen |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 317: MeetingsBottomEdge decides which control owns the bottom edge and names the list shortcuts |
| `muesli-native/sources/muesli-native-app/today-card-action.swift` | Handler | line 60: TodayCardActionLogic resolves the Today card row action, the hit routing and the Stop warning |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1336: actionSections builds the actions of the selected item and the screen |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 1643: handleKey routes the list keys, the panel keys and the shortcuts |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Handler | line 52: MeetingsListLogic orders active cards, the finished disclosure, expanded finished rows and the list rows and resolves Command-T |
| `muesli-native/sources/muesli-native-app/muesli-search-bar.swift` | Shared | `MuesliSearchBar` draws the search line, and `MuesliSearchFieldLogic` decides what Escape does |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | `bottomEdge` keeps the one composer mounted, folds it on the Meetings list and a meeting page, floats it as a panel and draws the action bar under it |
| `muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | Shared | line 402: MeetingsListChrome shares the bar, the chat panel and the bar requests between the list and the dashboard |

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
- [today-overview.md](today-overview.md) - The Today band, the first section of the selection
- [../meeting-recording/quick-note.md](../meeting-recording/quick-note.md) - New meeting starts a quick note
