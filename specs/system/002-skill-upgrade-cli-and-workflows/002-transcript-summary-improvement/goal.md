---
title: "Goal: Phase 2: transcript-summary-improvement"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "transcript summary improvement goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/002-skill-upgrade-cli-and-workflows/002-transcript-summary-improvement"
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
# Goal: Phase 2: transcript-summary-improvement

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let any session improve one meeting's reading, speaker names and summary through a checked, reversible procedure that never edits the stored transcript.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | A reading copy lives in `$TMPDIR` and is deleted after use; it is never saved as a meeting unless the operator asks |
| D2 | The original summary is saved before every `update-notes` write, and the write is read back |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] The clip run prints the right name with the dictionary and the misheard form without it
- [ ] The router selects `references/improving-meetings.md` for an improvement request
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
