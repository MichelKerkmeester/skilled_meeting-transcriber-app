---
title: "Goal: Phase 93: settings-modal"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/093-settings-modal"
    last_updated_at: "2026-12-17T20:00:00Z"
    last_updated_by: "q093-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q093, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q093-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 93: settings-modal

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build Option A of `decision.md`: Settings, Models, Shortcuts and About open in one separate Raycast-style window with a toolbar of eight tabs and one search, Command-comma opens it, Escape or Command-W closes it and it reopens on the last tab. Every deep link goes through one route, `transcriber-cli ui navigate` included, and the sidebar keeps the main pages with one Settings row at the foot carrying the update badges, on a toolbar tab list added to the design system.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A, approved by the operator with the instruction to update and use the design system properly |
| D2 | Templates stays a main page. Default, pending operator |
| D3 | Chat and Terminal stay buttons that open the chat window. Default, pending operator |
| D4 | The window follows the main window's zoom. Default, pending operator |
| D5 | Insights stays where it is, reached from the Today card. Default, pending operator |
| D6 | No new native dropdown, per the operator's dropdown rule. The page layout's native section menu goes with the section list |
| D7 | The tab list follows Untitled UI's Tabs, with React Aria's keys and Radix's part names, named in the design-system docs |
| D8 | Tokens only: theme roles and `rem`, no new color role and no raw color |
| D9 | Work stays local on branch `q093`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Settings opens as its own window with the eight tabs and search, proven by `SettingsWindowTabsTests` and render `26-settings-general`
- [x] Every caller lands on its tab and heading without changing the main page, proven by `SettingsWindowRoutingTests` and `ComputerUseSettingsTests`
- [x] The search finds settings and shortcuts with counts on the tabs, proven by `SettingsWindowSearchTests` and render `26d-settings-search-floating`
- [x] The sidebar keeps the main pages and one Settings row with the badge, proven by `SidebarSectionTests` and render `23e-sidebar-settings-update`
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q093` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
