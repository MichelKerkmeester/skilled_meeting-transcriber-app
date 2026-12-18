---
title: "Acceptance Criteria: Responsive sidebar overlay"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "responsive sidebar acceptance criteria"
  - "sidebar overlay acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Responsive sidebar overlay

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/109-responsive-sidebar-overlay` |
| **Scope** | Research, decision, presentation model, responsive layout, overlay, dismiss layer, tests, design system, product docs, renders, build, gates and done-check |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the four references, When `research/research.md` and `decision.md` are read, Then anatomy, states, dismissal rules, focus, keyboard and state split are recorded with links and each rule names its reference | `research/research.md`, `decision.md` | Met | - |
| AC-002 | REQ-002 | Given a window below 760 unzoomed points, When it first lays out, Then the sidebar starts as the 68 point rail whatever the wide choice is and the breakpoint compares in unzoomed points at 100 and 200 percent | `ResponsiveSidebarTests`, done-check leg 3 | Met | - |
| AC-003 | REQ-003 | Given compact mode, When the sidebar opens, Then the full 196 point sidebar draws above the detail in a higher z order with a raised theme surface, shadow and scrim and the detail width is unchanged | `ResponsiveSidebarTests`, done-check legs 3 and 5 | Met | - |
| AC-004 | REQ-004 | Given the open overlay, When the person clicks outside, presses the collapse button, presses Escape, chooses a destination or grows the window past the breakpoint, Then the overlay closes and the rail returns | `ResponsiveSidebarTests`, `OverlayDismissLayerTests`, done-check leg 3 | Met | - |
| AC-005 | REQ-005 | Given the open overlay, When focus moves, Then keyboard focus enters the overlay, VoiceOver focus moves to the labelled modal Sidebar region and the scrim is hidden. On close focus returns to the rail toggle | `DashboardContentLayout`, `DashboardSidebarOverlay`, done-check leg 5 | Met | - |
| AC-006 | REQ-006 | Given regular mode, When the person collapses the sidebar, enters compact, opens and closes the overlay and grows the window again, Then the remembered rail choice returns and the overlay never changed it | `ResponsiveSidebarTests`, done-check leg 3 | Met | - |
| AC-007 | REQ-007 | Given the responsive sidebar, When state and dismissal are read, Then one presentation model owns the mode, wide choice and overlay state, the layout reads it and dismissal is the reusable dismiss layer | `dashboard-sidebar-presentation.swift`, `muesli-overlay-dismiss-layer.swift`, done-check legs 3 and 5 | Met | - |
| AC-008 | REQ-008 | Given the design system, When the manifest, README, HTML and mapping are read, Then the three components are registered with tiers and axes, documented under five headings with references named and shown as specimens | `DesignSystemManifestTests`, done-check leg 7 | Met | - |
| AC-009 | REQ-009 | Given the overlay, When it opens or closes, Then it slides and fades with `MuesliMotion.navigation`, and under Reduce Motion it appears and leaves at once | `DashboardSidebarOverlay`, done-check leg 5 | Met | - |
| AC-010 | REQ-010 | Given the new suites, When they run, Then breakpoint maths, compact start state, overlay open and each close path, wide memory and detail width all pass and both suites are in `TEST_FILTERS` | `ResponsiveSidebarTests`, `OverlayDismissLayerTests`, done-check leg 4 | Met | - |
| AC-011 | REQ-011 | Given the render set, When it is re-taken, Then the 600 point rail and overlay renders exist, the 520 point Dictionary render shows the rail, changed screens are refreshed and `check_set.py` passes with plain `python3` | done-check leg 9 | Met | - |
| AC-012 | REQ-012 | Given the docs and checkers, When they are read and run, Then the catalog, playbook, changelog, architecture and README are aligned and the checkers keep their baselines | done-check leg 8 | Met | - |
| AC-013 | REQ-013 | Given the final tree, When built, gated twice and checked, Then the build prints `ok`, both gates pass at or above 2928 tests, the validator passes and `done-check.sh` fails only on the manual and VoiceOver rows | done-check legs 2, 3 and 10 | Met | - |
| AC-015 | REQ-014 | Given the dashboard, When the person presses Control-Command-S or chooses the View menu item or the Command-K row, Then the wide sidebar switches between expanded and the rail or the compact overlay opens and closes, and the menu, tooltips and panel row all show ⌃⌘S from one constant | `SidebarToggleShortcutTests`, done-check legs 4 and 5 | Met | - |
| AC-016 | REQ-015 | Given the design system, When the three entries and specimens are read, Then each links its reference and says which anatomy, state, keyboard and accessibility rules came from it | done-check leg 6 | Met | - |
| AC-014 | REQ-005, REQ-006, REQ-014 | Given the installed app, When the operator runs the manual and VoiceOver rows | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-013, AC-015 and AC-016 are met with the evidence named. AC-014 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
