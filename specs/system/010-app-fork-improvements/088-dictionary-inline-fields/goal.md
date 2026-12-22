---
title: "Goal: Phase 88: dictionary-inline-fields"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/088-dictionary-inline-fields"
    last_updated_at: "2026-12-17T13:30:00Z"
    last_updated_by: "q088-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator pushes q088, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q088-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 88: dictionary-inline-fields

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Rebuild the Dictionary page as the editable table of Option A in `decision.md`, and make its parts a shared inline-table component in code and in the design system that the People and Templates pages build on next.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, the editable table, approved by the operator with the instruction to update and use the design system properly |
| D2 | The replacement and band filters stay. Default, pending operator |
| D3 | No Suggestions marker, because it needs a new stored field. Default, pending operator |
| D4 | Tokens only: theme roles and `rem`, no new color role and no raw color or size |
| D5 | Work stays local on branch `q088`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] Every field of a word shows and Heard as, Write as and Match change where they sit, proven by `DictionaryTableTests` and `TranscriberInlineTableTests` in `TEST_FILTERS`
- [ ] Header sorting, the sort chip and the narrow window rules work at every zoom, proven by the same suites and renders `17` to `17g`
- [ ] The shared component and its Editable Table entry exist in code and in the design system with tokens only
- [ ] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [ ] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `0c96770d` on branch `q088` |
| Screenshots | Done | `fa39cdaf`, 194 pictures, `check_set.py` PASS |
| Build and gates | Done | `ok` line, then 2947 tests passed twice, `scratch/` logs |
<!-- /ANCHOR:log -->
