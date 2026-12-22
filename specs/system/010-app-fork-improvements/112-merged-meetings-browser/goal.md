---
title: "Goal: Phase 112: merged meetings browser"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/112-merged-meetings-browser"
    last_updated_at: "2026-12-18T17:30:00Z"
    last_updated_by: "q112-session"
    recent_action: "Finished the merged meetings browser on branch q112"
    next_safe_action: "Operator reviews q112, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q112-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 112: merged meetings browser

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Merge the Meetings page into one browser: column 1 lists All meetings, Unfiled and the folders, places open as date-grouped meeting rows, Columns is the default when two columns fit and List otherwise, one header row carries the full path, the sidebar lists no folders, and meeting rows link their people to a hover person card, with design-system entries, aligned docs, tests and re-taken renders.

### Decisions

| ID | Decision |
|----|----------|
| D1 | The grouping switch, key, hint and preference are removed. The browser is the only Meetings view |
| D2 | `FolderBrowserSettings.pickedView` is nil until the person picks, and `defaultView(width:zoom:)` resolves Columns or List on every layout |
| D3 | `TranscriberPathBar` is the one 40 point header, and its parts open the app's own Menu panel |
| D4 | `TranscriberPersonCard` opens from avatar stacks and preview chips through the Menu panel, after a 500 ms hover or the Control-Command-P key |
| D5 | Work stays local on branch `q112` from `40697b68`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Browser, default view, migration, header, sidebar and people parts landed with tests
- [x] Design-system entries, docs and checkers aligned at baseline
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, renders are re-taken and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | Branch `q112` commits |
| Design system and docs | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
