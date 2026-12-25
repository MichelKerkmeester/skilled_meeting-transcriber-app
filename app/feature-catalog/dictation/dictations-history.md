---
title: "Dictations history"
description: "The dictation history lists past dictations by day as one-line keyboard rows under a search field: Return copies, Command-Return pastes into the front app, Command-Y shows the full text and Control-X deletes, plus source, app and date filters."
trigger_phrases:
  - "dictations history"
  - "dictation history"
  - "dictation filters"
  - "delete a dictation"
version: 1.0.0.0
---

# Dictations history

## 1. OVERVIEW

The dictation history lists past dictations by day as one-line keyboard rows under a search field: Return copies, Command-Return pastes into the front app, Command-Y shows the full text and Control-X deletes, plus source, app and date filters.

A user opens the "Dictations" screen to find text from an earlier recording and copy or paste it again.

---

## 2. HOW IT WORKS

### Search and figures

The page has no title. A bare 48 point search bar with the placeholder "Search dictations…" tops it, with an "All apps" scope chip when the stored rows name target apps and a "Date range" chip showing the selected range beside it (iCloud sync is a command in the Command-K action panel, and a failed sync shows a Retry notice in the action bar). Typing searches every stored dictation under the page's filters through `searchDictations`, 150 milliseconds after the last key. The bar is the shared `TranscriberSearchBar`, with only the caret on focus. While a search is typed, each row ends its gray accessories with how many times the search matches in the dictation, such as "3 matches", read for the found page in one query of the global search index, so the count is the one global search shows, and the bar shows the total after the field. A gray line under it leads with the selected period and reads "12 dictations", "93 words dictated" and "73 avg WPM" with the figures in white, each opening its Insights section, and carries the "Open insights" button, the source picker and, when the setup chose voice notes, "Record voice note". Recordings to recover show above the list.

### Rows and keyboard actions

The screen reads `dictationRows` and groups them by the day of each `timestamp` under "Today", "Yesterday" or a date such as "Thursday, 9 October". Each dictation is one 36 point line: the time on the left in a 56 point column of gray tabular figures, the text as the title with no icon, and the target app on the right as a gray tag. A plain dictation names no kind; a voice note, a computer use command ("CUA" with its final status) or a Quill rewrite carries its kind as a gray tag, and a synced one its device.

No row is highlighted when the page opens. Up and down move the selection. From rest, Down selects the first row and Up selects the last row. Return copies the text and the action bar shows "Copied". Command-Return pastes it into the app that was in front before Skilled Transcriber. Command-Y shows the whole text, and for a computer use command its trace, under the row. Control-X opens the alert titled "Delete dictation" with the message "Are you sure you want to delete this dictation? This cannot be undone." and a "Delete" button that calls `deleteDictation`. Command-K lists these with "Copy CUA trace" for a computer use command, then "Record voice note", "Ask about dictations" (Command-J), "Date range", "Open insights" and "Setup", which holds "App formatting…" and the sync command one level down. A right click on a row offers the row's actions. Escape closes the composer first, then clears the search, and a second Escape gives the keyboard back to the list.

### Action bar and filters

The action bar heads the page, above the search field, with the count and the active filters on the left, and, while the selected row has text, "Paste into Mail" with Command-Return beside the Return action, naming the app that was in front before this window, or "Paste to front app" when none is known. In place of the count it carries the notice "Format words per app" with a "Set up" button and a close button until app formatting is set up or skipped, then "Sync with iPhone or iPad" with the sync flow's button until it is closed. Both closes are saved. The date menu offers "All time", "Last 2 days", "Last week", "Last 2 weeks", "Last month" and "Last 3 months". A range appears only after the oldest row reaches back far enough. A source picker with "All", "This Mac" and "From iPhone" appears when a companion device is known or synced mobile history exists, and the "All apps" chip in the search bar when the stored rows name target apps. When the list reaches the end, `loadMoreDictations` adds the next page while `hasMoreDictations` is true. The empty-state title is "Dictate into any text field" for a first-time page, "No dictations match these filters" for a filter miss, "No dictations match “<term>”" for a search or "No matching dictations" when the term is blank, "Microphone access is off" without microphone permission and "No dictation shortcut" without a shortcut. "No dictations yet" is the first-time action-bar footer.

### Library page review

The Matches board governs the page. The date filter is a labelled chip beside All apps and the figures strip leads with the period it describes. Search highlights every occurrence through the shared `TranscriberSearchHighlightLogic`, keeps the occurrence count in a fixed trailing column so app chips stay still, reads occurrences apart from records such as "15 matches in 13 dictations", and the action bar reads record counts such as "13 of 32 dictations" through one `TranscriberMatchCount` style. The action panel header names the selection by day, time and source such as "Today at 16:42 · Notes", paste commands name the known destination such as "Paste into Mail", setup commands group under Setup, and keyboard movement centers whole rows. A dismissed setup tip stays hidden for the session, Set up stays outlined and setup stays reachable under Setup in Actions.

---

When no dictation exists yet, the page defers counts, filters and formatting tips until a first session and centers the shared empty state: "Dictate into any text field", "Place your cursor where you want the text.", the gesture row with the configured binding in a ready-to-read prompt key cap ("Hold <binding> and speak. Release to insert."), and the secondary "Change shortcut" button that opens the dictation shortcut in Shortcuts. The action bar reads "No dictations yet" beside Ask Command-J and Actions Command-K. A missing dictation shortcut or a missing microphone permission shows its own actionable state.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/dictations-view.swift` | Handler | line 95: DictationsView declares the search row, the figure line, the rows, the empty state and the bar content |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 72: ActivityListLogic builds the one-line row of a dictation and groups rows by day |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 358: ActivityActionLogic lists copy, paste, details, trace copy and delete |
| `native/sources/native-app/activity-list-components.swift` | Shared | line 17: ActivityListModel runs the keys, the actions and the delete confirmation |
| `native/sources/native-app/dictation-row-view.swift` | Handler | line 37: DictationDetailView shows the whole text and the computer use trace under a row |
| `native/sources/native-app/controller.swift` | Handler | `loadMoreDictations`, `searchDictations`, `filterDictations`, `deleteDictation` and `pasteToFrontApp` page, search, filter, remove and paste rows |
| `native/sources/native-app/app-state.swift` | Shared | `dictationRows`, `hasMoreDictations` and `dictationTargetApplications` hold the list state |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `deleteDictation` removes a stored row and its computer use trace |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/design-review-experimental-tests.swift` | Automated test | line 16: DesignReviewExperimentalTests covers the empty Dictations gesture copy, configured binding, shortcut route and missing states |
| `native/tests/transcriber-tests/activity-list-layout-tests.swift` | Automated test | Checks the dictation row, its kinds and details, its actions, the keys and the notice order |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks the dictation filters and the published history rows |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Checks that `deleteDictation` removes the computer use trace and fails for a missing row |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/dictations-history.md`
- Origin: fork-changed (raycast-layout-timeline-dictations)

Related references:
- [failed-dictations.md](failed-dictations.md) - Recovers recordings that failed to finish
- [voice-notes.md](voice-notes.md) - Records a note into this list
- [../meetings-library/meetings-activity.md](../meetings-library/meetings-activity.md) - The Meetings activity feed, built from the same rows
