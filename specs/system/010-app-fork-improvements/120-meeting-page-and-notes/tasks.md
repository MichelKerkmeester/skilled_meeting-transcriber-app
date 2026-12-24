---
title: "Tasks: Meeting page and notes"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "meeting page and notes tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Meeting page and notes

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

`APP` is `app/native/sources/native-app/`. `WORK` is `~/transcriber-recovery/lanes/w120/work/`, the lane helper folder outside the repository.

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. A `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at.
<!-- /ANCHOR:notation -->

---

The ticks are those of the first landing. An open task belongs to the notes editor, which is being rebuilt, or needs that editor to be whole.

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Review the inherited working tree diff from the earlier session and keep, fix or drop each change (`APP`). Verify: `git diff --stat 1cdab970` lists only the files this packet names. [VERIFIED_AT:9228a3c8]
- [x] T002 Record the checker baselines at the start commit. Verify: `check_catalog_anchors.py` prints `violations=0` and `check_playbook_scenarios.py` prints `violations=0` at `1cdab970`. [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Move Copy notes, Ask and Actions to the page header under the path bar (`APP/meeting-detail-view.swift`). Verify: the action bar header guard in `action-bar-header-tests.swift` passes and finds no `.footer` placement. [VERIFIED_AT:9228a3c8]
- [ ] T004 Remove the fixed notes toolbar and float a compact bar over a text selection (`APP/notes-block-editor.swift`, `APP/design-system/organisms/notes-toolbar.swift`, `APP/design-system/tokens/notes-editor-metrics.swift`). Verify: render `04t-notes-select-1440.png` shows the bar above the selected task and `07-meeting-recording-side-by-side.png` shows no toolbar.
- [ ] T005 Parse `***`, `---` and `___` lines as dividers and keep the characters on serialize (`APP/notes-block-document.swift`). Verify: the divider round trip test in `notes-block-editor-tests.swift` passes.
- [x] T006 Make crumbs open their page and give back and forward one app-wide page history (`APP/app-state.swift`, `APP/controller.swift`, `APP/dashboard-root-view.swift`, `APP/design-system/organisms/meetings-folder-browser.swift`, `APP/design-system/molecules/pane-header.swift`, `APP/insights-view.swift`). Verify: the meeting visits test passes. [VERIFIED_AT:9228a3c8]
- [x] T007 Add the speaker people picker (`APP/transcript-speaker-picker.swift`, `APP/design-system/molecules/transcript-turn.swift`, `APP/meeting-speaker-assignment-view.swift`). Verify: the three picker tests in `transcript-turns-tests.swift` pass. [VERIFIED_AT:9228a3c8]
- [ ] T008 Show the compact empty notes row with an Add notes button (`APP/design-system/molecules/empty-state.swift`, `APP/meeting-detail-view.swift`). Verify: renders `04m-meeting-notes-1440.png` and `10-meeting-processing.png` show the one-row empty state.
- [x] T009 Keep the sidebar count on one line and drop the second processing spinner (`APP/design-system/organisms/sidebar-view.swift`, `APP/design-system/molecules/notice.swift`). Verify: `design-system-molecule-tests` passes with `00:00 of audio` unchanged. [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T010 Run the app gate twice on the final tree (`WORK/gate.sh`). Verify: both logs report zero failures and equal test counts above 3800.
- [x] T011 Re-render every changed screen and component and update the library (`app/assets/screenshots/`). Verify: `check_set.py` and `check_readme_images.py` print PASS. [VERIFIED_AT:9228a3c8]
- [x] T012 Update the feature catalog, playbook, changelog and design-system package (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/design-system/`). Verify: anchors and playbook checkers print `violations=0`. [VERIFIED_AT:9228a3c8]
- [x] T013 Keep Copy and Ask once, in the page header (`APP/meeting-detail-view.swift`, `APP/meeting-page-models.swift`). Verify: `tabRowDrawsOnlyTabActions` passes and render `04m-meeting-notes-1440.png` shows each action once. [VERIFIED_AT:9228a3c8]
- [ ] T014 Read every run of three or more markers as a divider on load, typing and paste (`APP/notes-block-document.swift`, `APP/notes-block-editor.swift`). Verify: the divider load, paste, typing and undo tests in `notes-block-editor-tests.swift` pass.
- [x] T015 Give a history step one state and one entry, and drop the crumb's Equatable (`APP/controller.swift`, `APP/design-system/molecules/pane-header.swift`). Verify: `crossTabStepKeepsRealVisits` and `stepPageSetsTabBeforeNavigation` pass. [VERIFIED_AT:9228a3c8]
- [ ] T016 Hide the floating bar until its width is measured (`APP/notes-block-editor.swift`). Verify: renders `04t-notes-select-1440.png` and `04w-notes-narrow-740.png` show the bar inside the prose column.
- [ ] T017 Give the narrow notes board its own render and re-take what changed (`app/assets/screenshots/`). Verify: `04n` and `04w` differ, `check_set.py` and `check_readme_images.py` print PASS.
- [ ] T018 Clip the grouped task list above the empty notes row (`APP/notes-block-editor.swift`). Verify: renders `04q-notes-drag-1440.png` and `04v-notes-tasks-1440.png` show no overlap.
- [ ] T019 Keep one text on screen and in the document, with whole-document undo steps (`APP/notes-block-editor.swift`, `APP/notes-block-document.swift`). Verify: the paste undo, caret, typed marks and joined block tests in `notes-block-editor-tests.swift` pass.
- [ ] T020 Save the first text typed or pasted into empty notes (`APP/notes-block-editor.swift`). Verify: `emptyNotesSaveTheirFirstText` and `chapterOnlyNotesTakeText` pass.
- [ ] T021 Keep clock lines visible, read a dash run under a pipe line as a divider and split dividers out of source paragraphs (`APP/notes-block-document.swift`, `APP/notes-block-editor.swift`). Verify: the clock line, pipe line and source paragraph tests pass.
- [ ] T022 Report block frames to a page that starts listening late, and place markers on their text line (`APP/notes-block-editor.swift`). Verify: `settledNotesReportTheirFrames` and `markersFollowTheTextLine` pass and render `08-meeting-recording-narrow.png` shows its bullets.
- [x] T023 Open the Actions panel under the header button (`APP/meeting-detail-view.swift`). Verify: render `04b-meeting-action-panel.png` shows the panel at the top right. [VERIFIED_AT:9228a3c8]
- [x] T024 Draw each tab row from one list of tab actions (`APP/meeting-page-models.swift`). Verify: `tabActionsBelongToTheirTab` and `tabRowDrawsOnlyTabActions` pass. [VERIFIED_AT:9228a3c8]
- [x] T025 Give the people picker a true short reason and the name the page shows (`APP/transcript-speaker-picker.swift`). Verify: `speakerPickerReason` passes and render `05p-meeting-transcript-speaker-picker.png` shows the picker. [VERIFIED_AT:9228a3c8]
- [ ] T026 Render the speaker picker and live empty notes, and bring the design system, catalog and state texts to the header bar (`app/assets/screenshots/`, `app/design-system/`). Verify: `check_set.py` prints PASS and render `07n-meeting-recording-no-notes-1440.png` shows one empty row.
- [ ] T027 Read an edit from the replaced range and its new text, so only the touched lines change (`APP/notes-block-editor.swift`, `APP/notes-block-document.swift`). Verify: `replacingAnySelectionKeepsTheRest`, `deletingWholeLinesLeavesNoneBehind`, `replacedLineKeepsTheLineBelow` and `backspaceAcrossAHiddenChapterLine` pass.
- [ ] T028 Keep the marker, state and owner of a line when lines are pasted above it or typed below it (`APP/notes-block-editor.swift`, `APP/notes-block-document.swift`). Verify: `linesPastedAboveKeepTheMarkedLine` and `taskKeepsItsMetadataAboveASecondLine` pass.
- [x] T029 Say the shown name in the New person dialog and the Undo toast (`APP/transcript-speaker-picker.swift`, `APP/meeting-detail-view.swift`). Verify: `speakerPickerSections` passes. [VERIFIED_AT:9228a3c8]
- [ ] T030 Draw every picture from one page history and re-take the slash board (`app/assets/screenshots/`). Verify: render `04s-notes-slash-1440.png` shows a live Back button and `check_set.py` prints PASS.
- [x] T031 Place the action bar at the top in every comment, catalog, playbook and design system text (`APP/design-system/organisms/action-bar.swift`, `app/feature-catalog/`). Verify: `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`. [VERIFIED_AT:9228a3c8]
- [x] T040 Make the newest meeting line a required value of the place row and drop the lower height, also in the empty library and while a folder is renamed (`APP/design-system/organisms/meetings-folder-browser.swift`, `APP/meetings-view.swift`). Verify: `placeRowsShareOneHeight` and `renamedPlaceRowKeepsItsHeight` pass, and both fail on the earlier source. [VERIFIED_AT:239974fb]
- [x] T041 Re-take the pictures that show the place column and add one at 150 percent (`app/assets/screenshots/`). Verify: `check_set.py` and `check_readme_images.py` print PASS. [VERIFIED_AT:239974fb]
- [x] T042 Fit the name field inside the place row at 22 points, picture a folder being renamed and give the empty folder of the column gallery a count of 0 (`APP/design-system/organisms/meetings-folder-browser.swift`, `APP/design-system/organisms/editable-table.swift`). Verify: `renamedPlaceRowKeepsItsHeight` fails with the 28 point field and passes with this one at 100 and 150 percent. [VERIFIED_AT:4c651dfe]
- [x] T061 Let a kept recording grow in the recordings folder beside its reference and repair, attach, join or ask at launch (`APP/meeting-recording-writer.swift`, `APP/meeting-session.swift`, `APP/controller.swift`). Verify: `MeetingCrashRecoveryTests` passes. [VERIFIED_AT:23a86f0f]
- [x] T062 Look once a second whether an in-person microphone still delivers (`APP/meeting-session.swift`, `APP/meeting-mic-health-tracker.swift`). Verify: `MeetingMicrophoneArrivalTests` passes. [VERIFIED_AT:a0858245]
- [ ] T032 Read and draw stored lines by line feeds and write the stored ending back (`APP/notes-block-document.swift`, `APP/notes-block-editor.swift`). Verify: `foundCaseHolds` and `backspaceBelowANestedList` pass.
- [ ] T033 Hold the editor against a plain text model with seeded random edits in the gate, and fix and name every case it finds (`app/native/tests/transcriber-tests/notes-block-editor-random-tests.swift`, `scripts/gate-config.sh`). Verify: `randomEditsMatchThePlainTextModel` passes.
- [x] T034 Place the page action bar at the top in the user guide, README, maintenance, design system and picture texts, and open the Ask panel in the compact render (`app/assets/screenshots/`, `APP/meetings-view.swift`). Verify: `check_set.py` and `check_readme_images.py` print PASS. [VERIFIED_AT:9228a3c8]
- [x] T049 Start the microphone without waiting for system audio, keep an open macOS question off the clock and retire a call tap that never answers (`APP/meeting-capture-lifecycle.swift`, `APP/meeting-capture-status.swift`). Verify: the suites `MeetingStartSourceTests` and `MeetingStartTests` pass. [VERIFIED_AT:93cfc522]
- [x] T050 Place late system audio on the clock of the microphone (`APP/meeting-session.swift`, `APP/meeting-recording-writer.swift`, `APP/wav-writer.swift`). Verify: `lateAudioIsAligned` and `retriedAudioIsRecorded` pass. [VERIFIED_AT:93cfc522]
- [x] T051 Show Starting until sound is recorded and a notice with two ways on after a failure (`APP/meeting-detail-view.swift`, `APP/meetings-view.swift`, `APP/meeting-start-notices.swift`). Verify: renders `07e` to `07i` show them. [VERIFIED_AT:c92d2609]
- [x] T052 End the recording status of a deleted draft and of old empty rows (`app/native/sources/transcriber-core/dictation-store.swift`). Verify: `deletedDraftEndsRecording` and `settlesOldRows` pass. [VERIFIED_AT:c92d2609]
- [x] T054 Start system audio again after a question that outlived its start (`APP/meeting-capture-lifecycle.swift`). Verify: `questionOutlivesTheStart` and `answeredAudioIsRecorded` pass. [VERIFIED_AT:5447e022]
- [x] T055 Count a tap as joined only when macOS allows it or it gave a sound, and name a refused or silent one (`APP/core-audio-system-recorder.swift`, `APP/meeting-capture-lifecycle.swift`, `APP/meeting-session.swift`, `APP/meeting-capture-status.swift`). Verify: `silentRefusal`, `openBeforeTheAnswer`, `silentWithoutAnAnswer` and `unheardSilenceKeepsTheClock` pass. [VERIFIED_AT:5447e022]
- [x] T056 Close the open page of another meeting after a start that kept nothing and show the notice over All activity and People (`APP/controller.swift`, `APP/meetings-view.swift`). Verify: `failedStartLeavesAnotherMeeting` passes. [VERIFIED_AT:5447e022]
- [x] T057 Say Starting in the compact list and drop the recording icon while a meeting starts (`APP/meetings-list-layout.swift`, `APP/meetings-view.swift`, `APP/activity-list-layout.swift`). Verify: `startingRow` passes and render `07k` shows it. [VERIFIED_AT:5447e022]
- [x] T058 Read the stored answer for the System Audio row, wait while the question is open and open System Settings after a refusal (`APP/core-audio-system-recorder.swift`, `APP/settings-view.swift`, `APP/onboarding-view.swift`). Verify: `unansweredIsNotGranted` and `waitsForTheAnswer` pass. [VERIFIED_AT:a9a1dfe8]
- [x] T059 Leave the recording sentence out while paused, offer Open permissions and name the permission only when it is not allowed (`APP/meeting-capture-status.swift`, `APP/meeting-start-notices.swift`, `APP/meeting-capture-lifecycle.swift`). Verify: `pageCopy` and `permissionIsNamed` pass and renders `07f`, `07j` and `07l` show it. [VERIFIED_AT:a9a1dfe8]
- [x] T060 Leave the recording elsewhere section out while a meeting starts (`APP/meetings-list-layout.swift`, `APP/meetings-view.swift`). Verify: `actionPanelExplainsRecordingOwnership` passes. [VERIFIED_AT:a9a1dfe8]
- [ ] T053 Start a first recording under a new identity on a real Mac, answer the system audio question late and refuse it once. Verify: the microphone records from the start and the note follows the answer.
- [x] T043 Put the Today band back above the merged browser with its cards, keys and menus, and keep the Up next line for the folded band (`APP/meetings-view.swift`, `APP/meetings-today-overview.swift`). Verify: `TodayBandPageTests` passes, and fails with the band taken out. [VERIFIED_AT:a756756b]
- [x] T044 Give the band a compact form, one scrolling row for a long day and a remembered fold (`APP/meetings-today-overview.swift`, `APP/models.swift`). Verify: `roomAtActualSize` and `todayBandHeights` pass. [VERIFIED_AT:a756756b]
- [x] T045 Name missing calendar access with one button, a close button and a switch in Settings, and read three days ahead (`APP/controller.swift`, `APP/calendar-monitor.swift`, `APP/settings-view.swift`). Verify: `TodayBandCalendarTests` passes. [VERIFIED_AT:a756756b]
- [x] T075 Let the keys, the Actions panel and the bar of the narrow page reach only what Icons and Columns mark, and name the meeting in every delete question (`APP/meetings-view.swift`, `APP/meeting-discard.swift`). Verify: `placeMarked`, `meetingMarked` and `meetingDeleteQuestion` pass. [VERIFIED_AT:f53b46d3]
- [x] T076 Give Stop, Pause and the capture mode only to the meeting that records (`APP/app-state.swift`, `APP/meetings-list-layout.swift`, `APP/meetings-today-overview.swift`). Verify: `leftOverRecording` and `liveControlsFollowActiveSession` pass. [VERIFIED_AT:6e13a1c2]
- [x] T077 Count the columns of the icon grid from its own width on every page, and take the narrow pictures again (`APP/meetings-view.swift`, `app/assets/screenshots/`). Verify: `narrowIcons` and `todayBandIconsZoomed` pass and `check_set.py` prints PASS. [VERIFIED_AT:5f5e4abd]
- [x] T078 Let an ended sheet leave its window in the test host, so the test on blocked meeting commands sees them come back (`app/native/tests/headless-presentation-test-support/`). Verify: `meetingCommandsRespectModalCancellation` passes. [VERIFIED_AT:614ace05]
- [x] T079 Join the next meeting with one Command-T, and let the band, the narrow list and the bar name only the meeting that records (`APP/meetings-view.swift`, `APP/today-finished-group.swift`, `APP/meetings-list-layout.swift`). Verify: `commandTJoins`, `commandT` and `leftOverRecording` pass. [VERIFIED_AT:976eb53a]
- [x] T080 Keep a click on Stop or a capture icon from opening the meeting (`APP/meetings-today-overview.swift`). Verify: `controlClicks` passes. [VERIFIED_AT:976eb53a]
- [x] T046 Correct the catalog, playbook, design system, changelog, user guide and packet 112, and take the pictures again (`app/feature-catalog/`, `app/assets/screenshots/`). Verify: `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_set.py` and `check_readme_images.py` report no violation. [VERIFIED_AT:110406d1]
- [x] T047 Run the card and row shortcuts and the Actions panel keys on the narrow page, and open a meeting on one click where no preview pane shows (`APP/meetings-view.swift`). Verify: `narrowEventKeys`, `narrowRowKeys`, `click` and `todayBandActionsZoomed` pass. [VERIFIED_AT:0cc609ef]
- [x] T048 Bring back the band of a folder, the smaller card corner and a dimmed Stop, and take the changed pictures again (`APP/meetings-list-layout.swift`, `APP/meetings-today-overview.swift`, `app/assets/screenshots/`). Verify: `folder` and `bandScope` pass and `check_set.py` prints PASS. [VERIFIED_AT:3112df23]
- [x] T035 Open the place on a click of any path part, with the menu behind a caret, the folded parts in a list and the narrow page on the same bar (`APP/design-system/organisms/meetings-folder-browser.swift`, `APP/meetings-list-layout.swift`, `APP/meetings-view.swift`, `APP/meeting-detail-view.swift`). Verify: `path-bar-navigation-tests.swift` passes and all ten of its tests fail at 702ff130. [VERIFIED_AT:033a2d4f]
- [x] T036 Draw the path bar at rest, pointed at, focused, folded and narrow, and re-take what the wider carets moved (`app/assets/screenshots/`). Verify: `path-bar.png` and `01q-folder-browser-path-hidden.png` show each state and `check_set.py` prints PASS. [VERIFIED_AT:4ce63d7f]
- [x] T037 End the search and the person filter and leave People on a path click and on a pick from its menu, and list the places at the narrow library root and the subfolders in a narrow folder (`APP/meetings-view.swift`, `APP/meetings-list-layout.swift`). Verify: `path-bar-navigation-tests.swift` passes, and without the resets five of its tests fail. [VERIFIED_AT:033a2d4f]
- [x] T038 Draw the narrow library root and keep the narrow icon grid inside the page (`app/assets/screenshots/`). Verify: `01d-meetings-narrow-root.png`, `01z-meetings-compact-rail-root.png` and `01j-meetings-grouped-narrow.png` show the whole path row and `check_set.py` prints PASS. [VERIFIED_AT:033a2d4f]
- [x] T039 Bring the list back to its top on a path click in every view and on a narrow window (`APP/meetings-view.swift`). Verify: the `scrollsToTop` tests in `path-bar-navigation-tests.swift` pass, and five of their seven cases fail without the change. [VERIFIED_AT:4fe30f34]
- [x] T070 List everyone in the people picker, choose the namesake on New person and build a long list only where it is in view (`app/native/sources/transcriber-core/dictation-store.swift`, `APP/meeting-speaker-assignment-view.swift`, `APP/design-system/organisms/action-panel.swift`). Verify: `pickerFindsEveryone`, `newPersonChoosesTheNamesake`, `newPersonWithTwoNamesakes` and `longListKeepsItsHeight` pass. [VERIFIED_AT:8e3b1ada]
- [x] T071 Let every write of a speaker pick answer whether it was saved, say so and put a split line back (`APP/transcript-speaker-picker.swift`, `APP/meeting-detail-view.swift`, `APP/controller.swift`). Verify: `failedSaveSaysSo` passes with a store that refuses the write. [VERIFIED_AT:8e3b1ada]
- [x] T072 Send the mouse buttons and the swipe through the page history, drop visits whose page is gone, and give Back on a meeting its chat or its list (`APP/app-state.swift`, `APP/controller.swift`, `APP/page-history-routing.swift`). Verify: `oneHistory`, `backSkipsWhatIsGone`, `backFromAFirstMeetingAndAChatSource`, `vanishedVisits` and `backWithoutAnEarlierVisit` pass. [VERIFIED_AT:a374abea]
- [x] T073 Hold Command-N, Command-[, Command-] and the keys of Insights while search or the meeting reminder covers the page (`APP/dashboard-root-view.swift`, `APP/insights-view.swift`). Verify: `coveredPageKeepsStill` passes. [VERIFIED_AT:5bdb9b7d]
- [x] T074 Say in the changelog and the catalog that new live lines cannot be named yet (`app/changelog/v0.1.1.0.md`, `app/feature-catalog/meeting-recording/live-transcript.md`). Verify: `check_catalog_anchors.py` prints `violations=0`. [VERIFIED_AT:049e94cd]
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining [VERIFIED_AT:9228a3c8]
- [ ] Both gate runs pass and every changed render was viewed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References
<!-- FILL: Name the spec and plan files. Add the decision record when the packet has one. GOOD: Specification: `spec.md`. Plan: `plan.md`. WEAK: See the other docs. -->

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist
<!-- FILL: Fill each checklist section below. GOOD: Each CHK line names the command that answers it. WEAK: The checklist is done. -->

