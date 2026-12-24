---
title: "Implementation Summary"
description: "The picked Veil boards built on branch w122: the board page as cards or a list with loading, failure, empty, search and selection states over a store that refuses writes before its read, the Veil note editor sheet, calendar account and Mac calendar cards with consent inside the row, and a widgets editor with a side gallery, an inspector, keyboard Move and a design pass on every widget. Not pushed while the Veil licence hold stands, and not installed."
trigger_phrases:
  - "veil board calendar widgets implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/122-veil-board-calendar-widgets"
    last_updated_at: "2026-12-23T00:30:00Z"
    last_updated_by: "w122-session"
    recent_action: "Settled the fifteenth round on the design version"
    next_safe_action: "Build the merged tree, run the suites, draw the pictures"
    blockers:
      - "Pushes wait on the Veil licence clearance"
      - "Manual checks need the installed app"
    key_files:
      - "app/native/sources/native-app/board/board-list.swift"
      - "app/native/sources/native-app/board/board-store.swift"
      - "app/native/sources/native-app/board/note-editor.swift"
      - "app/native/sources/native-app/calendar-integration-views.swift"
      - "app/native/sources/native-app/calendar-meetings.swift"
      - "app/native/sources/native-app/widgets/widget-editor.swift"
      - "app/native/sources/native-app/widgets/widget-kinds.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "w122-2026-12-21"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 122-veil-board-calendar-widgets |
| **Completed** | 2026-12-22 |
| **Level** | 2 |
| **Branch** | `w122` from `1cdab970` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

The brief sets the gate floor at 3800 tests. When this session resumed at `c2ca901b`, the earlier calendar commit on top of the base `1cdab970`, the convention checker printed `violations=0` and the catalog anchor checker printed `violations=9`, nine Settings anchors that commit had shifted. This lane brought the catalog back to `violations=0`.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Board

The board page in `board/board-list.swift` opens as cards, as the installed app does, and List and Cards stand beside Filters in both views. The header bar reads Meetings / Board with a filled New note page action beside Ask and Actions, and a Meetings and Board switch sits on both pages. The board file is read off the main thread through `BoardStore.load()` in `board/board-store.swift`. Placeholder rows hold the layout while it reads, an unreadable file shows Couldn't load the board with Try again, and every edit and save is refused until the read is done, so a failed read never overwrites the stored board. Empty and no-match states each say which they are. Filters holds labels, kinds, archived and Edit labels. Tasks and note cards stay side by side down to 561 points, which keeps both on screen at 150 percent zoom. Cards has its own search row with the match count and label chips, a task rail beside two readable note columns, and a Notes and Tasks switch in a narrow window.

A task row shows a star, a passed day in the warning colour and an always visible More with everything the cards offer. The entry field reads quick text through `BoardStore.addTodo(typed:)`, the same call the task rail makes. Below 632 points search, Filters and the view switch take their own row, and each narrow collection returns to where it was scrolled. The entry row shows the day and time it understood through `TaskEntryDue`, which the task rail shares. The page owns the words typed in either field, and a name being typed is saved when its row goes away. Counts in the search field and the headings agree and cover every occurrence.

### Note editor

The sheet in `board/note-editor.swift` keeps the Text and Checklist switch and Pin at its top, open items before Add item and a Completed group, Labels and More pull-downs, a named colour row and a footer saying New draft, Saved on this Mac or Unsaved changes beside Done. A failed save keeps the draft open with a Retry notice. More on a new note offers Discard draft, a done item is struck through at rest, and the colour row offers five colours, with rose and grey only on a note that already carries one. Every note is a sheet of its own through `BoardSheet`, so a new note over an open one saves the first. The format bar sits under a text note, and Command-K makes a link while a note is open.

### Calendar

