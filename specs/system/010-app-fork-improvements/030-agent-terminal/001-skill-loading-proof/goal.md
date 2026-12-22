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
    last_updated_at: "2026-12-18T22:00:00Z"
    last_updated_by: "t030-lane"
    recent_action: "Closed the phase records"
    next_safe_action: "Confirm proof logs and folder links"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-skill-loading-proof"
      parent_session_id: null
    completion_pct: 95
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

**Objective:** Show that claude, opencode and pi each list the Skilled Transcriber skill when started through Terminal.app in one prepared folder outside the repository, before any Swift is written.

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

- [x] `wc -l < scratch/result.txt` prints 3, each line `listed` or `not-listed` with its fallback (Evidence: observed 2026-12-09 in the phase record, scratch outside this clone)
- [x] `rg -ac 'sk-cli-skilled-transcriber' scratch/proof-claude.log scratch/proof-opencode.log scratch/proof-pi.log` prints a count above 0 for each log, or the operator has accepted the `not-listed` line (Evidence: observed 2026-12-09, all three listed, scratch outside this clone)
- [x] `git status --short | wc -l` prints 1, the baseline (Evidence: phase record 2026-12-09)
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
| Proof run | Done, closed 2026-12-09 | `scratch/result.txt` recorded three `listed` lines in the git-ignored scratch folder of the original checkout |
| Operator follow-up | Deferred to the operator | Confirm proof logs and re-point or re-prepare `~/transcriber-agent-folder` if it should be used |

### Deviations and findings

| Item | Note |
|------|------|
| Skill root exposure | The skill root holds `meeting-notes/` and `local-settings.json`, which a link exposes. The scripts forbid a curated link target, so the phase 003 notice carries the fact |
| Broken links today | The live prepared folder's three symlinks point at a folder that is gone on this Mac, recorded as an operator item |
<!-- /ANCHOR:log -->
