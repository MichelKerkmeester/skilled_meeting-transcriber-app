---
title: "Acceptance Criteria: Phase 5: chime-detection-calendar-window"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "chime detection calendar window acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/005-chime-detection-calendar-window"
    last_updated_at: "2026-12-05T11:11:22Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-005-chime-detection-calendar-window"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 5: chime-detection-calendar-window

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/005-chime-detection-calendar-window
**Level:** 2
**Status:** Draft
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the URL `https://chime.aws/1234567890`, When it is normalized, Then the platform is `chime` | Test `normalizesChimeURL` in `$T/MeetingCandidateResolverTests.swift` | Superseded | ADR-001 |
| AC-002 | REQ-002 | Given the new enum case, When the package builds, Then no switch reports a missing case | `gate 'MeetingCandidateResolverTests' "$A"` builds and exits 0 | Superseded | ADR-001 |
| AC-003 | REQ-003 | Given an event that started 3 minutes ago and ends in 27 minutes, When auto-record candidates are computed with the auto-record window, Then the event is a candidate | Tests `autoRecordCandidatesAcceptLateStart` and `autoRecordCandidatesStopAtEventEnd` in `$T/MeetingNotificationControllerTests.swift` Observed: `gate` on the clone and the tree printed `Test run with 134 tests in 3 suites passed` and `gate exit=0`. A mutant without the end bound failed `autoRecordCandidatesStopAtEventEnd`, one with the window at 90 seconds failed `autoRecordCandidatesAcceptLateStart`. | Met | - |
| AC-004 | REQ-004 | Given an event that started 5 minutes ago, When the start prompt rule runs, Then no prompt is shown | Test `startPromptKeepsNinetySecondWindow` and the existing test `autoRecordCandidatesIgnoreReminderLeadTime` at `$T/MeetingNotificationControllerTests.swift:310` Observed: both tests pass. A mutant that widened the start prompt default to 600 failed `startPromptKeepsNinetySecondWindow` and `Default scheduled prompts wait until meeting start`. | Met | - |
| AC-005 | REQ-005 | Given both call sites, When the code is searched, Then each names `autoRecordGracePeriod` | `grep -c 'autoRecordGracePeriod' $S/MuesliNativeApp/MuesliController.swift` prints 2 Observed: the grep printed 2 on the tree, before and after the amendment of 2026-12-05, because the helper `lateAutoRecordEvents` holds the constant for the third controller hunk. | Met | - |
| AC-006 | REQ-006 | Given the installed fork, When a Slack huddle starts, Then recording starts without a click | Manual check after install point B, and `AppConfigTests` in the gate | Unmet | - |
| AC-007 | REQ-007 | Given no verified bundle id, When the phase ends, Then `dedicatedApps` holds no Chime row and `tasks.md` says so | `grep -c 'chime' $S/MuesliNativeApp/MeetingCandidateResolver.swift` is read against the note in `tasks.md` | Superseded | ADR-001 |
| AC-008 | REQ-008 | Given the saved patch, When it is searched for `chime` without case, Then nothing is found | `grep -ci chime muesli-app/fork/patches/0007-late-calendar-auto-record.patch` prints 0 Observed: the grep printed 0. | Met | - |
| AC-009 | REQ-009 | Given a recording is running and a joinable event started 180 seconds ago and ends in 27 minutes, When the calendar check runs, Then the event's key is in the handled set and it is not offered after the recording stops. An event that started 89 seconds ago, one that started 600 seconds ago, an ended event, one without a join link and a hidden one are not returned | Tests `lateAutoRecordEventsIncludeLateStart`, `lateAutoRecordEventsBoundaries`, `lateAutoRecordEventsSkipEndedEvent` and `lateAutoRecordEventsRequireJoinableEvent` in `$T/MeetingNotificationControllerTests.swift`. Observed: the gate printed `Test run with 134 tests in 3 suites passed` and `gate exit=0`. Five mutants each failed a named test. The one controller statement has no unit seam, and a mutant without it passed all tests, so the install check covers the wiring | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

AC-003, AC-004, AC-005, AC-008 and AC-009 are Met. AC-006 stays Unmet: its manual half, a Slack huddle still recording at once after install point B, waits for the operator. The `AppConfigTests` half passed inside the 356 test run of the whole filter list. AC-001, AC-002 and AC-007 are superseded by ADR-001 in `decision-record.md`: the operator dropped Chime detection on 2026-12-05.
<!-- /ANCHOR:closure -->
