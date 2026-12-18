---
title: "Decision Record: Phase 25: upstream-update"
description: "Records the supersession of this packet by 076-retire-upstream-repin, which retired the upstream repin flow on the operator's decision of 2026-12-14."
trigger_phrases:
  - "025-upstream-update operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/025-upstream-update"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Recorded the supersession by 076-retire-upstream-repin"
    next_safe_action: "None: the packet is closed as superseded"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-025"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 25: upstream-update

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | The upstream repin flow this packet built is retired. Upstream stays an ideas reference and no command merges a release | The operator decided this on 2026-12-14 in packet 076-retire-upstream-repin | None | 076-retire-upstream-repin, ADR-001, 9fb527b7 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: This packet closes as superseded by 076-retire-upstream-repin

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-18 |
| **Deciders** | The recB lane session, recording the operator's decision of 2026-12-14 made in 076-retire-upstream-repin |

---

### Context

All eleven criteria of this packet were met on 2026-12-09 and the work landed as commit 9fb527b7 the same day, which 026-conversion-install tasks.md T001 records as an ancestor of HEAD that day. On 2026-12-14 the operator decided in 076-retire-upstream-repin to retire the flow. At the recB head scripts/fork.sh dispatches only status, build and install and refuses repin (scripts/fork.sh:589-592), and app/fork/conversion/ holds only the checkers, their tests, exclusions.txt and the README.

### Decision

**We chose**: close this packet as superseded, keeping every criterion row Met with its observed evidence, and record the retirement here instead of marking the rows Superseded.

**Why not mark the rows Superseded**: the rows record what was observed on 2026-12-09. Marking them Superseded would erase the evidence that the work was built, verified and landed, which 026-conversion-install drilled against real upstream main the same week.

### Consequences

**What improves**:
- The record names the later packet and the code state that replaced this packet's output

**What it costs**:
- The goal's push criterion stays unticked, because the 2026-12-17 fresh-history rewrite (108) orphaned the remote proof and a push is the operator's step

**Risks**: none known.

### Implementation

**What changes**: spec.md Status, the closure statement of acceptance-criteria.md, the boxes of goal.md, plan.md and tasks.md, and implementation-summary.md.

**How to roll back**: set the Status rows back and remove this record.
<!-- /ANCHOR:adr-001 -->
