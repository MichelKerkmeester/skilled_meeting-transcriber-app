---
title: "Decision Record: Phase 47: raycast-layout-fidelity"
description: "Records the waiver of this packet's final gate pair (AC-003), which cannot be produced retroactively because the final tree is gone."
trigger_phrases:
  - "047-raycast-layout-fidelity operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/047-raycast-layout-fidelity"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Recorded the waiver of the final gate pair"
    next_safe_action: "The operator may reverse ADR-001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-047"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 47: raycast-layout-fidelity

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: The final gate pair of this packet is waived

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, the operator may reverse it |
| **Date** | 2026-12-18 |
| **Deciders** | The recB lane session, closing the packet records. The audit of 2026-12-18 named waived or superseded as the two honest options |

---

### Context

AC-003 asks for the gate and the build to pass on the final tree. The build half is Met (`build.log` prints the `ok` line from the final tree). The gate pair never ran: the coordinator stopped every run that may ask for screen or audio access after a capture prompt (T030), because the gate and the render run the same unsigned test binary that reaches ScreenCaptureKit code. One earlier gate passed before the last view edit (`W/gate-pre2.log`: 2055 tests in 189 suites passed). The final tree no longer exists as a reproducible artifact: `scratch/047.patch` is gitignored (`.gitignore:41`) and absent, and the base commit 459bdae predates the 2026-12-17 fresh-history rewrite (108), so the proof cannot be produced retroactively.

### Decision

**We chose**: waive the gate-pair half of AC-003 and close the packet. The build half stays Met. CHK-011, CHK-021 and the plan's Definition of Done row stay unticked, because the proof they name was not produced.

**Why waived and not superseded**: no later criterion replaced this one, so superseded would claim a replacement that does not exist. The proof was deliberately not pursued, which is what waived means. The regression risk it covered is carried by later gates on trees holding this code: 051 tasks.md T030 records the gate twice at 2078 tests in 191 suites, and the recB lane gate run of 2026-12-18 passed 3179 tests in 290 suites on the current tree, which holds this packet's code and its five test files.

### Consequences

**What improves**:
- The packet records match reality and the validator can close the folder

**What it costs**:
- A regression in the last view edit (the live card footer) would not have been caught by this packet's own gate pair

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The waived gate pair hides a regression | M | The five test files exist at HEAD and pass in the recB lane gate run of 2026-12-18 and in 051's gate pair |

### Implementation

**What changes**: acceptance-criteria.md AC-003 becomes Waived citing ADR-001, the closure statement, tasks.md T030 becomes [S], CHK-011, CHK-020 and CHK-021 stay unticked with notes, plan.md Definition of Done stays unticked with a note, and implementation-summary.md records the waiver.

**How to roll back**: set AC-003 back to Unmet, T030 back to [B] and remove this record.
<!-- /ANCHOR:adr-001 -->
