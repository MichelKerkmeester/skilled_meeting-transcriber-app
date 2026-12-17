---
title: "Goal: Phase 3: privacy-guardrails"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "privacy guardrails goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-privacy-guardrails"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 3: privacy-guardrails

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make the Agent terminal start only when the operator starts it, show a visible notice about where content goes and stay off in private mode, and state the amendment to the meeting-content rule.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The three guardrails are the operator's answers of 2026-12-09: start only on the operator's action, a visible notice, off in private mode |
| D2 | The root `AGENTS.md` is not edited here. The operator applies the amendment |
| D3 | The notice claims no enforcement. A shell can run anything |
| D4 | A terminal build without this phase is not installed |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `swift test --filter AgentTerminalGuardrailTests` exits 0
- [ ] The whole gate exits 0 and `bash scripts/fork.sh build` ends with its `ok` line
- [ ] `git diff --stat -- AGENTS.md` prints nothing and spec.md section 3 holds the replacement for line 13
- [ ] `scratch/manual-check.txt` holds four `pass` lines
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
| Packet planned | Done | `/speckit:plan :auto` run 2026-12-09, nothing built |
| Notice approved | Pending | `scratch/notice-draft.txt` and the operator's yes |

### Deviations and findings

| Item | Note |
|------|------|
| Open question: end on private mode | The plan ends a running session when private mode turns on. The operator's answer says `Off in private mode`, which does not say what happens to a session already running |
<!-- /ANCHOR:log -->
