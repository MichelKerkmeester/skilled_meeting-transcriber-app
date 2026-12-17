---
title: "Goal: Phase 91: chat-settings-and-model-selector"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/091-chat-settings-and-model-selector"
    last_updated_at: "2026-12-17T17:00:00Z"
    last_updated_by: "q091-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q091, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q091-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 91: chat-settings-and-model-selector

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build Option A of `decision.md`: each chat keeps its own model over a chat default that meeting summaries do not share, the header model chip opens a searchable picker grouped by provider with capability badges and a model settings page, a chat settings panel docks beside the conversation, and the composer is one centred row with a real 24 point plus, on shared parts added to the design system.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, approved by the operator with the instruction to update and use the design system properly |
| D2 | Chat gets its own default model, stored per chat in the existing JSON column with no table change. Default, pending operator |
| D3 | No web search. Default, pending operator |
| D4 | No new native dropdown: the picker, the plus and the panel's menus use the Menu panel, per the operator's dropdown rule |
| D5 | Components follow the c107 reference (Untitled UI first, then React Aria and Base UI), named in the design-system docs |
| D6 | Tokens only: theme roles and `rem`, no new color role and no raw color |
| D7 | Work stays local on branch `q091`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] A chat's model answers that chat only and summaries keep theirs, proven by `ChatModelSettingsTests`
- [x] The chip, picker and panel draw and keep their keys, proven by `ChatModelPickerTests`, `ChatComposerRowTests` and renders `19e`, `19f` and `19g`
- [x] The composer row is centred with a 24 point plus on the Menu panel, proven by `ChatComposerRowTests`
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q091` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
