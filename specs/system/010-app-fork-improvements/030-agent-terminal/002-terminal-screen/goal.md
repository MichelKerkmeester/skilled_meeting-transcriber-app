---
title: "Goal: Phase 2: terminal-screen"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "terminal screen goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-002-terminal-screen"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 2: terminal-screen

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Add an Agent terminal tab to the Muesli fork, beside the meeting chat, that opens a login shell in a prepared folder only when the operator clicks Start.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The terminal is added beside the chat. No meeting-chat file changes |
| D2 | The shell is a login shell, never an agent binary, so the operator's profile sets `PATH` |
| D3 | The launch plan carries no meeting text. Agents fetch what they need through `muesli-cli` |
| D4 | The folder is a setting with an empty default, and no tracked file names a home path |
| D5 | One library, pinned with `exact:`, with its license in `NOTICE` |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `swift test --filter AgentTerminalLaunchPlanTests` and `--filter AgentTerminalFolderPreparerTests` exit 0
- [ ] The whole gate exits 0 with the baseline count plus the new tests and `bash scripts/fork.sh build` ends with its `ok` line
- [ ] `git diff --name-only <start>..HEAD -- '*meeting-chat*'` prints nothing
- [ ] `scratch/manual-check.txt` holds six `pass` lines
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
| Library confirmed | Pending | `scratch/dependency.txt` |
| Phase 2 build | gated, awaiting manual check | patch rebuild 0 of 40 differ; SwiftTerm 1.99.6 decision saved |

### Deviations and findings

| Item | Note |
|------|------|
| Library unconfirmed | The design read inferred SwiftTerm, its MIT license and SwiftPM support without fetching. Task T001 confirms or the phase stops |
<!-- /ANCHOR:log -->
