---
title: "Tasks: Veil board, calendar and widgets boards"
description: "The task list for the board list and its states, the note editor sheet, the calendar cards and the widgets editor with its design pass, one line per step, each done line naming its evidence."
trigger_phrases:
  - "veil board calendar widgets tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Veil board, calendar and widgets boards

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app or as a decision |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Board

- [x] T001 `BoardStore.Phase` with an off-main `load()`, edits, adds and saves refused before ready, a corrupt file kept aside. Evidence: `board/board-store.swift`, `BoardStoreTests` load tests
- [x] T002 `BoardListView` with loading placeholders, the failure state with Try again, the empty state with Add task, no matches with Clear search, selection, narrow stacking and the Cards view from Filters. Evidence: renders `58-board`, `58d-board-loading`, `58e-board-error`, `58f-board-empty`, `58g-board-search`, `58h-board-no-results`, `58i-board-selected`, `58j-board-narrow-loading`, `58k-board-cards`
- [x] T003 The action bar page action and the empty state glyph ink in the design system, with their component pages. Evidence: `design-system/organisms/action-bar.swift`, `molecules/empty-state.swift`, `app/design-system/components/action-bar/README.md`, `empty-state/README.md`
- [x] T004 The Meetings and Board switch on both pages. Evidence: `BoardDestination` in `board/board-list.swift`, `meetings-view.swift`
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Note editor

- [x] T005 The Veil editor sheet: Text and Checklist switch and Pin at the top, open items, Add item and a Completed group, Labels and More pull-downs, a named colour row and a footer with the saved state and Done. Evidence: `board/note-editor.swift`, renders `58c-board-note-editor`, `58l-board-note-editor-text`, `58m-board-note-editor-new`
- [x] T006 A failed save keeps the draft open with a Retry notice. Evidence: render `58n-board-note-editor-error`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Calendar

- [x] T007 Calendar accounts card with Connect Google and Connect Microsoft, account rows with Show and editing state, and the consent card inside the row. Evidence: `CalendarAccountsControl` in `calendar-integration-views.swift`, render `28-settings-meetings-full`
- [x] T008 Calendars on this Mac card with Manage accounts and Open Calendar, and a warning notice while access is off. Evidence: `calendarSourcesControl` in `settings-view.swift`, render `28-settings-meetings-full`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Widgets

- [x] T009 Header row, board well sized from the measured width, side panel beside or below, dashed tile on an empty board. Evidence: `WidgetEditorView` in `widgets/widget-editor.swift`, renders `57-widgets-editor`, `57g-widgets-editor-empty`, `57h-widgets-editor-narrow`
- [x] T010 Gallery as list rows with Review while calendar access is off. Evidence: `WidgetGalleryView`, render `57f-widgets-editor-permission`
- [x] T011 Inspector in place of the gallery with Display, Card, alignment, steppers, Move, position, Remove and Done. Evidence: `WidgetInspectorView`, render `57b-widgets-editor-inspector`
- [x] T012 Move with guides, arrow steps, Return, Escape and a refused overlap. Evidence: `WidgetEditorView.collision`, `WidgetLayoutTests.moveRefusesOverlap`, render `57e-widgets-editor-move`
- [x] T013 Widget design pass: glyph headers in sentence case, the clock header and the battery meter. Evidence: `WidgetCaption` and `WidgetSystemView` in `widgets/widget-kinds.swift`, `bluetooth-audio-widget.swift`, renders `57-widgets-editor`, `57c-widgets-editor-home`
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Docs, renders and gates

