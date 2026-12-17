---
title: "Acceptance Criteria: Phase 9: chunk-rotation-word-splits"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "chunk rotation word splits acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/009-chunk-rotation-word-splits"
    last_updated_at: "2026-12-05T11:11:26Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-009-chunk-rotation-word-splits"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 9: chunk-rotation-word-splits

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/009-chunk-rotation-word-splits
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
| AC-001 | REQ-001 | Given continuous speech past the maximum duration, When the timer fires, Then no boundary is emitted until the VAD reports the end of speech | Test `forcedRotationWaitsForSpeechEnd` in `$T/StreamingVadControllerTests.swift`. Observed: failed on unpatched code with `boundaryProbe.count -> 2 == 0`, passes now (11 tests passed) | Met | - |
| AC-002 | REQ-002 | Given speech that never ends, When the hard limit passes, Then a boundary is emitted and none before it | Test `pendingRotationIsForcedAtHardLimit`. Observed: passes, a boundary at the hard limit and none before it | Met | - |
| AC-003 | REQ-003 | Given silence past the maximum duration, When the timer fires, Then a boundary is emitted at once | Test `forcedRotationDuringSilenceIsImmediate`. Observed: passes in the 11 test run | Met | - |
| AC-004 | REQ-004 | Given the existing controller tests, When the gate runs, Then all pass | `gate 'StreamingVadControllerTests'` exits 0 with a `passed` line. Observed: `Test run with 11 tests in 1 suite passed` and `gate exit=0`, the five existing tests unchanged | Met | - |
| AC-005 | REQ-005 | Given a pending cut, When the controller is stopped and started, Then no boundary from the old session is emitted | Test `pendingRotationDoesNotSurviveRestart`. Observed: passes, and fails when start and stop stop clearing the flags | Met | - |
| AC-006 | REQ-006 | Given the saved patch, When its file headers are counted, Then 2 files are named | `grep -c '^diff --git' muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` prints 2. Observed: `grep -c '^diff --git'` printed 2 | Met | - |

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

**Closeable:** Yes

Every criterion is met with observed evidence. The install check and the commit stay with the operator.
<!-- /ANCHOR:closure -->
