---
title: "Goal: Speaker Identification for the Skilled Transcriber Fork"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "speaker identification goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification"
    last_updated_at: "2026-12-08T15:00:00Z"
    last_updated_by: "planner"
    recent_action: "Plan amended to the operator's answers of 2026-12-08"
    next_safe_action: "A stage 2 brief starts the build"
    blockers: []
    key_files:
      - "spec.md"
      - "decision-record.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "stage-1-plan"
      parent_session_id: null
    completion_pct: 0
    open_questions:
      - "Should the first summary at stop wait for matching so it carries names"
      - "Should meeting chat prompts also use the name layer"
    answered_questions:
      - "Upstream route (2026-12-08)"
      - "Where names show (2026-12-08)"
      - "Consent, retention and defaults (2026-12-08)"
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Speaker Identification for the Skilled Transcriber Fork

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** The forked Skilled Transcriber app recognises people the operator has named before: it names them after a meeting, shows those names wherever the transcript is read, offers the same for older meetings with a kept recording, manages people and voice samples on a People page, and shows provisional names while a meeting runs, with voiceprints kept on this Mac.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Documentation lives in this packet, phased into three children (operator, 2026-12-08) |
| D2 | Code is written only in the worktree `.worktrees/001-speaker-identification` on branch `worktrees/001-speaker-identification`, never in the main tree, and merges after the code convention phases (operator, 2026-12-08) |
| D3 | The first build covers all three parts, live provisional names included (operator, 2026-12-08) |
| D4 | The fork builds its own design and its own code. Upstream items are inspiration only, and no upstream code is copied (operator, 2026-12-08) |
| D5 | At most 4 slices at once on pi with `opencode-go/deepseek-v4.1-flash` at `--thinking max`, the rest of a wave on `vibe`. On a 429, `go` drops to 2 and the overflow goes to `vibe`. Never more than 4 on `go` (operator, 2026-12-08) |
| D6 | Voiceprints stay local: never in iCloud sync, export, CLI output, telemetry or prompts. Applied names resolve at read time on the meeting view, exports, the CLI and summary input. `raw_transcript` keeps `Speaker N` (operator, 2026-12-08) |
| D7 | Stage 1 stops at the report. Stage 2 runs only on a later brief |
| D8 | Voice memory, automatic naming and live names default on, with off switches in Settings and on the People page (operator, 2026-12-08) |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:binding -->
## 2. BINDING

**Read the child goal before working a phase.** Each is authoritative for its
phase and binds as if written here.

| Phase | Goal document |
|-------|---------------|
| 001-voiceprint-store-and-matcher | `001-voiceprint-store-and-matcher/goal.md` |
| 002-people-page-and-assignment | `002-people-page-and-assignment/goal.md` |
| 003-live-provisional-names | `003-live-provisional-names/goal.md` |

**Precedence.** Decisions above outrank child detail. Child detail outranks any
summary of it. Name a conflict rather than resolving it silently.

**Stop.** Only the criteria below decide done. An evaluator sees the objective
string, not these files.
<!-- /ANCHOR:binding -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Stage 1: `validate.sh specs/system/016-speaker-identification --strict --recursive` prints `RESULT: PASSED`, the review is triaged and the report exists
- [ ] Stage 2: each child's completion criteria are met in the worktree
- [ ] The worktree merges after the convention phases on the operator's go-ahead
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
| Upstream read and comparison | Done | `decision-record.md` ADR-001 |
| Claim check | Done | `decision-record.md` ADR-006 |
| Phase plans | Done | The three children's `plan.md` and `tasks.md` |
| Review fan-out | See `scratch/state.md` | |
| Operator answers | Done, 2026-12-08 | Parent `spec.md` section 4, `decision-record.md` ADR-001, ADR-002 and ADR-004 |

### Deviations and findings

| Item | Note |
|------|------|
| Upstream items beyond the brief | The read found the whole eight-step stack and two stand-alone voiceprint pull requests. All are in the comparison |
| Validator strength | The raw scaffold already passed strict validation with placeholders as warnings. Placeholder counts are checked separately |
| First summary keeps `Speaker N` | The session writes it before matching runs. Recorded as a known limit and a parent question, not reordered |
<!-- /ANCHOR:log -->