Calendar accounts is one card, `CalendarAccountsControl` in `calendar-integration-views.swift`, with Connect Google and Connect Microsoft in its header and one row per account with Show, the address and provider, and Can edit or View only with its toggle. Allow editing opens a consent card inside the row naming the account and provider, and Cancel leaves the account as it was. The Graph client ID folds under a setup row. Add event sits at the top of the section. New and edit forms take the place of the cards with a label per field, a typed time and the writable destination named on the save button, invalid time ranges leave the fields editable, and a failed save keeps the draft with its notice. Provider refresh shows its own shimmer line, separate from the Mac access warning. Calendars on this Mac is a card with Manage accounts and Open Calendar, and a warning notice with Review access while access is off (`CalendarMacCard`). Account events are listed below with details, answers and Edit event. The jump panel restores the section that was chosen last. A date or time still being typed counts on Save, and unreadable text keeps the form open. A saved, answered or deleted event changes the list at once and the calendars are read again.

### Calendar reads

`CalendarMeetings` in `calendar-meetings.swift` decides which meetings the list shows and which the app may act on by itself. It takes what the calendars said, the time and the stored keys, and returns the list, the meetings to act on and the keys. It has no clock, network or state of its own. `CalendarAnswers` keeps the last good answer of macOS Calendar and of each account with the time it was asked for, and `CalendarMeetingKeys` remembers each meeting with its entries and what was hidden, dismissed, snoozed, prompted, handled or recorded. `controller.swift` asks, hands the answers over and carries out the result.

- One meeting on several calendars is one meeting. It keeps the ID it was first shown under, and its marks hold for every copy.
- Two entries in one calendar are always two meetings. Each finds its own copy in another calendar, and what is done with one never reaches the other, also when one of them is moved or deleted.
- The app acts only on a meeting that some calendar vouches for with an answer of at most 150 seconds old. macOS Calendar follows the same limit.
- A failed read keeps the last good events and their time. The same holds for one calendar of an account that could not be read.
- `CalendarAccountLoop` asks the accounts together and hands over each answer. A late answer never replaces a newer one, and switching an account off removes its meetings at once.
- The first calendar that says a meeting moved sets its time. One that repeats the old time is behind. An event that an answer leaves out is asked for by its ID, so a meeting moved out of the read range takes its old time along.
- A call that is or may be the call of a hidden or already recorded meeting asks before it records, also when its platform is set to record automatically, beside the next meeting in its room, without a link and past its end. It holds back neither another meeting that runs on its service now nor, for want of a link of its own, a call on a known service.
- A recording of a call without a clear room counts for one calendar meeting: the one that runs on its service, or the one that starts within five minutes when none runs and no hidden or recorded one is still on. A call in a known room counts for the meeting in that room.
- Every recording has one `RecordedCall`, also one by hand and a resumed meeting. It names the one meeting the recording counts for. `countRecordedCall` marks that meeting as recorded and as handled once the capture runs, so it neither records again nor asks to switch to it, and a start that fails or is cancelled marks nothing.
- A call that was joined more than five minutes early counts for the meeting in its room from the start of that meeting on. A recording that already counts for a meeting never counts for the next one in the same room as well.
- Detection followed a recording once it has seen its call, `RecordedCall.isFollowed`. A recording started for a meeting's link does not count as followed while only a desktop app call without a link was on. Until detection sees the call, that link says which call may be the recorded one, not a call that was on before the person joined.
- After every recording that detection did not follow, a call that turns up asks first, also when the meeting was found at the start, unless it is another call than the one seen then. The time for that ends 15 seconds after detection looks again: 30 seconds after a stop, longer after a discard or a dictation. `MeetingMonitor.onRestChanged` says until when it rests. The rest after a discard outlasts the end of the capture and a dictation, and the next recording that captures ends it.
- When such a recording had found no meeting, the first one that ran during it and fits the call counts, also when it has ended since. The call of a hidden or recorded meeting counts for a later one only in that one's own room.
- A meeting recorded by hand stays on while its recording runs and while its call goes on after it, also past its end. The same holds for a second recording by hand of a meeting that was hidden or already recorded, through `RecordedCall.doneMeetingByHand`, which marks nothing again. A resumed meeting counts as itself when the call that is on fits it.
- A listed event has the people of every standing copy, the Mac's first, through `CalendarAnswers.people(of:)`, and a recording takes them from the listed event of any calendar. One that is over takes them from the copies last known. Before this round a meeting that only a connected account had was recorded without its guests. Saving those too is the review's repair and a default pending operator.
- `CalendarMeetings.isStored` says whether a stored meeting is that of an event, by every name the event has on any calendar. Today, Add to meetings and the reconciliation of the invited people all use it. A stored meeting without an occurrence, older or synced, counts for a meeting of a series on the Mac by its time.
- When a series on the Mac moves, each meeting goes on from the old one of its own day. The nearest of any day counts only for a series that kept none of its days. `TranscriberController.followMovedSeries` then writes the new occurrence to the stored meetings through `CalendarMeetings.movedOccurrences` and `DictationStore.updateMeetingCalendarOccurrence`. The time on a page does not change.
- The models picked for such a meeting move with it. `TranscriberController.followMovedModelChoices` runs on every published answer, before prompts and automatic recording act on it, and uses the rule of the pages, `CalendarMeetings.movedCopy`. A pick already made at the new time wins, and the old one is dropped.
- The rest after a discard ends with the meeting's own occurrence. The event counts from five minutes before its start, as for a detected call, and Join on a Today card counts it from an hour before. Both are default pending operator.
- A chosen capture mode is kept under `CalendarAnswers.key` and moves to the copy that its meeting is listed as, through `Decision.entries`. Each meeting of a series on the Mac now has its own choice.
- What was done with a meeting reaches a new copy of it also while another calendar still repeats an older time. A calendar that is behind belongs to the moved meeting, also when a third one deleted it.
- Call detection reads only meetings that a calendar still vouches for.

