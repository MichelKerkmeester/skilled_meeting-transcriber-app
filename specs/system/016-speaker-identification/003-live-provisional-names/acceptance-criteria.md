---
title: "Acceptance Criteria: Phase 3: live-provisional-names"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "live provisional names acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/003-live-provisional-names"
    last_updated_at: "2026-12-08T17:00:00Z"
    last_updated_by: "phase-3-close"
    recent_action: "Marked 5 of 6 criteria Met from the phase 3 evidence"
    next_safe_action: "Whole-build review, then the operator's live checks and the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/evidence.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-live-provisional-names"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 3: live-provisional-names

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/016-speaker-identification/003-live-provisional-names
**Level:** 3
**Status:** In Progress
**Date:** 2026-12-08
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given chunk embeddings of two synthetic voices, When the grouper runs, Then it forms two voices and holds a new voice back until it has enough segments or seconds | `gate LiveSpeakerGrouperTests` prints `gate exit=0`. Evidence: the 3A slice gate ran 28 tests in 2 suites, gate exit=0 (`scratch/evidence.md:5`), and the whole gate after phase 3 passed 1110 tests in 65 suites, gate exit=0 (`scratch/evidence.md:7`) | Met | - |
| AC-002 | REQ-002 | Given a voice that matches a stored person above the floor and margin, When the next chunk of that voice arrives, Then its line shows the person's name marked provisional | `gate LiveSpeakerNamingTests` prints `gate exit=0`, and the operator's live check in `scratch/live-check.md` shows the mark in the views. Test part met: the 3D gate ran 189 tests in 15 suites, gate exit=0 (`scratch/evidence.md:6`). Operator step: the live check is not done (`scratch/evidence.md:14`) | Unmet | - |
| AC-003 | REQ-003 | Given a running meeting with provisional names, When it stops, Then checkpoints and `raw_transcript` hold `Others` or `Speaker N` only, and the live map is empty | `LiveSpeakerNamingTests` stop case. Evidence: the suite passed in the 3D gate (`scratch/evidence.md:6`) and in the privacy run with "The saved transcript never changes" (`scratch/evidence.md:9`). That test proves routing and a checkpoint round trip, not a full meeting save (`scratch/evidence.md:13`). The operator's live check reads the saved transcript | Met | - |
| AC-004 | REQ-004 | Given live names off, When system chunks are transcribed, Then no embedding is computed | `LiveSpeakerNamingTests` off case. Evidence: "the switch needs both live names and voice memory, and gates the provider" passed, 24 tests in 3 suites, gate exit=0 (`scratch/evidence.md:9`) | Met | - |
| AC-005 | REQ-005 | Given chunk timings and final diarization segments, When the meeting stops, Then the log holds one count line of chunks that span two speakers and no content | `gate SystemChunkPurityTests` prints `gate exit=0`. Evidence: the 3B slice gate ran 22 tests in 2 suites, gate exit=0 (`scratch/evidence.md:5`). The log line is `[meeting] live speaker chunk purity: chunks=N mixed=M` and counts embedded chunks only (`scratch/evidence.md:13`) | Met | - |
| AC-006 | REQ-006 | Given the landed phase, When the whole gate and the build run in the worktree, Then both pass | Verification task outputs in `scratch/`. Evidence: `Test run with 1110 tests in 65 suites passed`, gate exit=0 (`scratch/evidence.md:7`), and the build line starts with `ok` (`scratch/evidence.md:8`) | Met | - |
| AC-007 | REQ-007 | Given live names on, When one embedding fails, Then only its chunk is skipped, three failures in a row stop live names for the meeting, and a success resets the count | Four new tests in "Live speaker naming" pass. Evidence: they passed in the round 3 whole gate, `Test run with 1203 tests in 75 suites passed`, gate exit=0. The old test that one failure stops live names is retired (`../scratch/round3/evidence.md:11`, `../scratch/round3/evidence.md:22`) | Met | - |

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
`decision-record.md`.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

Phase 3 is built and landed in the build worktree, not committed. 6 of 7 rows are Met, from `scratch/evidence.md` and, for AC-007, `../scratch/round3/evidence.md`. AC-002 has its tests passing and waits on the operator's live check, T017 in `tasks.md`.
<!-- /ANCHOR:closure -->
