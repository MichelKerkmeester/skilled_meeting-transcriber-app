---
title: "Acceptance Criteria: Stop and discard, Step A"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "stop and discard acceptance criteria"
  - "phase 94 acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Stop and discard, Step A

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/094-stop-and-discard-recording` |
| **Scope** | Step A of `decision.md` section 6.3 |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a live recording, When the operator opens any recording surface or presses Option-Command-period, Then Stop and discard is offered | `meetingsPanelLive`, `meetingPage`, `meetingMenu`, `statusMenu`, done-check leg 2 | Met | - |
| AC-002 | REQ-002 | Given the discard sheet, When Return, Escape or Command-Delete is pressed, Then Return and Escape cancel and only Command-Delete or a click on the last button discards | `liveButtons`, `liveKeys`, `liveAnswers`, render `meeting-discard-sheet` | Met | - |
| AC-003 | REQ-003 | Given a confirmed live discard, When it runs, Then nothing is transcribed, summarized, exported or hooked | The live path calls `MeetingSession.discard()`, done-check leg 1 | Met | - |
| AC-004 | REQ-004 | Given a plain Stop still processing, When the operator discards it, Then the next gate throws, no summary is sent after it and nothing is saved | `MeetingStopPhaseTests`, `MeetingStopAbandonGateTests`, render `10c-meeting-processing-discard` | Met | - |
| AC-005 | REQ-005 | Given any surface, When its actions list, Then Stop leads Recording and discard leads Delete, apart from Stop and never an Option alternate | `meetingsPanelLive`, `meetingMenu`, `statusMenu`, renders `02j` and `07d` | Met | - |
| AC-006 | REQ-006 | Given every surface, When read, Then discard has one name in its surface's casing | `oneName`, done-check leg 2 | Met | - |
| AC-007 | REQ-007 | Given the Stop warning, When Discard instead is chosen, Then the discard sheet opens once the warning has closed | `stopWarningDiscardInstead`, render `today-card-stop-warning` | Met | - |
| AC-008 | REQ-008 | Given written notes, When the sheet opens, Then an unticked keep box decides whether they stay as a note-only meeting | `keepNotesBox` | Met | - |
| AC-009 | REQ-009 | Given a discard, When detection resumes, Then it stays quiet for the rest of the call | `quietPeriod` | Met | - |
| AC-010 | REQ-010 | Given the code, When read, Then the dead menu is gone and no native dropdown is added | done-check leg 2 | Met | - |
| AC-011 | REQ-011 | Given the design system, When read, Then the action, its order and the sheet are documented with tokens only and the reference named | done-check leg 5 | Met | - |
| AC-012 | REQ-012 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes | done-check legs 7 to 10 | Met | See `implementation-summary.md` |
| AC-013 | REQ-001, REQ-002, REQ-004, REQ-005, REQ-008, REQ-009 | Given the installed app, When the operator runs the manual pass and VoiceOver | `scratch/manual.md` seven rows | Deferred to the operator | Needs the installed app on a throwaway recording, never during a meeting the operator cares about |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-012 are met with the evidence named. AC-013 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
