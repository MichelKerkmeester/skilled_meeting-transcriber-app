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
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "t030-lane"
    recent_action: "Built the guardrails and closed the records"
    next_safe_action: "Run the operator manual check"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-privacy-guardrails"
      parent_session_id: null
    completion_pct: 95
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

- [x] `swift test --filter AgentTerminalGuardrailTests` exits 0 (Evidence: 15 tests passed in both t030 gate runs at 3194 tests in 291 suites, 2026-12-18)
- [x] The whole gate exits 0 and `bash scripts/fork.sh build` ends with its `ok` line (Evidence: build rc=0 ok line and both t030 gate logs at 3194 tests in 291 suites, 2026-12-18)
- [x] `git diff --stat -- AGENTS.md` prints nothing and spec.md section 3 holds the replacement for line 13 (Evidence: root file unchanged, section 3 carries "two exceptions")
- [ ] `scratch/manual-check.txt` holds four `pass` lines (deferred to the operator, not claimed done)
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
| Notice drafted | Done, operator approval deferred | `scratch/notice-draft.txt` carries the three facts and the no-enforcement line. Wording stays open for the operator |
| Guardrails built | Done | `AgentTerminalStartPolicy`, permanent notice, private-mode face, sidebar hide, end-on-private-mode, `AgentTerminalGuardrailTests` (15 tests) |
| Docs and checkers | Done | Catalog entry `app-shell/agent-terminal.md` with Origin fork-added (agent-terminal), playbook MUE-282, parent map updated, known agent-terminal catalog finding cleared |
| Manual check | Deferred to the operator | `scratch/manual-check.txt` holds four pending lines, not claimed done |

### Deviations and findings

| Item | Note |
|------|------|
| Open question: end on private mode | Resolved and implemented: turning private mode on ends a running shell within the same main-actor turn through `ContentPrivacy.didChangeNotification`. The guardrail suite covers the end |
| Notice wording approved | The permanent notice is drafted and pinned by test. The operator's approval of the final wording stays an operator item |
| Root AGENTS.md amendment | Stated in `spec.md` section 3. The root file is unchanged and applying or rejecting it is the operator's |
<!-- /ANCHOR:log -->