<!-- ANCHOR:protocol -->
## Verification Protocol
<!-- FILL: Keep the three rows and add the rule this packet uses for a blocked task. GOOD: P0 blocks close. P1 needs a recorded reason. WEAK: Follow the priorities. -->

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md, REQ-001 to REQ-013 [VERIFIED_AT:abf953b5]
- [x] CHK-002 [P0] Technical approach defined in plan.md [VERIFIED_AT:9228a3c8]
- [x] CHK-003 [P1] Dependencies identified: the action panel, the speaker assignment model and the render harness [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Both builds compile with zero errors and `convention_check.py` reports zero violations on the changed Swift [VERIFIED_AT:9228a3c8]
- [x] CHK-011 [P0] The design-system convention ratchet holds, with no raw colours added [VERIFIED_AT:9228a3c8]
- [x] CHK-012 [P1] A picker with no source line offers no rows, and a reserved label offers only the line pick [VERIFIED_AT:9228a3c8]
- [x] CHK-013 [P1] The molecule tier rule holds: the transcript turn takes a trigger closure instead of an organism [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met, see `acceptance-criteria.md`
- [ ] CHK-021 [P0] Every changed render viewed and compared with the start commit
- [ ] CHK-022 [P1] Edge cases tested: reserved labels, a selection near the top edge, a narrow 740 point window
- [x] CHK-023 [P1] Undo after a speaker pick restores the transcript and the previous name [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

The review of the first build named two P1 and four P2 findings. T013 to T017 fix each at its source, and T018 fixes an overlap found while viewing the renders. A second review named two P0, two P1 and eight P2 findings, and T019 to T026 fix them at the source together with the same faults found beside them. A third review named two P0, two P1 and four P2 findings, and T027 to T031 fix those the same way. A fourth review named two P2 findings, and T032 to T034 fix them with the faults a random edit test found beside them. The divider fix covers load, typing and paste, not only the reported load path.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secrets touched. The change is view code and fixture renders [VERIFIED_AT:9228a3c8]
- [x] CHK-031 [P0] The new person name is trimmed and an empty name adds nobody [VERIFIED_AT:9228a3c8]
- [x] CHK-032 [P1] N/A. No auth surface changed [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks name the same requirements [VERIFIED_AT:abf953b5]
- [x] CHK-041 [P1] Code comments state the durable why and carry no packet or task ids [VERIFIED_AT:9228a3c8]
- [x] CHK-042 [P2] Design-system READMEs, catalog, playbook and changelog updated [VERIFIED_AT:9228a3c8]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Render scratch output lives under `/tmp` and lane helpers outside the repository [VERIFIED_AT:96838c8d]
- [x] CHK-051 [P1] No temporary file is tracked [VERIFIED_AT:96838c8d]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 6/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->

---
