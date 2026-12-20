---
title: "Goal: Phase 117: operator navigation and pages"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "operator navigation and pages goal"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/117-operator-navigation-and-pages"
    last_updated_at: "2026-12-20T12:00:00Z"
    last_updated_by: "n117-session"
    recent_action: "Started the operator navigation and pages packet on the n117 clone"
    next_safe_action: "Finish the six changes, docs, renders, build, two gates and strict validation"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "n117-2026-12-20"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Phase 117: operator navigation and pages

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Apply the six operator navigation and page fixes after testing the installed app: restore the sidebar meeting folder tree, add app-level mouse back and forward navigation, put Insights in the sidebar, make Settings a regular page, let the chat window drag from anywhere non-interactive, and fix shared dropdown anchoring, with aligned docs, re-taken fixture renders, two passing gates and a closed packet.

### Decisions

| ID | Decision |
|----|----------|
| D1 | The sidebar folder tree returns under the Meetings row by operator decision and supersedes 112 R6. The browser column 1 keeps its folders |
| D2 | One app-level event monitor routes mouse buttons 3 and 4 and the swipe gesture through the pure `PageHistoryRouter`. No page installs its own monitor |
| D3 | Insights joins Capture after Vidshots in the sidebar defaults and saved orders gain it without losing their arrangement |
| D4 | Settings is a main window page with in-page section navigation and `SettingsSectionHistory`. The separate window controller is removed and Command-comma stays |
| D5 | The chat window drags from any non-interactive point through the shared window drag strip and keeps its remembered frame |
| D6 | Dropdown anchoring measures the trigger live, scales placement offsets with zoom and chooses the screen holding the anchor at the shared source |
| D7 | Work stays local on branch `land` in the n117 clone. No push, no install and no branch creation |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Six changes built with tests for routing, sidebar tree, Insights migration, Settings page history, chat drag and dropdown placement math
- [x] Catalog, playbook, changelog, design-system and architecture docs aligned at zero violations
- [x] Build prints ok, two gates pass at or above 3772 tests, affected renders pass `check_set.py`, raw literal scan prints raw=0
- [x] Strict validation prints RESULT: PASSED with Status closed
- [x] git status is clean and the summary is written
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code and tests | Done | Commits cece8a66 and ec51e0e6 on branch `land` |
| Design system and docs | Done | See `implementation-summary.md` |
| Build, gates and renders | Done | Build ok, gate 1 3783 tests in 319 suites passed, gate 2 3783 tests in 319 suites passed, render 330 pictures |
<!-- /ANCHOR:log -->
