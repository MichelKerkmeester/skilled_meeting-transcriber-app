---
title: "Decision Record: Phase 8: speaker-labels-diarization-signal"
description: "The operator decision of 2026-12-05 that changed this phase's scope, with the option that was not taken."
trigger_phrases:
  - "decision record"
  - "architecture decision"
  - "decision rationale"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/008-speaker-labels-diarization-signal"
    last_updated_at: "2026-12-05T15:00:00Z"
    last_updated_by: "plan-amendment"
    recent_action: "Recorded the operator decision of 2026-12-05"
    next_safe_action: "Implement the phase against the amended plan"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-amendment-2026-12-05"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 8: speaker-labels-diarization-signal

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Build the failure signal now, reuse upstream shapes and write the reason to an always-on log

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator |

---

<!-- ANCHOR:adr-001-context -->
### Context

The final review found that the planned `systemDiarizationError` field reaches disk only when the flag file `MeetingDiagnostics.enabled` exists, and that its tests could not be built. It recommended dropping the phase until upstream PRs #642, #644 and #648 land. The operator decided on 2026-12-05 to build it and to reuse from upstream what is more efficient.

### Constraints

- Only code that applies to the pinned `v0.8.6` tree may be ported
- `MeetingSession.swift` and `MeetingSessionDiagnostics.swift` are both changed by the open upstream PRs
- Upstream is MIT licensed, so a ported shape keeps its attribution
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: Port the catch shape and the log append shape that the pinned tree already holds, and write the always-on record of the reason fresh in a new fork file.

**How it works**: The system branch gets the `do` and `catch` of upstream's microphone branch. The `catch` logs one stderr line and calls a writer that appends the reason to `meeting-diarization-failures.log` in the support folder. The writer follows `MeetingHookRunner.writeLog` and never reads the diagnostics flag.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Port two shapes, write the record fresh** | One hunk in one upstream file, no hunk in `MeetingSessionDiagnostics.swift`, tests that can be built | A second log file in the support folder | 8/10 |
| Port the failed state and retry of PR #648 | The full upstream behavior | 492 added lines in one file alone, on a speaker model the pin lacks | 1/10 |
| Keep the flag-only diagnostics field | Smallest source change | Invisible by default and four hunks in two contested files | 3/10 |
| Drop the phase until the speaker stack lands | No repin risk | The operator asked for it to be built | 4/10 |

**Why this one**: It is the only option that makes the reason visible by default, and it leaves the smallest surface for the next repin.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The reason is on disk after every failure, with no flag
- The patch touches one upstream source file with one hunk

**What it costs**:
- The patch conflicts with PR #648 at its one hunk. Mitigation: drop the patch at the first repin after #648 lands
- The failure log has no rotation. Mitigation: a line is about 150 bytes and a failure is rare

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| Upstream merges #648 before this phase is built | M | Setup task T006 checks the PR state and stops when it is closed |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The swallowed error is confirmed at `MeetingSession.swift:937` |
| 2 | **Beyond Local Maxima?** | PASS | Four options were compared, two of them from upstream |
| 3 | **Sufficient?** | PASS | One hunk and one small new file |
| 4 | **Fits Goal?** | PASS | The speaker labeling item is part of the packet |
| 5 | **Open Horizons?** | PASS | The patch is dropped when upstream ships its own failed state |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `spec.md`: REQ-002 dropped, REQ-006 to REQ-008 added, Upstream Reuse section added
- `acceptance-criteria.md`: AC-002 superseded, AC-006 to AC-008 added
- `plan.md`: Design Contract rewritten
- `tasks.md`: decision gate cleared, T004, T005 and T008 to T012 rewritten

**How to roll back**: Reverse patch 0010 by the rollback of `plan.md`. To return to the reviewed plan, restore REQ-002 and AC-002 from this record.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Build phase 008 and reuse from upstream what the pinned tree holds | The operator wants the failure reason now. Reuse keeps the patch small | Question 2 of the final review, which recommended dropping the phase | REQ-006 to REQ-008, AC-006 to AC-008 and ADR-001 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

- **Q001.** Question 2 of the final review: build phase 008 at all, or wait for the upstream speaker stack? Options: drop it for now, or build it. Answer of 2026-12-05: BUILD it, but reuse from upstream what we can if more efficient.
<!-- /ANCHOR:operator-answers-verbatim -->

---