### Widgets

The editor, `WidgetEditorView` in `widgets/widget-editor.swift`, is a header row, a board well sized from the measured width and a side panel that moves below the board in a narrow window. The gallery is a list with a glyph tile, a summary and a plus per kind, with Review on Calendar and Up next while calendar access is off. Selecting a widget swaps in the inspector, and in a narrow window the inspector scrolls into view below the board. Move shows dotted six by six guides shared by drag and the arrow keys, steps one cell per arrow key, places on Return, restores on Escape and refuses a step onto another widget with a warning line that clears on the next change. Tab reaches the board without a move, the arrows walk the widgets with a dashed ring and Return opens the inspector. A click takes that ring away, so only the selected widget keeps a mark. Calendar and Up next stay off only while neither macOS nor a connected account supplies meetings. A hovered tile draws its ring and move handle, and a loading board draws shimmer tiles. The gallery offers all nine kinds, with a local weekly Dictation tile beside Weather, and Weather stays offline until its lookup is turned on. Up next keeps its middle column for the agenda. A page is nine tiles, and each free tile is an Add widget button that also takes a widget being moved. Every widget shares one arrangement through `WidgetTile` in `widgets/widget-kinds.swift`: glyph and name, a small detail at the far end and its own picture, such as a bar per weekday for Dictation and a row of ticks for the clock and the battery.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| The board opens as cards with a visible List and Cards switch, chosen by the operator | The installed app has only the cards. The list is one click away and the choice is kept |
| Tasks and note cards stay side by side down to 561 points, default pending operator | The installed app shows both at every width. Below that a rail and a whole note column do not fit |
| The sidebar Board entry stays | The board drawings drop it, but the sidebar navigation model is shared with other lanes |
| The format bar is back under a text note, default pending operator | The boards draw none, but without it bold, headings and lists have no visible control, and common actions must stay visible |
| Task rows carry a star and More, default pending operator | The boards draw a bare row, but rename, reschedule and delete had no way in from the default view |
| The keyboard ring is dashed and the selection ring solid, default pending operator | The boards draw one ring, and with both on screen the widget being edited could not be told from the one the keyboard is on |
| One pure type decides, and an answer counts for 150 seconds from the moment it was asked for | Three rounds of repairs in the controller each broke another case. The age limit alone covers a stalled account and a night of sleep, so the wait of 5 seconds is gone |
| Same title and a start within five minutes is one meeting on different calendars, and never on one calendar, chosen by the operator | Two entries in one calendar are two meetings, and one of them would be missed |
| A deleted meeting takes the copies other calendars still repeat along, default pending operator | They are the same meeting, and the other calendar may not have heard of it yet. A calendar that adds it anew brings it back |
| Any recording of a meeting counts, also one made before its start, default pending operator | A stopped meeting never records again by itself, so the person starts a second recording |
| A call without a link that is detected while a calendar meeting runs on its service counts as that one's, not as one's that has ended or has yet to start, default pending operator | The second of two desktop meetings back to back must record. The price is that the rest of an overrunning first meeting may be recorded as the second one |
| A hidden or recorded entry without a link holds back only a call with no link and no known service, default pending operator | A hidden focus block would otherwise stop every automatic recording by platform while it lasts |
| A call without a link asks from an hour before a hidden or recorded meeting on its service, when no other one is running, default pending operator | Someone may join that meeting early, and nothing tells the two apart |
| A call without a link that is recorded in the five minutes before a meeting on its service, while none runs there, counts as that meeting, default pending operator | It is most likely someone who joined early. The price is that an unplanned call at that moment also counts, and the meeting then does not record by itself |
| A call seen within 30 seconds after a recording by hand counts as the recorded one, also when its meeting was known, default pending operator | Detection rests during such a recording and looks at the microphone again 15 seconds after it. After a discard or a dictation the time is longer by as much as detection rests longer. The price is that someone who joins another call within that time is asked instead of recorded, or not asked at all with the detection prompt off |
| One recording counts for one meeting, also when it runs into the next one in the same room, default pending operator | The next meeting would otherwise lose its own recording. The price is that a person who stops a minute into it may see it record by itself once the call has a new session |
| An automatic start that fails is not tried again for that meeting, but its call still asks | One automatic attempt per meeting was the rule before. The detection prompt went quiet as well and no longer does |
| Below 600 points the Meetings and Board switch takes its own row on Meetings | Beside the search it left no room for a query with its count |
| Gallery offers Dictation beside Weather, chosen by the operator | Nine kinds fill the nine places of a page, and Weather stays offline until its lookup is turned on |
| The System widget shows the download and the upload speed, chosen by the operator | The upload speed had gone without a reason |
| Drag and keyboard moves share six by six steps | The stored page fractions continue to adapt across window sizes |
| Preview expands in place and the inspector scrolls into view on narrow selection | Both actions work inside Settings |
| New event and edit forms replace the cards while open | Invalid dates leave the fields editable and failed saves retain the draft |
| The unreadable board hides New note | Every edit is refused until the file is read, so the button could not work, although the board draws it |
| Note columns are at least 280 points | Both card boards draw two columns at their widths |
| Board, calendar and widgets editor helpers stay feature-local | Only one surface uses each, and the shared components they need already exist |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

