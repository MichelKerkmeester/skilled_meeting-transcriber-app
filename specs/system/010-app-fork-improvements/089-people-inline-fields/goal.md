---
title: "Goal: Phase 89: people-inline-fields"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/089-people-inline-fields"
    last_updated_at: "2026-12-17T15:30:00Z"
    last_updated_by: "q089-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q089, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q089-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 89: people-inline-fields

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Rebuild the People page as the Finder-style table of Option A in `decision.md` on the shared inline-table component that the Dictionary added, and extend that component in code and in the design system only where People needs more.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, the Finder list, approved by the operator with the instruction to update and use the design system properly |
| D2 | Return edits the name and Space plays the voice. Default, pending operator |
| D3 | The same people as today, those with a confirmed voice. Default, pending operator |
| D4 | Emails read-only, so no database change. Default, pending operator |
| D5 | No in-place naming of unnamed voices: the naming API needs what only the meeting view resolves. Default, pending operator |
| D6 | Tokens only: theme roles and `rem`, no new color role and no raw color or size |
| D7 | Work stays local on branch `q089`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Every field of a person shows on the row and the name changes where it sits, proven by `PeopleTableTests` in `TEST_FILTERS`
- [x] Header sorting, the pinned unnamed voices, Space, the folds and the narrow window rules work, proven by the same suite and renders `12` to `12e`
- [x] The shared additions exist in code and in the design system with tokens only
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `4e94fe1d` on branch `q089` |
| Screenshots | Done | 197 pictures at `4e94fe1d`, `check_set.py` PASS |
| Build and gates | Done | Build `ok` at `44aebbc9`, two gates 2957 tests in 253 suites |
<!-- /ANCHOR:log -->
