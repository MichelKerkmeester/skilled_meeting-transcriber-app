---
title: "Goal: Skilled Transcriber Meetings system and operator skill"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "Skilled Transcriber meetings skill goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/001-skilled-transcriber-meetings-skill"
    last_updated_at: "2026-11-28T14:40:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Authored the durable directive"
    next_safe_action: "None; packet closeable"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "transcriber-meetings-2026-11-28"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Skilled Transcriber Meetings system and operator skill

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give any new session what it needs to keep the operator's Skilled Transcriber meeting library organised and useful: filing, recaps, action items and safe settings changes.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The system lives in a private folder, `AI Systems/Skilled Transcriber Meetings`, git-ignored in the AI Systems repository, with a local git that has no remote and no commits. |
| D2 | The daily recap is a skill procedure over meeting data. Time Turner and Skilled Transcriber's scheduled recap stay off, so nothing captures the screen. |
| D3 | The skill is a custom operator skill built with `sk-create-skill`, modelled on `sk-holyarrs-nas`; Skilled Transcriber's shipped `transcriber-agent` skill is read for its CLI contract, not installed. |
| D4 | Folder moves and other database writes happen only with Skilled Transcriber closed and after a dated database backup. |
| D5 | The skill sits at the root of the system folder, not in a nested `sk-*` folder, because no Claude Project is built from it. |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `validate_skill_package.py sk-cli-skilled-transcriber --strict` prints `PASS (exit 0)` on a copy named after the skill.
- [x] `bash scripts/status.sh` exits 0 with no `FAIL` line.
- [x] `git -C "<AI Systems root>" check-ignore "AI Systems/Skilled Transcriber Meetings"` prints the folder.
- [x] `validate.sh <this packet> --strict` prints `RESULT: PASSED`.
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
| Folder, local git, track metadata, packet scaffold | Done | `create.sh --level 2 --with-goal --path specs/system/001-skilled-transcriber-meetings-skill` listed the packet files |
| Skill, scripts, system docs | Done | `validate_skill_package.py --strict` printed `PASS (exit 0)`; `status.sh` exit 0 |
| Catalog alignment (amendment) | Done | Catalog, playbook, skill and document validators pass; cross-check of eight alignment rules passes |
| Skill at the folder root (amendment) | Done | No path names `sk-cli-skilled-transcriber/` outside `specs/`; 117 links resolve; status, catalog, playbook, README and skill checks pass |
| Review fixes (amendment) | Done | Router passes 10 of 10 advertised prompts; three emptied packet lines restored; v1.1.1.0; root metadata `passed=2 failed=0` |
| Second DeepSeek review | Done | exit_code 0, outcome finished; 9 findings fixed, 1 rejected with evidence |
| DeepSeek review | Done | `export.json` exit_code 0, outcome finished; 15 findings (7 P1, 8 P2, 0 P0), all confirmed and fixed; `update-notes` writing `formatted_notes` only and re-transcribe keeping written notes were confirmed in Skilled Transcriber's source first |

### Deviations and findings

| Item | Note |
|------|------|
| Package name check | sk-doc requires the folder name to equal the skill name, which `Skilled Transcriber Meetings` cannot. The rule serves skill auto-discovery, which this folder does not use, so the package check runs on a named copy |
| Path rewrite in this packet | The bulk strip of the old folder prefix also emptied three historical lines here, which named the old path on purpose. An independent review found them, and they are restored |
| Rejected finding | The layout-0 notes concern does not apply: the live schema has no `notes_layout_version` column |
| Review dispatch | The child ran with only `read_file` and `grep` enabled, so three bash calls it attempted were denied by design; it finished on the read tools |
| Daily recap (item 9 of the request) | Skilled Transcriber runs its scheduled recap only when Time Turner is on (`TimeTurnerDailySchedule` guards on `config.timeTurnerEnabled`). The operator chose a skill recap instead, D2. |
<!-- /ANCHOR:log -->
