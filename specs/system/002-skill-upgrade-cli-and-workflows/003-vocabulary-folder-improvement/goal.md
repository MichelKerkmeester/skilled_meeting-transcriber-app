---
title: "Goal: Phase 3: vocabulary-folder-improvement"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "vocabulary folder improvement goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/002-skill-upgrade-cli-and-workflows/003-vocabulary-folder-improvement"
    last_updated_at: "2026-12-01T18:45:00Z"
    last_updated_by: "claude-opus-5-5"
    recent_action: "Phase complete, evidence recorded"
    next_safe_action: "None, phase complete"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "transcriber-skill-upgrade-2026-12-01"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 3: vocabulary-folder-improvement

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let any session review the vocabulary and the folder tree against the live library, with the real reach of custom words stated plainly.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `vocabulary.py` never writes `config.json` or the database; adding entries stays the existing closed-app procedure |
| D2 | A structure review proposes; the operator creates, renames and deletes folders in the app |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `vocabulary.py scan --from 2026-11-29 --to 2026-12-01` reports the misheard name 28 times
- [ ] `validate_skill_package.py --strict` exits 0 and `status.sh` exits 0 with no `FAIL` line
- [ ] `validate.sh --strict` on this phase prints `RESULT: PASSED`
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
| Spec, plan and tasks | Done | Authored 2026-12-01 |
| Tasks and verification | Done | Every task ticked after its Verify command passed. Evidence is in `implementation-summary.md` |
| Review | Done | DeepSeek rounds 1 and 2 through `vibe`. Findings for this phase fixed and rechecked |

### Deviations and findings

| Item | Note |
|------|------|
| None yet | - |
<!-- /ANCHOR:log -->
