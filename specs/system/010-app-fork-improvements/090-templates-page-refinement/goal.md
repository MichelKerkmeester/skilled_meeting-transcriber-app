---
title: "Goal: Phase 90: templates-page-refinement"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/090-templates-page-refinement"
    last_updated_at: "2026-12-17T14:55:00Z"
    last_updated_by: "q090-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q090, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q090-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 90: templates-page-refinement

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Refine the Templates page as the guided stack of Option A in `decision.md`: custom templates first, the page against the sidebar, each editor block named for what it does with one line of help, placeholder chips at the cursor, Auto and starter notes, the icon as a button, and a heading helper that reads `##` and `###` and states its limit, on shared form parts added to the design system.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, the guided stack, approved by the operator with the instruction to update and use the design system properly |
| D2 | The renames Instructions and Output layout apply on this page and its help text only. Default, pending operator |
| D3 | Auto's Fallback tag shows in the list and in its detail. Default, pending operator |
| D4 | No custom placeholder editor in this packet. Default, pending operator |
| D5 | No new native dropdown: Start from a starter moves to the Menu panel, per the operator's dropdown rule |
| D6 | Tokens only: theme roles and `rem`, no new color role and no raw color |
| D7 | Work stays local on branch `q090`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Custom lists first with the starters note, Up and Down follow it, and the page sits against the sidebar, proven by `MeetingTemplatesGuidedStackTests` and renders `57` and `57d`
- [x] The heading helper reads both levels and states its count, and the instruction-only preview lists the sections, proven by the same suite and render `57g`
- [x] The shared form parts and the menu button exist in code and in the design system with tokens only
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q090` |
| Screenshots | Done | 199 pictures at the code commit, `check_set.py` PASS |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