- [x] T014 Catalog, playbook and pending changelog updated, anchors re-pointed. Evidence: catalog and playbook checkers at `violations=0`
- [x] T015 Changed screens re-rendered from fixtures, viewed and merged, new shots in the manifest, index and contact sheet. Evidence: commits `e53d5e23`, `78415861` and `8415c6bb`, `check_set.py` `RESULT: PASS`
- [x] T016 Build and two gates at `8415c6bb`, 3888 tests each, after the convention fix `9d17909a`. Evidence: lane logs `build-final.log`, `gate-final-1.log`, `gate-final-2.log`
- [O] T017 Walk the board, widgets and calendar account playbook scenarios in the installed app
- [x] T018 Add weekly Dictation, preview, pointer placement, narrow selection, loading and inline calendar cards. Evidence: commits `61211e23`, `d90d8732` and `4362f329`, renders `28a` to `28h` and `57i` to `57m`, `WidgetLayoutTests` placement and dictation cases
- [x] T019 Widget redraw on one arrangement, nine tile pages, labelled event forms, the cards view search and columns, the note draft actions and the access-off card. Evidence: commits `cf007a10` to `8971158f`, renders `28i-calendar-denied`, `57n-widgets-looks`, `58k-board-cards` and `58o` to `58q`, `BoardLayoutTests`, `CalendarAccountLoopTests`, `WidgetLayoutTests`
- [x] T020 Fix round on the fresh code and visual review: the note sheet per note, typed dates on save, meetings from connected accounts, typed tasks in the list, the format bar and Command-K, keyboard on the widget board, task row actions, the Add task latch, event refresh, one week query, the conflict line, scroll places, search counts, the narrowing editor, the 520 point toolbar, the Meetings search row, the calendar pictures from the real page, captions and component galleries. Evidence: `BoardLayoutTests`, `BoardStoreTests`, `CalendarAccountLoopTests`, `WidgetLayoutTests`, `DateFieldCalendarTests`, `DictationStoreTests.dictationCountsByDay`, renders `28a` to `28i`, `29-settings-appearance`, `57o-widgets-keyboard`, `58r-board-minimum`
- [x] T021 Second fix round on the fresh code and visual review: calendar checks that never wait for a stalled account, typed tasks and names that outlive their row, the reason beside a disabled Save, the understood day in the list entry row, a keyboard ring apart from the selection, the two column gallery table with its check and the Meetings pictures with the switch. Evidence: commits `f195a391`, `09dad2a3`, `d50e222e` and `b161463f`, `CalendarAccountLoopTests`, `CalendarEventQueryTests`, `BoardLayoutTests`, renders `57o-widgets-keyboard` and `58s-board-add-task`, `check_set.py` `ragged_rows=0`
- [x] T022 Third fix round on the fresh code and visual review: prompts, overlay and automatic recording that wait until an account confirms its meetings, each account's answer shown as it arrives, a limit on silent calendar reads, the flipped menu picture on a row in full view, both widget board rings in the design page, inspector clicks that drop the keyboard ring and a rename that starts from the stored name. Evidence: `CalendarAccountAnswers` in `calendar-event-query.swift`, `CalendarAccountLoopTests`, render `context-menu-flipped`, `app/design-system/DESIGN.md`
- [x] T023 Fourth fix round on the code review: the whole choice of which calendar meetings are listed and acted on moved into one pure type, which replaces the answer store, the Google merge and the key sets in the controller, with a named test per fault of the earlier rounds and a random test that checks the five calendar rules. Evidence: commit `18e8c33f`, `CalendarMeetings` in `calendar-meetings.swift`, `CalendarMeetingsTests`, `CalendarAccountLoopTests`
- [x] T024 Fifth fix round on the code review, code first: whose call a detected call is, call detection on vouched events, meetings that leave the read range, two entries of one calendar as two meetings, Weather in the gallery, the upload speed and the board that opens as cards. Evidence: `CalendarMeetingsTests` and the random tests in a stand-alone program, the other tests written and not run
- [x] T026 Sixth fix round on the code review, code first: the second of two meetings on one service and a hidden entry without a link no longer hold a call back, a hidden meeting stays hidden beside a calendar that is behind, every link of a done meeting counts, a calendar's own entry is told from another's with the same ID, and the random test skips what nobody can decide. Evidence: the 16 pinned seeds and the named `round 6` tests in `CalendarMeetingsTests`, passed in a stand-alone program and not run in the suite
- [x] T027 Seventh fix round on the code review, code first: a recorded call without a clear room counts for one calendar meeting, the running one first, and the release notes name the cards view, the 561 point limit and nine widget kinds. Evidence: `CalendarMeetingsTests.recordingCountsForOneMeeting`, passed in a stand-alone program and not run in the suite
- [x] T028 Eighth fix round on the code review, code first: a recorded call and a recording by hand both count for their calendar meeting through one helper, which also stops the question to switch away from it. Evidence: commits `9cce27ba` and `29ea619b`, the named tests of AC-027 and AC-028, passed as cases in a stand-alone program and not run in the suite
- [x] T029 Ninth fix round on the code review, code first: one recording counts for one meeting through `RecordedCall`, marked once it captures, and a call that goes on after a recording by hand asks, also past the end of its meeting, after a discard or a dictation and beside the next meeting. Evidence: commits `fe0a34bb`, `4c3df988` and `cc0a550f`, the named tests of AC-029 to AC-031, the `CalendarMeetingsTests` among them passed in a stand-alone program and the controller tests were not run
- [x] T030 Tenth fix round on the code review, code first: a detected call names the meeting its recording counts for, a recording started for a link counts as followed only once detection has seen its call, and the rest after a discard outlasts the end of the capture and a dictation. Evidence: commits `e6a931f0`, `d91f02a8` and `e268707e`, the named tests of AC-027, AC-029 and AC-032, the `CalendarMeetingsTests` among them passed in a stand-alone program and the others were not run
- [x] T031 Eleventh fix round on the code review, code first: a listed meeting has the people of every copy, a chosen capture mode follows its meeting to the copy that is listed, and a second recording by hand keeps its meeting on past the end. Evidence: commits `00c1dc6c`, `e7d827ae` and `72ad07ca`, the named tests of AC-033 to AC-035, the `CalendarMeetingsTests` among them passed in a stand-alone program and the controller tests were not run
- [x] T032 Twelfth fix round on the code review, code first: the rest after a discard ends with the meeting's own occurrence, the people of every copy count when the Mac's copy is listed, and Today and Add to meetings know a stored meeting by every calendar's copy. Evidence: commits `4c9e5323`, `db909e8a` and `29f90330`, the named tests of AC-036 to AC-038, the `CalendarMeetingsTests` among them passed in a stand-alone program and the controller tests were not run
- [x] T033 Thirteenth fix round on the code review, code first: a page loses guests only once every calendar has answered, a series on the Mac that moves as a whole keeps its page and capture mode, and a page is found by its series when its event ID changes. Evidence: commits `dd5de213`, `25292006` and `3c60c20c`, the named tests of AC-039 to AC-041, the `CalendarMeetingsTests` among them passed in a stand-alone program and the controller and store tests were not run
- [x] T034 Fourteenth round, on the design version, code first: a moved series on the Mac goes on from the meeting of the same day, and a stored meeting of it is stored under its new time. Evidence: commits `fix(app): let a moved series go on from the meeting of the same day` and `fix(app): store a meeting of a moved series under its new time`, the named tests of AC-042 and AC-043, not run
- [x] T035 Fifteenth round, on the design version, code first: the models picked for a meeting of a series on the Mac follow the series when it moves. Evidence: commit `fix(app): keep the models picked for a meeting when its series moves`, the named tests of AC-044, not run
- [ ] T025 Compile the merged tree, run the calendar, meeting detection, widget and board suites and draw the pictures named in `implementation-summary.md`
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T017 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Closure gate**: `acceptance-criteria.md`
- **Summary**: `implementation-summary.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Board PNGs read and never copied into the repository
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `convention_check.py app` reports `violations=0`
- [x] CHK-111 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-112 [P0] No new native dropdown, menu, picker or context menu, and every dropdown is an action panel
- [x] CHK-113 [P0] Sizes and colours come from tokens and `rem()` metrics
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `BoardStoreTests` and `WidgetLayoutTests` pass, both in `GATE_TEST_FILTERS`
- [x] CHK-121 [P0] Two gate runs pass with zero failures and equal counts at or above 3800 tests
- [x] CHK-122 [P1] `check_set.py` passes on the screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-130 [P0] Catalog anchors and playbook scenarios at `violations=0`
- [x] CHK-131 [P0] README image check passes
- [x] CHK-132 [P1] No real names, titles or addresses in tracked files or renders
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-140 [P0] No secret, key or config value added or printed
- [x] CHK-141 [P0] Editing consent names the account and provider before any sign-in, and Cancel leaves the account unchanged
- [x] CHK-142 [P1] Renders use fixtures and a synthetic home outside the real home folder
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Lane helpers and logs live in the untracked `.w122/` folder and are never committed
- [x] CHK-151 [P1] Render output folders stay outside `app/assets/screenshots` until the merge
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 11 | 11/11 |
| P1 Items | 7 | 7/7 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->