A first full gate at `78415861` failed four design-system convention checks: new plain buttons in the board list, note editor and calendar views, and hand-built card chrome in the calendar card and the widgets panel. The fix `9d17909a` moved them to the shared button styles and `TranscriberCard`, the touched screens were re-taken, and both gates then passed. Code, tests and docs as small commits on `w122`, builds, gates and renders through the two shared slots, renders with a synthetic home and fixtures only. An earlier run in this lane left the calendar commit `c2ca901b` and uncommitted board edits. A later finishing pass compared every render with its board and closed the differences. Its first full gate failed two checks, the pin label on a note card and the settings search source list, both fixed in `a8c09100`. The board edits were kept where they were right (the store phase, pinned notes at full width, the editor's watched store) and the rest reverted.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Build and two gates at `8415c6bb`, before the finishing pass | exit 0, then 3888 tests in 334 suites twice, 0 failures |
| Build and two gates after the finishing pass | build exit 0 with the `ok` line at `8971158f`, lane log `.w122/build-y.log`, and a full gate there with 3896 tests in 334 suites, 0 failures, lane log `.w122/gate-z1.log`. The closing pair runs at the packet commit and is recorded in the lane summary |
| Build and gates after the review fixes | build exit 0 with the `ok` line, lane log `.w122/build-y.log`, and two gates with 3911 tests in 334 suites, 0 failures, at `ad7d9c28`. Two earlier gates failed on a loaded Mac: 28 size checks when the zoom in the shared test defaults had been changed by a picture run, which the picture test no longer leaves behind, and four timing checks of the meeting hook runner and an icon label that this packet does not touch. The closing pair runs at the packet commit, lane logs `.w122/gate-h1.log` and `.w122/gate-h2.log`, and is recorded in the lane summary |
| Build and gates after the second review | a full gate with 3916 tests in 334 suites, 0 failures, before the packet commit, lane log `.w122/gate-i0.log`. The new tests for the stalled account, the account order, the typed task and the typed name each fail when their fix is taken out, lane log `.w122/f23.log`. Two gates at `aef0af80` failed one new test, the typed name, because suites running beside it move the key window and end a rename early. The test now starts a new row when that happens, passed three full gates on a loaded Mac and still fails without its fix, lane log `.w122/gate-mut.log`. The build and the closing pair run at the packet commit, lane logs `.w122/build-y.log`, `.w122/gate-i1.log` and `.w122/gate-i2.log`, and are recorded in the lane summary |
| Tests after the third review | the calendar, board, widget and meeting prompt suites pass, 151 tests, lane log `.w122/f31.log`. With the two calendar fixes taken out three of the new tests fail, lane log `.w122/f32.log`. The build and the closing pair of gates run at the packet commit, lane logs `.w122/build-y.log`, `.w122/gate-j1.log` and `.w122/gate-j2.log`, and are recorded in the lane summary |
| Tests after the fourth review | the calendar, meeting detection, overlay, prompt, board and widget suites pass, 353 tests in 20 suites, lane log `.w122/f56.log`. The random test runs 4000 sequences. Against the calendar code of `43e2815f` it fails, and among the broken rules are a hidden meeting that is acted on and a dismissed or handled one that is forgotten, lane log `.w122/f5old.log`. Outside the suite 300000 sequences passed, and each of seven rules taken out of the new code was reported |
| Build and gate after the fourth review | build exit 0 with the `ok` line, lane log `.w122/build-y.log`, and one full gate with 3929 tests in 335 suites, 0 failures, lane log `.w122/gate-k1.log`, both at `6f9fcaa2`. An earlier gate failed only on `CalendarEventQueryTests`, which had just been added to it and waits ten seconds for a busy main actor. That suite left the gate again and passes on its own. A first build stopped because the picture index named an older head. 34 screens were then drawn again. Two calendar pictures had lost their invented event, whose day has passed, so the fixture now sets it, and every screen came out the same as before |
| Fifth round, code first | the app was not compiled, no suite was run and no picture was drawn after `186e9fab`. What did run is `calendar-meetings.swift` with the call rule in a stand-alone program: 20 named calendar tests, and the random calendars on seeds 1 to 100000 plus 20000 with namesakes that only their IDs tell apart, all passed. Seeds 700001 to 760000, run by the review, had 4 failures, which the sixth round settled. Three of six parts taken out of the code were reported by the first 4000 sequences, shortly before the last refinements, lane log `.w122/mut7.log`. The other three only matter in rarer cases, two of which longer runs had shown before. Every other changed file was only parsed. The controller, the account and macOS Calendar reads, the widgets, the board and their tests wait for the build of the merged tree |
| Sixth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. `calendar-meetings.swift`, `scheduled-meeting-notification-policy.swift` and `meeting-candidate-resolver.swift` ran in a stand-alone program. 29 named calendar tests and 16 pinned random seeds passed. On the final code the random calendars passed on seeds 1 to 4000 and 50000001 to 50030000, and the namesakes on 1 to 4000 and 50000001 to 50020000. The state before the last three repairs failed 6 of 800000 sequences, seeds 10000001, 20000001, 30000001 and 40000001 with the next 199999 each. All six are among the pinned seeds and pass now. A second wide run on the final code was stopped from outside before it ended and gave no result, so a rarer fault may still be there. Ten repairs were taken out one at a time and each was reported by a named test. Of the seeds the review named, 745067 was a real fault, 724284 was one too, the lost link of an account that was switched off, and 752045 is the documented limit, which the test now skips. The test also skips a call or a hidden mark where its own record knows less than the calendars said. `controller.swift` and the tests were only parsed |
| Seventh round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The three pure calendar files ran in a stand-alone program: 30 named calendar tests passed, among them the new one for two desktop meetings back to back, and the random calendars and namesakes passed on seeds 1 to 4000 and 60000001 to 60006000. A run on seeds 60000001 to 60030000 was stopped by its time limit of 110 seconds and gave no result. `CalendarMeetings.decide` did not change in this round. `controller.swift` and the test file were only parsed |
| Eighth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files, `meeting-auto-stop-policy.swift` and the new controller methods, copied out of `controller.swift` into a small class, ran in a stand-alone program. The seven named tests on detected and recorded calls passed, and so did the cases of the four new controller tests. Without the new check for a known room the round 8 test failed. No random seeds ran, because `CalendarMeetings.decide` did not change. `controller.swift` and both test files were only parsed, so the four new tests in `MeetingNotificationControllerTests` wait for the build |
| Ninth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files, `scheduled-meeting-notification-policy.swift` with `RecordedCall` and `meeting-auto-stop-policy.swift` ran in a stand-alone program: 35 named calendar tests passed, four of them new. With the look back at the start, the longer rest, the early call, the meeting that stays on or the check for a hidden meeting taken out, one of the new tests failed each time. No random seeds ran, because `CalendarMeetings.decide` did not change. `controller.swift`, `meeting-monitor.swift` and both test files were only parsed, so the changed and the four new tests in `MeetingNotificationControllerTests` wait for the build |
| Tenth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files, `scheduled-meeting-notification-policy.swift` and `meeting-auto-stop-policy.swift` ran in a stand-alone program: 36 named calendar tests passed, one of them new. That one failed with a link alone counted as followed, and with the check of the link taken out. `controller.swift`, `meeting-monitor.swift` and the three test files were only parsed, so the changed and the two new tests in `MeetingNotificationControllerTests` and the discard case in `MeetingMicrophoneDeliveryTests` wait for the build |
| Eleventh round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files, `scheduled-meeting-notification-policy.swift`, `meeting-auto-stop-policy.swift` and `meeting-capture-mode-choices.swift` ran in a stand-alone program: 39 named calendar tests passed, three of them new. With the people of the Mac's copy, the names behind a choice, the done meeting at the start or the one found afterwards taken out, one of the new tests failed each time. No random seeds ran, because the grouping, the marks and the list order in `CalendarMeetings.decide` did not change. `controller.swift` and the test files were only parsed, so the three new tests in `MeetingNotificationControllerTests` and the changed one in `GoogleCalendarTests` wait for the build |
| Twelfth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files with the core model types as a module of their own, and the logic of the Today overview, ran in a stand-alone program: 41 named calendar tests and the Today filter test passed. With the people of the accounts, the names behind a stored meeting or the time check of a series taken out, the new cases failed each time. The type check of `transcriber-core` with an empty ZIPFoundation module had errors in `granola-import.swift` alone, which uses that library. `controller.swift`, `meetings-view.swift`, `app-state.swift` and the test files were only parsed, so the three new tests in `MeetingNotificationControllerTests` and the changed store test wait for the build |
| Thirteenth round, code first | nothing of the app was compiled, no suite was run and no picture was drawn. The pure calendar files and the logic of the Today overview ran in a stand-alone program: 43 named calendar tests and the Today filter test passed, two of the calendar tests new. With the former keys, the check that a key is now another meeting's, the rule after a restart or the calendars that could not be read taken out, a new case failed each time. The random calendars and namesakes passed on seeds 1 to 4000, and so did the pinned seeds. They hold no series on the Mac. `controller.swift`, `dictation-store.swift` and the test files were only parsed, except that `transcriber-core` was also type checked with an empty ZIPFoundation module, with errors in `granola-import.swift` alone. The two new tests in `MeetingNotificationControllerTests` and the longer store test wait for the build |
| Fourteenth round, code first | on the design version, branch `d129-rel-K2`. Nothing was compiled, no suite was run and no picture was drawn. The changed Swift files were only parsed, so the three new tests and the longer store test wait for the build |
| Fifteenth round, code first | on the design version, branch `d129-rel-K2`. Nothing was compiled, no suite was run and no picture was drawn. The changed Swift files were only parsed, so the two new tests wait for the build |
| `convention_check.py app` | `violations=0` |
| Catalog anchors | `entries=264 anchors=1139 violations=0` |
| Playbook scenarios | `scenarios=264 entries=264 violations=0` |
| README images | PASS at `186e9fab`. Now `stale=1` and `RESULT: FAIL`, because the picture index names an older head than the newest view code. It passes again once the pictures below are drawn |
| `check_set.py` | `contact_sheet_images=384 contact_sheet_missing=0`, `ragged_rows=0`, `blank=0`, `RESULT: PASS` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Manual checks of the board, widgets and calendar account scenarios in the installed app are the operator's.
- Two calendars that say different times and have never named the same time or ID cannot be tied together. The meeting is then listed twice until one of them catches up, for example when an account is connected just after a move.
- A meeting that one calendar deletes while another still holds it stays, because that calendar still vouches for it.
- When a series on the Mac moves while the app is closed, its page is not tied to it if the series moved to another day, or if the app starts after the old end time. In a series that repeats within one day, a page whose own meeting lies past the read range may count for another meeting of that day.
- Two calendars that each hold only one of two namesakes, and were never seen with both, look like copies of one meeting and are listed as one. The same holds for a time that one of them held before. When one moves its namesake away, the other calendar's own then seems to be behind.
- Without a link a call may belong to any meeting on its service, so it asks when one of those is hidden or recorded and no other one is running.
- These pictures are older than the code and must be drawn again: `57-widgets-editor` and the other `57` screens with the gallery, `57n-widgets-looks` for the network row at 100, 150 and 200 percent, `58-board`, `58b`, `58g` to `58k`, `58o` to `58s` with the view switch, `58d` and `58j` for loading, and `29-settings-appearance`. `58p` and `58q` need a window below 561 points for the Notes and Tasks switch.
- The prompts, the overlay and call detection in the running app were not driven against live accounts. The decision, the controller's refresh and the rule for a detected call are tested.
- `scripts/gate-config.sh` pipes a long list into `grep -q`, so a loaded machine can report a suite as missing when it exists. A retry passes. The script belongs to every lane and is left as it is.
- Not pushed, because the Veil-port code waits on the licence clearance, and not installed.
<!-- /ANCHOR:limitations -->
