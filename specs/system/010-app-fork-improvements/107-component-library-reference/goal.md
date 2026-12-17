---
title: "Goal: Phase 107: component-library-reference"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/107-component-library-reference"
    last_updated_at: "2026-12-17T23:30:00Z"
    last_updated_by: "q107s-session"
    recent_action: "Authored the durable directive for the contract scaffold"
    next_safe_action: "Operator reviews q107s and the Badge entry, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q107s-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 107: component-library-reference

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Build the design-to-code contract scaffold of the adopted tiered architecture: a component manifest of every current shared component with its tier, Swift type, enum axes and doc anchors, a component entry template with one written entry, a W3C design tokens export of the Swift theme in the Figma variables layout with a golden test, and manifest guard tests in report mode. No component looks or behaves differently, and no Figma file is created.

### Decisions

| ID | Decision |
|----|----------|
| D1 | The tiered hybrid of `research/architecture-analysis.md` is the design-system rule, adopted by the operator on 2026-12-17 |
| D2 | Swift stays the token source. The file is an export checked by a golden test, never a generator input |
| D3 | One token file with one top-level object per Figma collection. Default, pending operator |
| D4 | Lengths and type sizes export as numbers, as Figma variables hold them. Default, pending operator |
| D5 | Badge is the worked example entry. Default, pending operator |
| D6 | A component with no doc entry has a null anchor and the parity report names it. Default, pending operator |
| D7 | Work stays local on branch `q107s`. No push and no install |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `components.json` lists every shared component, proven by an empty unlisted report
- [x] `tokens.json` equals the theme export, proven by `DesignTokenExportTests` and a failing canary
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, checkers keep their baselines and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the operator rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Research | Done | `research/`, `decision.md` |
| Contract scaffold | Done | `feat(app)` commit on branch `q107s` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
