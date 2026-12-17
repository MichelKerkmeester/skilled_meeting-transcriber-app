---
title: "Tasks: Phase 94: stop-and-discard-recording"
description: "The task list for Stop and discard, Step A, each done line naming its evidence."
trigger_phrases:
  - "stop and discard tasks"
  - "phase 94 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 94: stop-and-discard-recording

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline

- [x] T001 093 passed its gates: 3012 tests in 264 suites twice, per `~/muesli-recovery/builds/q093-summary.md`. The clone starts from its head `35f430ca`
- [x] T002 Checker baseline at `35f430ca`: catalog 277 entries with the one known agent-terminal finding, playbook 277 and 0, convention 0, README images PASS
- [x] T003 The c107 reference read for 094: use the Cancel default plus Command-Backspace in the discard dialog. Untitled UI's destructive modal and Radix's AlertDialog read in the local library copy
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Pure values and design system

- [x] T004 `meeting-discard.swift`: `MeetingDiscardCopy`, `MeetingDiscardSheet`, `MeetingDiscardAnswer`, `MeetingStopPhase`, `MeetingsMeetingActionLayout`. `MeetingsBottomEdge.discardShortcut`
- [x] T005 Design system README section "Stop and discard and the destructive group", the HTML Stop and Discard entry, the status bar table rows and a mapping row, with Untitled UI, Radix and React Aria named
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Sheet and processing discard

- [x] T006 `discardMeetingWithConfirmation` and `discardProcessingMeetingWithConfirmation` share `presentDiscardSheet` and `discardAlert(for:)`, with `isPresentingDiscardWarning` and the Escape monitor
- [x] T007 The Stop warning gains "Discard instead…", mapped to `.discard`, which opens the discard sheet on the next main-actor turn
- [x] T008 `MeetingStopInFlight` per meeting, `passMeetingStopPersistGate` in the save's main-actor turn, the discarded catch branch and `resolveProcessingMeetingAfterDiscard`
- [x] T009 `MeetingSession.shouldAbandonStop` with four gates, and `resumeAfterDiscard` for the quiet period
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Surfaces

- [x] T010 Meetings panel and context menu through `meetingSections`, the meeting page's Delete group, the header button's name
- [x] T011 Meeting menu: a separator, "Stop and Discard Recording…" with Option-Command-period, the processing title and route
- [x] T012 Status bar menu: `StatusBarRecordingRow` with Stop first and discard alone after a separator
- [x] T013 Notch and pill help and accessibility text, and the dead "More recording actions" menu removed
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Tests, renders and docs

- [x] T014 Four new suites with 21 tests in `TEST_FILTERS`, and the Meeting menu, resolution, Stop warning and page order tests updated
- [x] T015 Renders `02j-meetings-today-live-actions`, `07d-meeting-recording-action-panel`, `10c-meeting-processing-discard`, `meeting-discard-sheet` and `meeting-discard-sheet-processing` added, `today-card-stop-warning` re-taken, the full set at the code commit
- [x] T016 Catalog `meeting-recording/discard-recording.md` rewritten, app menus and menu bar entries, root catalog, playbook MUE-056 and app menus, changelog section, architecture, README and features list
- [x] T017 Catalog anchors moved after the line shifts, checkers at baseline
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T018 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T019 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`
- [x] T020 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T021 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T021 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A, Step A
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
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
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A and Step A approved in `decision.md`
- [x] CHK-103 [P1] 093 gate results read and the checker baseline captured at `35f430ca`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu`, and the participants view's native menu removed
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `MeetingDiscardSheetTests`, `MeetingStopPhaseTests`, `MeetingDiscardOrderTests` and `MeetingStopAbandonGateTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The mockups' meeting title became a placeholder and the renders use the invented fixture
- [x] CHK-131 [P0] No third-party reference image in `research/references/`. The folder does not exist in this packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md, README and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline, one known finding as at the base
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
