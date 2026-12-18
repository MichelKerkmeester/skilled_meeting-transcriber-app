---
title: "Decision Record: Phase 19: app-sources-n-w"
description: "Records the supersession of the commit-based proof rows after packets 076 and 108 retired the conversion tools and replaced the repository history."
trigger_phrases:
  - "decision record"
  - "architecture decision"
  - "decision rationale"
  - "app sources n w decision record"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/019-app-sources-n-w"
    last_updated_at: "2026-12-18T00:00:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the supersession of the commit-based proof rows on 2026-12-18"
    next_safe_action: "None"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "closing-records-019-app-sources-n-w"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 19: app-sources-n-w

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Supersede the commit-based proof rows after the conversion tools and history were retired

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-18 |
| **Deciders** | The recA lane closing records worker |

---

<!-- ANCHOR:adr-001-context -->
### Context

AC-002, AC-005 and AC-006 of this packet read `scratch/commit.txt` and compared the standalone phase commit with the retired `logic_diff.py` tool. Packet 076 retired the conversion proof tooling and deleted `logic_diff.py`, and packet 108 replaced the repository history, so commit `dddc925` is no longer a git object. The converted files remain in the tree under `app/`, and a read-only run of `convention_check.py` over `app/` prints `header-missing=0`, `comment-lowercase=0`, `comment-trailing=0` and `comment-issue-id=0`. This records close also added the numbered section dividers to four files that had grown past 200 lines, comments only.

### Constraints

- The acceptance rows must not claim a command ran that cannot run at HEAD
- The packet records must match the parent spec's Done record for phase 019
- No source file logic changes are made by the records close
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: Mark AC-002, AC-005 and AC-006 as `Superseded` by this ADR, and keep AC-001, AC-003, AC-004, AC-007 and AC-008 as `Met`.

**How it works**: The superseded rows name ADR-001 in the Waiver column. The closure statement names the later packets that retired the proof commands, and the packet's code evidence rests on the live tree and the convention checker run at HEAD.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| Mark the three rows Superseded with this ADR | Records match the retired tooling and the fresh history truthfully | Adds a decision record to a records-only close | 9/10 |
| Re-run the old command against the rewritten history | Would keep the original wording | The commit and tool no longer exist | 1/10 |
| Leave the three rows Unmet | No new file | The packet would never close although the phase is Done | 3/10 |

**Why this one**: It records why the original commands cannot be rerun and keeps the closure honest without changing the packet's code scope.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The acceptance criteria close against the state that exists at HEAD
- The reason the old commands are absent is recorded with the packets that retired them

**What it costs**:
- The original commit-id evidence cannot be reproduced from this clone

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A later reader expects `scratch/proof.txt` or the old commit | L | This record and the acceptance rows name packet 076 and packet 108 as the cause |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | AC-002, AC-005 and AC-006 cite a retired tool and a rewritten commit |
| 2 | **Beyond Local Maxima?** | PASS | Three options were compared against the live tree |
| 3 | **Sufficient?** | PASS | The change stays in the packet records and the four comment-only divider edits |
| 4 | **Fits Goal?** | PASS | The packet's feature is in the tree and the parent spec records it Done |
| 5 | **Open Horizons?** | PASS | A later packet that restores the proof tool would make the rows runnable again |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `acceptance-criteria.md`: AC-002, AC-005 and AC-006 become `Superseded` with waiver `ADR-001`
- `decision-record.md`: this record
- `settings-row-layout.swift`, `speaker-retranscription-naming.swift`, `time-turner-focus-presenter.swift` and `time-turner-todos-view.swift`: numbered section dividers, comments only

**How to roll back**: Delete this file, restore the three Unmet rows from git history and remove the divider comment lines.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---
