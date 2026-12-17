---
title: "Goal: Phase 1: skill-loading-proof"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "skill loading proof goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/001-skill-loading-proof"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-skill-loading-proof"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 1: skill-loading-proof

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Show that claude, opencode and pi each list the Muesli skill when started through Terminal.app in one prepared folder outside the repository, before any Swift is written.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The skill is linked into the folder and never copied, because its scripts resolve the library from their own path |
| D2 | The proof asks for skill names only. No session runs the skill or reads a meeting |
| D3 | The folder is not the skill folder and not under the repository |
| D4 | Phase 002 starts only after the three result lines are on file and the operator has read them |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `wc -l < scratch/result.txt` prints 3, each line `listed` or `not-listed` with its fallback
- [ ] `rg -ac 'sk-muesli-meetings' scratch/proof-claude.log scratch/proof-opencode.log scratch/proof-pi.log` prints a count above 0 for each log, or the operator has accepted the `not-listed` line
- [ ] `git status --short | wc -l` prints 1, the baseline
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
| Packet planned | Done | `/speckit:plan :auto` run 2026-12-09, nothing executed |
| Proof run | Pending | `scratch/result.txt` |

### Deviations and findings

| Item | Note |
|------|------|
| Skill root exposure | The skill root holds `meeting-notes/` and `local-settings.json`, which a link exposes. Open question: does the operator want a curated link target? The scripts forbid one, so the notice of phase 003 carries the fact |
<!-- /ANCHOR:log -->
