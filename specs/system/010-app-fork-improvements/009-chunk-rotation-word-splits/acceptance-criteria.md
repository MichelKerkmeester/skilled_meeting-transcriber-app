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
**Status:** Closed on 2026-12-18 in the recC lane, manual check in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given continuous speech past the maximum duration, When the timer fires, Then no boundary is emitted until the VAD reports the end of speech | Test `forcedRotationWaitsForSpeechEnd` at `app/muesli-native/tests/muesli-tests/streaming-vad-controller-tests.swift:359`. Observed at hand-back: failed on unpatched code with `boundaryProbe.count -> 2 == 0`, passes now (11 tests passed). At HEAD the deferral sits in `app/muesli-native/sources/muesli-native-app/streaming-vad-controller.swift:237-243,319-323` | Met | - |
| AC-002 | REQ-002 | Given speech that never ends, When the hard limit passes, Then a boundary is emitted and none before it | Test `pendingRotationIsForcedAtHardLimit` at `streaming-vad-controller-tests.swift:405`. Observed: passes, a boundary at the hard limit and none before it. At HEAD `hardLimitExtension` is 3.0 seconds at `streaming-vad-controller.swift:136,147` and the forced second fire sits at `:237-241,254-260` | Met | - |
| AC-003 | REQ-003 | Given silence past the maximum duration, When the timer fires, Then a boundary is emitted at once | Test `forcedRotationDuringSilenceIsImmediate` at `streaming-vad-controller-tests.swift:451`. Observed: passes in the 11 test run, the silence path rotates at once at `streaming-vad-controller.swift:237-241` | Met | - |
| AC-004 | REQ-004 | Given the existing controller tests, When the gate runs, Then all pass | `gate 'StreamingVadControllerTests'` exits 0 with a `passed` line. Observed: `Test run with 11 tests in 1 suite passed` and `gate exit=0`, the five existing tests unchanged, at HEAD the suite at `streaming-vad-controller-tests.swift` holds 11 `@Test` cases and is listed at `scripts/fork.sh:119` | Met | - |
| AC-005 | REQ-005 | Given a pending cut, When the controller is stopped and started, Then no boundary from the old session is emitted | Test `pendingRotationDoesNotSurviveRestart` at `streaming-vad-controller-tests.swift:482`. Observed: passes, and fails when start and stop stop clearing the flags. At HEAD `start` and `stop` clear both flags at `streaming-vad-controller.swift:164-165,192-193` and `notifyRotation` clears `rotationPending` at `:220` | Met | - |
| AC-006 | REQ-006 | Given the saved patch, When its file headers are counted, Then 2 files are named | Observed at hand-back: `grep -c '^diff --git' muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` printed 2. The saved patch was retired with the patch workflow by `014-fork-model-switch` (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:12`, `app/fork/markers.json:9` and `app/fork/README.md:60` | Met | - |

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

Closed on 2026-12-18 in the recC lane. Every criterion AC-001 to AC-006 is Met with the evidence recorded above and re-checked at HEAD. The install check in the running app and the original push are operator items and stay listed unticked in `implementation-summary.md`. The installed check was last represented by the playbook proxy MUE-052 (`app/manual-testing-playbook/meeting-recording/forced-chunk-rotation.md`), a roughly seven second reading.
<!-- /ANCHOR:closure -->
