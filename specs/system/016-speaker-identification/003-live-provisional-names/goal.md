---
title: "Goal: Phase 3: live-provisional-names"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "live provisional names goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/003-live-provisional-names"
    last_updated_at: "2026-12-08T17:00:00Z"
    last_updated_by: "phase-3-close"
    recent_action: "Phase 3 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Whole-build review, then the operator's live checks and the commit go-ahead"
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
# Goal: Phase 3: live-provisional-names

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Show a provisional name on remote lines while a meeting runs, from the existing system chunks, and replace it with the post-meeting result at stop.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Live names use the existing system chunks, never a new diarizer during capture |
| D2 | A provisional name is display only. Checkpoints and the saved transcript keep `Others` |
| D3 | At stop the live map is dropped and the phase 1 capture names the meeting |
| D4 | Live names are on by default. The switch in Settings and on the People page turns them off (operator, 2026-12-08) |
| D5 | A chunk-purity count is logged at stop, without content |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `gate "$(gate_list)"` in the worktree prints `gate exit=0` with phase 2's count plus this phase's tests
- [x] `fork.sh build` with the worktree cache ends with `ok`
- [ ] A live meeting check by the operator shows a provisional name and `Others` in the saved transcript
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
| Stage 2 build | Done, 2026-12-08 | `scratch/evidence.md`: 1110 tests in 65 suites passed, gate exit=0, build `ok` |
| Operator live checks | Pending | `scratch/evidence.md:14` |

### Deviations and findings

| Item | Note |
|------|------|
| Callback | Takes segments and a name, keyed for display by timestamp and text, not segment ids |
| Embedding failure | One failed embedding turns live names off for the rest of the meeting |
| Display map | `LiveProvisionalSpeakerNames` has no test |
| Saved transcript | The test proves routing and a checkpoint round trip, not a full meeting save |
| Chunk wait | Embedding holds the coordinator actor, so the next chunk may wait for one embedding. Cost unmeasured |
| Views | The floating panel and the meeting view needed no change. They render through the shared live feed view |
<!-- /ANCHOR:log -->
