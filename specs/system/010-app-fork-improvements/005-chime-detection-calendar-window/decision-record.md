---
title: "Decision Record: Phase 5: chime-detection-calendar-window"
description: "The operator decision of 2026-12-05 that changed this phase's scope, with the option that was not taken."
trigger_phrases:
  - "decision record"
  - "architecture decision"
  - "decision rationale"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/005-chime-detection-calendar-window"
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
# Decision Record: Phase 5: chime-detection-calendar-window

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: Drop Amazon Chime detection and keep the late calendar window

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator |

---

<!-- ANCHOR:adr-001-context -->
### Context

The phase was planned with two halves: Amazon Chime as a detected meeting platform and a ten minute window for calendar auto-record. The final review asked whether the operator is ever invited to Chime calls, because the Chime half has no effect otherwise.

### Constraints

- The operator does not join Amazon Chime calls
- The folder name and the patch file name are already cited by nine other documents of this packet
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: Drop the Chime half and build the late calendar auto-record window alone.

**How it works**: Patch 0007 changes `ScheduledMeetingNotificationPolicy.swift` and two sites in `TranscriberController.swift`. It adds no `chime` case, no URL normalizer branch, no notification mapping and no `dedicatedApps` row. The folder and the patch keep their names.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Calendar window only** | Smaller patch in 2 source files instead of 4, no enum change | The names still say Chime | 9/10 |
| Both halves as planned | Chime calls would be detected | Code for a platform the operator never uses, and an unknown desktop bundle id | 3/10 |

**Why this one**: A detection path nobody uses is cost at every repin and proves nothing in a user check.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- The patch drops from 4 source files to 2
- No exhaustive switch over the platform enum changes

**What it costs**:
- The folder and patch names mention a half that is not built. Mitigation: `spec.md` and the fork README row say so

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The operator starts to join Chime calls later | L | The dropped requirements stay in `spec.md` as REQ-001, REQ-002 and REQ-007 and can become a new phase |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator named the fact that makes the Chime half useless |
| 2 | **Beyond Local Maxima?** | PASS | The review offered both options |
| 3 | **Sufficient?** | PASS | The remaining half is the smallest change that fixes the late start |
| 4 | **Fits Goal?** | PASS | The late window is on the packet's path |
| 5 | **Open Horizons?** | PASS | Chime can return as its own patch |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `spec.md`: REQ-001, REQ-002 and REQ-007 dropped, REQ-008 added
- `acceptance-criteria.md`: AC-001, AC-002 and AC-007 superseded, AC-008 added
- `plan.md` and `tasks.md`: every Chime task and test removed

**How to roll back**: Restore the three requirements and their criteria from this record and plan the Chime half as a new phase with its own patch.
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: Mark late events as handled while a recording runs

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted |
| **Date** | 2026-12-05 |
| **Deciders** | The operator |

---

<!-- ANCHOR:adr-002-context -->
### Context

A read-only review of the saved patch found that `autoRecordedCalendarEventIDs` is written only by the calendar loop. A recording the operator starts by hand, or one that patch 0001 starts for a detected meeting, leaves no key. Once it stops inside the first ten minutes of a calendar event with a join link, the next minute tick offers that event again. The old 90 second window had the same flaw for 90 seconds. The wider window makes it last ten minutes.

### Constraints

- The plan froze the scope at two controller call sites and AC-005 counts `autoRecordGracePeriod` in the controller at 2
- Events inside the first 90 seconds are handled by the recording conflict notice and must keep their behavior
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: Fix it in this phase, with a pure policy helper and one controller statement.

**How it works**: `lateAutoRecordEvents` returns the auto-record candidates that started at least 90 seconds ago. The controller adds their keys to `autoRecordedCalendarEventIDs` on every calendar tick that finds a recording running. The helper holds the constant, so the controller count of `autoRecordGracePeriod` stays 2.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Policy helper and one statement** | Pure and unit tested, keeps old behavior inside 90 seconds | The statement has no unit seam | 8/10 |
| Mark every event when any recording starts | Covers recordings shorter than a minute | Changes the first 90 seconds and touches the start path | 4/10 |
| Report it and leave it | No scope change | A regression of the wider window stays | 2/10 |

**Why this one**: It closes the regression the wider window opened and changes nothing for events inside 90 seconds.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- A recording the operator stops no longer brings the same event back

**What it costs**:
- A third hunk in `TranscriberController.swift` that no unit test reaches. Mitigation: the helper holds the logic and the install check covers the wiring

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A recording shorter than the 60 second tick misses the marking | L | The event is offered once, as before the fix |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `ScheduledMeetingNotificationPolicy.swift`: `lateAutoRecordEvents`
- `TranscriberController.swift`: one statement in the recording branch of `checkUpcomingCalendarNotifications`
- `MeetingNotificationControllerTests.swift`: four tests
- `spec.md`: REQ-009 and the scope note. `acceptance-criteria.md`: AC-009

**How to roll back**: Remove the helper, the statement and the four tests, then save the patch again.
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Drop the Chime detection half of phase 005. Keep the late calendar auto-record window at both 90 second sites | The operator does not join Amazon Chime calls | The planner's open question on Chime | REQ-008, AC-008 and ADR-001 |
| Q002 | Fix the dedup regression of the wider window in this phase and then commit | A recording the operator stops by hand brought the same event back for ten minutes | The review finding left as a known limitation | REQ-009, AC-009 and ADR-002 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision. The options are included so the record preserves the full offered choice set.

- **Q001.** Question 7 of the final review: is the operator invited to Amazon Chime calls? Options: keep both halves or drop the Chime half and keep the calendar window. Answer of 2026-12-05: the operator does NOT join Amazon Chime calls. Remove the Chime detection half and keep only the late calendar auto-record window fix.
- **Q002.** The review of the saved patch found that a recording started by hand leaves no dedup key, so the event is offered again. Options: fix it in this phase, or report it and leave it. Answer of 2026-12-05: "Fix it, then commit".
<!-- /ANCHOR:operator-answers-verbatim -->

---
