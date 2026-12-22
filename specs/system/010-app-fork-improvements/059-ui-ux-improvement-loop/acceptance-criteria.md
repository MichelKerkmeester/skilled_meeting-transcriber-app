---
title: "Acceptance Criteria: Graph loop for iterative Skilled Transcriber UI and UX improvement"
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
# Acceptance Criteria: Graph loop for iterative Skilled Transcriber UI and UX improvement

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** 059-ui-ux-improvement-loop
**Level:** 2
**Status:** Closed as superseded on 2026-12-18 in the recD lane
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the drafted packet, When `loop.cjs check` runs on it and on each `nodes/` folder, Then each prints ok true with shape graph or rotation | Historical: the `loop.cjs check` output of 2026-12-12, observed then. At HEAD the runner and the `nodes/` folders are absent and the check is not reproducible from this clone (ADR-004), and the vehicle is superseded (ADR-001) | Superseded | ADR-004 |
| AC-002 | REQ-002 | Given no round notes, When the verifies run, Then each unfinished node's verify exits 1 | Historical: `node-check.sh design-done 052`, `review 052`, `real-window-checks` and `audit` each exited 1 on 2026-12-12. The helper is retired in place at HEAD (ADR-003) and cannot run as specified because the runner it reads is absent (ADR-004) | Superseded | ADR-003 |
| AC-003 | REQ-003, REQ-004 | Given the loop runs, When each node iterates, Then a review after each design round decides, at most 4 rotations per node, and a rotation that fixes nothing while findings remain stops with its findings kept as follow-ups | Never ran: the loop was never started (T009) and the vehicle that replaced it produced the packets it planned (ADR-001), so the rotation criterion is moot. The model rule REQ-004 is superseded by ADR-002 | Superseded | ADR-001 |
| AC-004 | REQ-003 | Given every node landed, When the final audit runs, at most 3 rotations and a rotation that fixes nothing stops with its gaps kept as follow-ups, Then its last note reads `GAPS blocker=0 major=0` | Never ran: no final audit exists and the vehicle is superseded (ADR-001), so the audit criterion is moot | Superseded | ADR-001 |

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

**Closeable:** Yes

Closed on 2026-12-18 in the recD lane as superseded, by operator decision (Q001 in `decision-record.md`). All four rows are Superseded: AC-001 by ADR-004 and AC-002 by ADR-003 because their 2026-12-12 evidence is historical and not reproducible at HEAD, and AC-003 and AC-004 by ADR-001 because the loop never started and the convention that replaced it produced the packets it planned. The model rule REQ-004 is superseded by ADR-002. The helper scripts are retired in place (ADR-003), and the absent `nodes/` folders and runner are recorded as unverifiable from this clone and not restored (ADR-004). The steps that were only ever manual, the loop start, the real-window checks and the installs, stay operator items and are listed in `implementation-summary.md`. The loop start is moot and will not be restarted.
<!-- /ANCHOR:closure -->
