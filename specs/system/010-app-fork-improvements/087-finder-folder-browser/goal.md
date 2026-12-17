---
title: "Goal: Phase 87: finder-folder-browser"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/087-finder-folder-browser"
    last_updated_at: "2026-12-17T23:59:00Z"
    last_updated_by: "q087-session"
    recent_action: "Authored the durable directive"
    next_safe_action: "Operator reviews q087, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q087-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 87: finder-folder-browser

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build round two's Option A layout with round four's tile B as Folder mode of the Meetings page: a Finder-style browser with icons as timeline folder tiles, a sortable list with a Latest column, Miller columns, a preview pane, a foot path bar whose folder parts open the shared Menu panel, back and forward, a sidebar folder click that opens that folder in the same browser, a folded Today line, an icon-size slider and per-folder view memory, and register the new shared components in the design system.

### Decisions

| ID | Decision |
|----|----------|
| D1 | Option A layout approved, round-four tile B chosen, "is approved do make sure we properly update and use design system" |
| D2 | Timeline window is eight weeks (56 days). Default, pending operator |
| D3 | No tag colours per folder. Default, pending operator |
| D4 | Newest date shows at medium. Length and month marks at large. Default, pending operator |
| D5 | View keys are Control-Command-1, 2 and 3. Command-1, 2 and 3 stay on sidebar rows. Default, pending operator |
| D6 | View, sort and icon size are remembered per folder with Use as defaults. Default, pending operator |
| D7 | The icon-size slider has no key. Default, pending operator |
| D8 | Path bar parts and the sort chip open the shared Menu panel, never a native menu |
| D9 | Follow the tiered hybrid in the 107 architecture analysis and the component reference rule |
| D10 | Work stays local on branch `q087`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Folder mode draws the icon, list and column views with the timeline tiles, folder summary and preview pane, proven by `FolderSummaryTests`, `FolderBrowserTests` and the folder browser renders
- [x] The path bar and sort chip open the shared Menu panel, and view, sort and icon size are remembered per folder with Use as defaults
- [x] The design system registers Tile grid, Slider, Sort chip and Folder tile with README and HTML entries
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | `feat(app)` commit on branch `q087` |
| Screenshots | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
