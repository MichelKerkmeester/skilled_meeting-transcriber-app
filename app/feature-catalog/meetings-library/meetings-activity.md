---
title: "Meetings activity feed"
description: "The Meetings page's activity scope shows meetings, dictations, Quill conversations and Cotypist sessions in one day-grouped keyboard list of one-line rows, with search, filters and a gray line of figures. It replaced the Timeline page."
trigger_phrases:
  - "all activity"
  - "search activity"
  - "activity feed"
  - "timeline"
  - "load more results"
  - "paste to front app"
version: 1.0.0.0
---

# Meetings activity feed

## 1. OVERVIEW

The Meetings page's activity scope shows meetings, dictations, Quill conversations and Cotypist sessions in one day-grouped keyboard list of one-line rows, with search, filters and a gray line of figures. It replaced the Timeline page.

A person opens it from the scope menu right of the Meetings search field, under "Activity", or from "Activity type" in the Command-K panel. The sidebar has no Timeline row, and a name saved or typed for the Timeline opens Meetings.

---

## 2. HOW IT WORKS

The scope menu's "Activity" section lists "All activity", "Dictations", "Cotypist" and "Quill". Choosing one shows the feed in the Meetings page and the chip reads its name; "All meetings", a folder or a source in the same menu, or "Meetings" under "Activity type", goes back to the meetings list. The choice is kept for the session in `AppState.meetingsActivity`, so a meeting opened from the feed goes back to the feed. The Dictations page stays the dictations' own page, with voice notes, app formatting and its notices; the feed is where Cotypist runs and Quill conversations live, since they have no page of their own.

The first row is the path, Meetings and then the activity on screen. Meetings leads back to the list as it was left, and Command-[ and Command-] step through the pages. Under it stands the bare search bar with the placeholder "Search activity…" and the Meetings scope chip. The text typed there is the Meetings search text, so it survives a switch between the meetings and the feed. A gray line under it reads the figures, such as "6 day streak  18.2k words dictated  142 avg WPM  41 meetings" with the figures in white; each figure opens its Insights section, and the Insights header, the action bar titled "Insights", draws no back link. Escape returns to the page Insights was opened from. The same line carries the origin picker, the target application menu, the "Privacy" switch bound to `private_mode`, the compact size of `TranscriberSwitchStyle`: a Slate track with an Ash knob while off and a green track with a white knob while on, and the date menu with "All time", "Last 2 days", "Last week", "Last 2 weeks", "Last month" and "Last 3 months". With private mode on, a note under it reads "Only meetings and their recordings are saved on this Mac. Cotypist is paused."

The list groups rows by day under "Today", "Yesterday" or a date such as "Thursday, 9 October". Every row is one 36 point line in the grammar of a meetings row: an icon that names the kind, the text as the title, then the gray accessories on the right ending with the start time in tabular figures. A meeting is drawn exactly as the meetings face draws it, from the same `MeetingsListLogic` builders: its status glyph (a waveform when done, a record circle while recording, a pause glyph while paused, an hourglass while processing), a coral "Recording", amber "Paused", gray "Starting", amber "Interrupted" or amber "Processing" tag, its folder, the speaker of a saved recording, a search's match count, the start time and the length ("25m"). Other kinds take a microphone for a dictation, a tape for a voice note, a pointer for a computer-use command, a quote bubble for Quill and a text cursor for Cotypist, with at most one gray tag such as the app before the time. A row has no buttons of its own. The rows and the line of figures stop at 1240 points. An empty feed reads "No matches" with "Clear filters" under a search or a filter, else "No activity yet", and a search that failed offers "Try again".

Up and down move the selection from the search field or from no field. Return copies a dictation, the sentences of a Cotypist run or the last answer of a Quill conversation, and the action bar shows "Copied". On a meeting it opens the meeting page in Meetings through `showMeetingDocument`, with the full meeting page, its path and page actions and no separate meetings column. Escape goes back to the feed, and a part of the path opens that place of the Meetings library. Command-Return pastes the text into the app that was in front before Skilled Transcriber: Skilled Transcriber hides, waits for that app and pastes with the paste shortcut of the dictation settings. Command-Y shows the full text, the computer use trace, every sentence or the whole Quill conversation under the row. Control-X deletes a dictation or a Quill conversation, or removes a Cotypist run with "Remove from activity…", behind a confirmation. Escape closes the composer first and then clears the search. Command-K opens the action panel with those actions and, under "Activity", "Ask about activity" (Command-J), "Activity type" (the scope submenu whose choices are Meetings, All activity, Dictations, Cotypist and Quill), "Date range", "Open insights" and the iCloud sync entry; a right click on a row offers the row's actions too. None of these keys belongs to a menu item. The meetings list's own Command-K gains "Activity type" and "Open insights" beside its "Ask about meetings", "Date range" and iCloud sync entries; `MeetingsActivityActions` builds the shared ones for both faces.

