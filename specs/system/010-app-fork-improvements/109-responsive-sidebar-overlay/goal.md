---
title: "Goal: Phase 109: responsive sidebar overlay"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/109-responsive-sidebar-overlay"
    last_updated_at: "2026-12-18T09:55:00Z"
    last_updated_by: "q109-session"
    recent_action: "Authored the durable directive for the responsive sidebar overlay"
    next_safe_action: "Operator reviews q109, installs when idle, ticks scratch/manual.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q109-2026-12-18"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Phase 109: responsive sidebar overlay

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make the dashboard sidebar responsive: below a compact breakpoint it starts as the 68 point icon rail and opens the full 196 point sidebar as a dismissable overlay above the detail, with one presentation model, a reusable dismiss layer, design-system registration and entries, aligned product docs, tests and re-taken reference renders.

### Decisions

| ID | Decision |
|----|----------|
| D1 | `DashboardSidebarPresentation` owns the regular or compact mode, the remembered regular collapse choice and the compact overlay open state, following shadcn/ui Sidebar's `useSidebar` state split |
| D2 | Below 760 points at actual size, compared in unzoomed points through `rem(760)`, the sidebar starts as the 68 point rail whatever the wide choice is. Opening it draws the full 196 point sidebar in `DashboardSidebarOverlay` above the detail on `backgroundRaised` with a `listBorder` trailing edge, the floating shadow and a black scrim at `TranscriberTheme.opacityStrong` (0.60). The detail keeps its width |
| D3 | The overlay closes on an outside click or tap, the collapse button, Escape, a chosen destination and the window growing past the breakpoint. Dismissal is the reusable `TranscriberOverlayDismissLayer`. Focus moves into the overlay on open and returns to the rail toggle on close |
| D4 | Sidebar, Sidebar overlay and Overlay dismiss layer are registered in `components.json` with tiers and axes, documented under the five headings naming shadcn/ui, Untitled UI, React Aria and Radix Primitives, and shown in the design system HTML |
| D5 | Work stays local on branch `q109` from the q094b head `53f49548`. No push and no install, because the operator may be recording |
<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] Research and decision written first with links and references named
- [x] Model, responsive layout, overlay, dismiss layer, tests and design-system entries landed
- [x] Docs and checkers stay aligned and keep their baselines
- [x] Build prints `ok`, two gate runs pass at or above 2928 tests, renders are re-taken and `check_set.py` passes
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is volatile progress, not part of the directive.

| Item | State | Evidence |
|------|-------|----------|
| Code | Done | Branch `q109` commits |
| Design system and docs | Done | See `implementation-summary.md` |
| Build and gates | Done | See `implementation-summary.md` |
<!-- /ANCHOR:log -->
