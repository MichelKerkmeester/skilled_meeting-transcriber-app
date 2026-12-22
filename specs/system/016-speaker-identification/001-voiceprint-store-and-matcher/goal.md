---
title: "Goal: Phase 1: voiceprint-store-and-matcher"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "voiceprint store and matcher goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/001-voiceprint-store-and-matcher"
    last_updated_at: "2026-12-08T13:30:00Z"
    last_updated_by: "phase-1-close"
    recent_action: "Phase 1 built and landed in the build worktree, whole gate and build pass"
    next_safe_action: "Phase 2 build"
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
# Goal: Phase 1: voiceprint-store-and-matcher

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Keep one voiceprint per meeting speaker in local-only tables linked to the app's people, name or suggest who each speaker is with a pure matcher, and expose a label to display name map for the read-time name layer, without any view beyond three settings switches.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Voice rows point to `meeting_people.id`. No separate profile table |
| D2 | One stored print per meeting speaker, never averaged in place. Only a user-confirmed name teaches |
| D3 | Thresholds are config fields with placeholder defaults. Voice memory, automatic naming and live names default on (operator, 2026-12-08) |
| D4 | No vector or voice field in sync, export, CLI output, telemetry or prompts. Applied names reach export, the CLI and summary input only through phase 2's read-time layer |
| D5 | Code only in slice copies landed into the build worktree, never the main tree |
| D6 | The fork's own design and code. Upstream is inspiration only and no upstream code is copied (operator, 2026-12-08) |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `gate "$(gate_list)"` in the worktree prints `gate exit=0` with the baseline count plus this phase's tests
- [x] `TRANSCRIBER_FORK_CACHE="$C" bash scripts/fork.sh build` in the worktree ends with `ok`
- [x] `gate_list | tr '|' '\n' | grep -c -E '^Speaker'` prints 6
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
| Stage 2 build | Done, 2026-12-08 | `scratch/evidence.md`: 981 tests in 50 suites passed, gate exit=0, build `ok` |

### Deviations and findings

| Item | Note |
|------|------|
| meeting-session hunk | 18 added lines against about 12 planned, so prints survive the resume override |
| Re-transcription | `diarizeRecordedAudio` in the controller stores no prints |
| Microphone mapping | Multi-speaker microphone mapping has no test |
| AC-008 | Met by fix-up 1G, landed with phase 2. The import capture with route `mixed` passed 10 capture tests (`../002-people-page-and-assignment/scratch/evidence.md:8`) |
<!-- /ANCHOR:log -->
