---
title: "Tasks: App performance"
description: "The ordered tasks of the performance packet, one per item or slice."
trigger_phrases:
  - "app performance tasks"
  - "app performance checklist"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: App performance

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the checked plan and carry its items into the packet (`slices.md`). Verify: PF-01 to PF-16, the slices, the budget and the order stand there.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Slice 0, counters and budget (`app/native/tests/transcriber-tests/performance-budget-tests.swift`). Written for the counters of this tree, with the connection limits at 0 and a scroll step. Verify: five runs pass. This version has not run. Of the first version on `w130`, three runs passed, the fourth was ended before it finished and the fifth did not start.
- [ ] T003 PF-01, a paused recording costs nothing (`app/native/sources/native-app/meeting-playback-model.swift`). Verify: the tests fail without the line and pass with it, as they did on `w130`. The change and its tests are in this tree and have not run here.
- [ ] T004 Slice 2, PF-03, PF-13, PF-12. Written in packet 129, with the page part of PF-12 (T013). Verify: the budget and their suites pass.
- [ ] T005 Slice 3, PF-02, PF-10, PF-07, PF-06, PF-11 first half, PF-14, PF-09. Written in packet 129, PF-14 its first step only. PF-07 and PF-09 have a test that takes a waiting pass through a failed resume (`unfinishedResumeKeepsRecordingOfPass`), not run. Verify: the budget and their suites pass.
- [x] T006 Slice 4, PF-04, PF-08. Written in packet 129, with the counters of the list and the limits on width measurements and list drawings. Verify: the budget passes. Evidence: "Performance budget" passes on the joined build of 24 December.
- [ ] T007 Slice 5, PF-05, PF-11 second half.
- [x] T008 Slice 6, PF-15. Written in packet 129, with the counter of the transcript and the limit on builds for a page that opens on its notes. Verify: the budget passes. Evidence: "Performance budget" passes on the joined build of 24 December.
- [ ] T009 PF-16, only if it is still felt.
- [x] T013 PF-12, the page part, came with slice K of packet 129. Evidence: `grep -n "InsightsSnapshotLoader(databaseURL" app/native/sources/native-app/dashboard-root-view.swift` finds the call that `loadFigures` makes.
- [x] T014 The window describes itself once per resize step. The size lives in an object of its own that only its readers follow (`app/native/sources/native-app/dashboard-root-view.swift`). Verify: `WindowResizeTests` before and after. Evidence: "Window resize" and "Window resize repairs" pass on the joined build. A step in Today costs 280 million instructions, was 539.
- [x] T015 The place on the Meetings page is worked out once and kept while the width changes, day sections too, and the icon view builds only the rows it shows (`meetings-view.swift`, `meetings-list-layout.swift`). Verify: `PlaceMemoryTests` and `WindowResizeTests`. Evidence: "Place memory", "Folder browser" and "Window resize" pass on the joined build. A step of the icon view costs 273 million instructions, was 2,796, and the list 278, was 538.
- [x] T016 A meeting outside the loaded rows is read once until a refresh finds it changed (`library-freshness.swift`, `controller.swift`). Verify: the library refresh tests. Evidence: "Library refresh" passes on the joined build.
- [x] T017 Every question to the browser has the half second limit, and app switches and the calendar no longer pass the pause (`browser-meeting-activity-collector.swift`, `meeting-signal-refresh-policy.swift`, `meeting-monitor.swift`). Verify: `MeetingSignalRefreshPolicyTests`. Evidence: "MeetingSignalRefreshPolicy" passes on the joined build.
- [x] T018 The other pages keep only what they decide from their width. Verify: a counter per page. Evidence: "People table", "Dictionary table" and "Shortcuts table" pass, each with a counter of its measurements over a resize. The meeting page, the chat, Settings and Insights keep their exact width, because they draw it.
- [x] T019 The sound at the end of a long meeting is read in pieces. Verify: equal segments on invented sound, and memory on a one hour file. Evidence: "System repair range reader" and "Cohere chunk schedule" pass, so the segments are equal. "oneHourFileStaysSmall" passes: a segment of 30 seconds from a one hour file adds less than 1 MB, where the whole file takes 230 MB. The voice detector still reads the whole file once.
- [x] T020 A return to the app and the Widgets page do no needless work. Verify: a counter each. Evidence: "Model availability on return", "Model availability folders" and "Widget page clock" pass. On the board every tile has its own clock too.
- [x] T021 Speech models leave memory after 30 minutes without use, as the operator decided on 24 December. Nothing is released during a dictation or a meeting, and the first dictation after the pause is slower. Evidence: ModelIdleKeeperTests and TranscriptionCoordinatorIdleTests pass, 10 tests. The Gemma models stay in memory.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T010 Run one full gate with the budget in it (`scripts/gate-config.sh`). Verify: zero failures. Not run: a lane runs no full gate, it runs once on the merged tree.
- [ ] T011 Record every stored instruction value again on the merged tree. "Back to the list" belongs to a return to a subfolder, and the scroll of the list has no value yet. Verify: the gate passes there.
- [ ] T012 Ask the operator which clicks still feel slow and sample the installed app.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Items**: See `slices.md`
- **Decisions**: See `decision-record.md`
- **Closure gate**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md` section 4
- [x] CHK-002 [P0] Approach, files and order defined in `plan.md` section 4 and `slices.md` section 2
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] A release build does no counting
- [x] CHK-011 [P1] The source of each count is listed in `spec.md` section 3
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The paused recording tests fail without PF-01 (seen on `w130`)
- [ ] CHK-021 [P0] The budget passes five runs. The present version has not run
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Fixtures hold invented text only, and the measuring process has a temporary home
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and items agree
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs stay outside the repository
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 6 | 5/6 |
| P1 Items | 2 | 2/2 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22, by reading and parsing for slice 0.
<!-- /ANCHOR:summary -->