The action bar heads the page, as its first row above the search bar: the scope's name and the item count on the left, then on the right, while the selected row has text, "Paste into Mail" with Command-Return, naming the app that was in front before this window as the Dictations bar does, or "Paste to front app" when none is known, the selected row's Return action, "Ask" with Command-J and "Actions" with Command-K. The composer folds behind Command-J as on the meetings list. A failed iCloud sync shows its Retry notice; the app formatting invitation stays on the Dictations page.

The search bar is the shared `TranscriberSearchBar`: only the caret on focus, no focus ring or border. The search waits 150 milliseconds, calls `searchTimeline` with the scope's activity name, shows `searchLimit` rows (50 at first) and offers "Load more results" for the next 50. `DictationStore.timelineSearch` keeps the entries that hold the typed text, then reads how often the search matches in each kept entry in one query of the global search index, so each row ends its gray accessories with the count global search shows, such as "2 matches", and the bar shows the total after the field, with no scan per row as the list draws. One kind always asks the store; "All activity" without a search reads the loaded rows. A changed query or scope resets the page size. Without a search, an end marker loads the next page.

A failed recording stands folded until its caret is pressed, and the list keeps its day heading and one row.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/activity-feed-view.swift` | Handler | line 24: ActivityFeedView declares the search row, the figure line, the day-grouped rows and the bar content |
| `native/sources/native-app/meetings-view.swift` | Handler | line 777: scopeMenu lists the activity scopes beside the folders and sources |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1197: MeetingsActivityScope names the scopes and the activity each asks the store for |
| `native/sources/native-app/meetings-list-layout.swift` | Shared | line 1234: MeetingsActivityActions builds Ask, Show activity, Date range and Open insights for both faces |
| `native/sources/native-app/app-state.swift` | Shared | line 11: DashboardTab.restored opens Meetings for a stored or typed Timeline name |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 14: ActivityShortcuts names the list keys |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 72: ActivityListLogic builds one row per activity and groups rows by day |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 358: ActivityActionLogic lists the actions of a row |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 431: ActivityKeyLogic routes the list keys |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 478: ActivityStatsLogic writes the figures of the gray line |
| `native/sources/native-app/activity-list-layout.swift` | Shared | line 503: ActivityNotice picks the notice of the action bar |
| `native/sources/native-app/activity-list-components.swift` | Shared | line 17: ActivityListModel keeps the selection, the panel, the toast and the delete confirmation |
| `native/sources/native-app/activity-list-components.swift` | Shared | line 148: ActivityRowView draws one row and its details |
| `native/sources/native-app/controller.swift` | Handler | `searchTimeline`, `loadMoreTimelineEntries`, `filterTimeline` and `pasteToFrontApp` fill, filter and paste |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `timelineEntries` reads dictations, meetings, Cotypist and Quill rows |
| `native/sources/transcriber-core/storage-models.swift` | Shared | `TimelineEntry` defines the row cases |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meetings-activity-tests.swift` | Automated test | Checks the scopes and their store names, the moved Command-K entries, the stored and typed Timeline names, a saved sidebar order that names the Timeline, the View menu and the Insights return |
| `native/tests/transcriber-tests/activity-list-layout-tests.swift` | Automated test | Checks the rows and accessories, the actions per kind, the keys against the app menu, the figures and the notice with its saved dismissal |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks that a meeting opened from the feed opens in Meetings and keeps the feed's scope and filters, and that `TimelineSearchRequest` keeps rows for the same scope while the limit stays or grows |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Checks `timelineEntries` search text and offsets |
| `native/tests/transcriber-tests/search-bar-tests.swift` | Automated test | Checks the counts `timelineSearch` returns and the count at the end of an activity row |

## 3b. DESIGN REVIEW UPDATE

The activity feed and the Meetings page share the Stats line family `TranscriberStatsLine`, `TranscriberPrivacyControl` and `TranscriberPrivacyNote`. The 12 point Privacy explanation hangs below the Privacy control from its trailing edge, appears on hover and focus before toggling even while Privacy is off, names Cotypist as paused and announces each change to VoiceOver while the note persists on. The action panel names its scope submenu `Activity type` with the current activity shown beside it and separates setup commands from the feed filters. Activity search rows mark matching text through the shared `TranscriberSearchHighlight`, with `TranscriberMatchCount` as the one count style. Proven by `MeetingsAreaDesignTests` and the re-taken render `14-meetings-activity`.

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meetings-activity.md`
- Origin: fork-changed (raycast-layout-timeline-dictations)

Related references:
- [meetings-screen.md](meetings-screen.md) - The Meetings page whose scope menu opens the feed
- [../search-and-insights/insights.md](../search-and-insights/insights.md) - Shows the totals behind the figures
- [../dictation/dictations-history.md](../dictation/dictations-history.md) - The Dictations list, built from the same rows
- [meetings-list-keyboard.md](meetings-list-keyboard.md) - The shared action bar, panel and composer
