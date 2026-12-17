---
title: "Goal: Phase 92: chat-skills-menu"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/092-chat-skills-menu"
    last_updated_at: "2026-12-17T18:30:00Z"
    last_updated_by: "q092-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q092, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q092-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 92: chat-skills-menu

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build Option A of `decision.md`: the sparkle in the Chat header opens a searchable skills popover on the Menu panel grouped as From your history, Meeting templates and Yours, with a line per skill, a preview footer and a one-time tip, the "/" list uses the same groups, and a Manage skills sheet in the Chat window shows, hides, reorders, previews, duplicates, edits and deletes skills, on shared parts added to the design system.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, approved by the operator with the instruction to update and use the design system properly |
| D2 | Hiding a skill removes it from the menu and "/" only, and Chat may still choose it by itself. Default, pending operator |
| D3 | Meeting and Daily, the operator's own templates, sit in the Yours group. Default, pending operator |
| D4 | The proposed one-line descriptions are used. Default, pending operator |
| D5 | No new native dropdown: the popover is the Menu panel list with its filter field, per the operator's dropdown rule, and the preview is a footer part |
| D6 | Components follow the c107 reference (Untitled UI first, then Base UI and React Aria), named in the design-system docs |
| D7 | Tokens only: theme roles and `rem`, no new color role and no raw color |
| D8 | Work stays local on branch `q092`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] The popover groups skills with a line per row, a preview and a tip, proven by `ChatSkillsCatalogTests`, `ChatSkillsPanelTests` and render `19i`
- [x] "/" shares the groups and matches the line, and hiding stays menu only, proven by `ChatSkillsSlashTests` and render `19j`
- [x] The Manage skills sheet reorders, hides and edits with a keyboard twin, proven by `ChatSkillsCatalogTests`, `ChatSkillsPanelTests` and render `19k`
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q092` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
