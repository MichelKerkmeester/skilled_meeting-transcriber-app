---
title: "Checklist: stop-and-discard-recording"
description: "The working checklist for Stop and discard, Step A: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "stop and discard checklist"
  - "phase 94 checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: stop-and-discard-recording

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots land locally on branch `q094a` with the Spec trailer, never pushed and never installed.

## Discard

- [x] CHK-001 Stop and discard sits on every recording surface with Option-Command-period from the Meeting menu. Met: `meetingsPanelLive`, `meetingPage`, `meetingMenu`, `statusMenu`, done-check leg 2.
- [x] CHK-002 One sheet: Cancel on Return and Escape, Stop and process instead, Stop and discard last with Command-Delete. Met: `liveButtons`, `liveKeys`, `liveAnswers`, render `meeting-discard-sheet`.
- [x] CHK-003 A live discard processes nothing. Met: the live path calls `MeetingSession.discard()`, which never starts the pipeline, done-check leg 1.
- [x] CHK-004 A stop still processing can be discarded before the save, and the summary is not sent after the discard. Met: `MeetingStopPhaseTests`, `MeetingStopAbandonGateTests`, render `10c-meeting-processing-discard`.
- [x] CHK-005 One order with discard first in Delete, apart from Stop and never an Option alternate. Met: `meetingsPanelLive`, `meetingMenu`, `statusMenu`, renders `02j-meetings-today-live-actions` and `07d-meeting-recording-action-panel`.
- [x] CHK-006 One name for discard on every surface. Met: `oneName`, done-check leg 2.
- [x] CHK-007 The Stop warning offers Discard instead. Met: `stopWarningDiscardInstead`, render `today-card-stop-warning`.
- [x] CHK-008 Written notes kept through an unticked box. Met: `keepNotesBox`.
- [x] CHK-009 Detection stays quiet for the rest of the call. Met: `quietPeriod`.
- [x] CHK-010 The dead menu is gone and no native dropdown is added. Met: done-check leg 2.

## Build and docs

- [x] CHK-011 Design system documents the action with tokens only and the reference named. Met: done-check leg 5.
- [x] CHK-012 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-013 Catalog, playbook, changelog, architecture, README and features list aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: done-check leg 10.
- [ ] CHK-015 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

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
