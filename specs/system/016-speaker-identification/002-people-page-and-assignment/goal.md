---
title: "Goal: Phase 2: people-page-and-assignment"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "people page and assignment goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/002-people-page-and-assignment"
    last_updated_at: "2026-12-08T16:00:00Z"
    last_updated_by: "phase-2-close"
    recent_action: "Phase 2 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Phase 3 build"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "stage-1-plan"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 2: people-page-and-assignment

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let the operator name a speaker once and see that name wherever the transcript is read, accept or reject suggested names, review older meetings, and manage people, their voice samples and the speaker switches on their own page, with every choice locked and every batch undoable.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Names resolve at read time through one layer on the meeting view, exports, the CLI and summary input. `raw_transcript` keeps its labels. No vector reaches any surface (operator, 2026-12-08) |
| D2 | A suggestion below the automatic floor is never applied without a click. Automatic naming is on by default. Backfill never applies on its own |
| D3 | A user choice is locked. No automatic pass changes it |
| D4 | People is its own sidebar destination. The directory in Meetings stays as it is |
| D5 | Backfill is a review pass the operator starts, with one undo per batch |
| D6 | The People page header carries the three speaker switches, beside the same three in Settings (operator, 2026-12-08) |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `gate "$(gate_list)"` in the worktree prints `gate exit=0` with phase 1's count plus this phase's tests
- [x] `fork.sh build` with the worktree cache ends with `ok`
- [ ] The People page check in `tasks.md` is recorded with a screenshot path under `scratch/`
- [x] `validate.sh --strict --recursive` on the parent prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Stage 1 plan | Done | `spec.md`, `plan.md`, `tasks.md` written on 2026-12-08 |
| Operator answers | Done, 2026-12-08 | Parent `spec.md` section 4 |
| Stage 2 build | Done, in the worktree, not committed | Whole gate `Test run with 1076 tests in 62 suites passed`, gate exit=0. Build `ok`. `scratch/evidence.md` |
| Operator UI check | Pending | T033 in `tasks.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Re-transcription and assignments | A re-transcription renumbers speakers, so kept assignments may resolve on the wrong speakers. Open, in `spec.md` risks |
| First summary at stop | Keeps `Speaker N`. Known limit |
| `transcribe --summarize` | Not covered by the name layer |
| Backfill review late Cancel | Cancel after the run finishes and before the result shows does not undo that run |
| T024 mutation proof | Inverted the rename assertion instead of removing a layer call |
<!-- /ANCHOR:log -->
