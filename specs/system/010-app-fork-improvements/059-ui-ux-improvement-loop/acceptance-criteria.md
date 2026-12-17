---
title: "Acceptance Criteria: Graph loop for iterative Muesli UI and UX improvement"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "ui ux improvement loop acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/059-ui-ux-improvement-loop"
    last_updated_at: "2026-12-12T17:40:00Z"
    last_updated_by: "loop-prepare"
    recent_action: "Wrote the acceptance criteria for the drafted loop"
    next_safe_action: "Start the loop; the run decides AC-003 and AC-004"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "loop-prepare-2026-12-12"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Graph loop for iterative Muesli UI and UX improvement

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** 059-ui-ux-improvement-loop
**Level:** 2
**Status:** Draft
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the drafted packet, When `loop.cjs check` runs on it and on each `nodes/` folder, Then each prints ok true with shape graph or rotation | `loop.cjs check` output, 2026-12-12 | Met | - |
| AC-002 | REQ-002 | Given no round notes, When the verifies run, Then each unfinished node's verify exits 1 | `node-check.sh design-done 052`, `review 052`, `real-window-checks`, `audit` each exited 1 | Met | - |
| AC-003 | REQ-003, REQ-004 | Given the loop runs, When each node iterates, Then a review after each design round decides, at most 4 rotations per node, and a rotation that fixes nothing while findings remain stops with its findings kept as follow-ups | child `loop.cjs status` per node prints `"stop":"done"` | Unmet | - |
| AC-004 | REQ-003 | Given every node landed, When the final audit runs, at most 3 rotations and a rotation that fixes nothing stops with its gaps kept as follow-ups, Then its last note reads `GAPS blocker=0 major=0` | `loop.cjs status --packet <packet>` prints `"stop":"done"` | Unmet | - |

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

The loop has not started, so AC-003 and AC-004 are unmet.
<!-- /ANCHOR:closure -->
