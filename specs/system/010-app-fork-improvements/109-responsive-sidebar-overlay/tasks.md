---
title: "Tasks: Phase 109: responsive sidebar overlay"
description: "The task list for the responsive sidebar, one line per step, each done line naming its evidence."
trigger_phrases:
  - "responsive sidebar tasks"
  - "sidebar overlay tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 109: responsive sidebar overlay

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline, research and decision

- [x] T001 q094b passed its gates at `53f49548` per `~/muesli-recovery/builds/q094b-summary.md`. The clone starts from that head. Evidence: `git log --oneline -1` in the clone and the q094b summary
- [x] T002 107 research files read, and shadcn/ui Sidebar, Untitled UI sidebar navigation, React Aria overlays and Radix DismissableLayer read in the downloaded library copies. Evidence: `research/research.md`
- [x] T003 `decision.md` written with the SwiftUI shape, the reference for each rule and the defaults pending the operator. Evidence: `decision.md`
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Model, layout, overlay and dismiss layer

- [x] T004 `DashboardSidebarPresentation` with the `inline`, `rail`, `overlay` style, the `closed`, `open` overlay state, the mode and focus target enums, the regular-mode memory and the overlay transitions. Evidence: `dashboard-sidebar-presentation.swift`, `ResponsiveSidebarTests`
- [x] T005 Breakpoint, inline width and detail width maths in `DashboardWindowLayout`, compared in unzoomed points through `rem(760)`. Evidence: `dashboard-root-view.swift`, `ResponsiveSidebarTests`
- [x] T006 `MuesliOverlayDismissLayer` with protected frame geometry, outside-click consumption, host-window Escape monitoring and inactive pass-through. Evidence: `muesli-overlay-dismiss-layer.swift`, `OverlayDismissLayerTests`
- [x] T007 `DashboardSidebarOverlay` with scrim, raised panel, trailing edge, top highlight, shadow, slide and fade motion, Reduce Motion and the labelled modal accessibility region. Evidence: `dashboard-sidebar-overlay.swift`
- [x] T008 `DashboardContentLayout` rewritten to read the presentation, lay out the inline column or the rail plus overlay, protect the detail while open and move focus in and back to the rail toggle. Evidence: `dashboard-root-view.swift`
- [x] T009 `SidebarView` surface colour, toggle focus binding and destination callback, and `DashboardRootView` wiring including the width update on layout. Evidence: `sidebar-view.swift`, `dashboard-root-view.swift`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Tests and design system

- [x] T010 `ResponsiveSidebarTests` and `OverlayDismissLayerTests` in `responsive-sidebar-tests.swift`, registered in `TEST_FILTERS`, and the existing `WindowAppearanceTests` harnesses updated. Evidence: `responsive-sidebar-tests.swift`, `scripts/fork.sh`
- [x] T011 Sidebar, Sidebar overlay and Overlay dismiss layer registered in `components.json`, five-heading README entries naming shadcn/ui, Untitled UI, React Aria and Radix Primitives, HTML specimens and a ledger row in `styles/mapping.md`. Evidence: `app/design-system/`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Docs, renders and verification

- [x] T012 Feature catalog entry `app-shell/sidebar-overlay.md`, updated `app-shell/sidebar.md`, root catalog section and fork table row, `app/fork/features.tsv` row, playbook MUE-281, root playbook entry, changelog section, ARCHITECTURE paragraph, app target README and refreshed catalog anchors. Evidence: checkers output
- [x] T013 Two 600 point reference renders added and the full render set re-taken, indexes and contact sheet updated, `check_set.py` passed with plain `python3`. Evidence: `scratch/render.log`, `scratch/check-set.log`
- [x] T014 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T015 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`
- [x] T016 `scripts/done-check.sh` fails only on the manual and VoiceOver rows. Evidence: done-check output
- [O] T017 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-4 -->

---

## Phase 5: Operator shortcut and refinement (branch r109)

- [x] T018 `DashboardSidebarCommand` with the Control-Command-S constant, the Show and Hide words, the animated toggle and the Command-K row, the View menu item and its validation, the tooltips, the window controller as the model owner and the environment for the pages' panels. Evidence: `dashboard-sidebar-presentation.swift`, `app-delegate.swift`, `recent-history-window-controller.swift`, `SidebarToggleShortcutTests`
- [x] T019 Refinements: the motion token in place of the raw toggle curve, the hidden sidebar guard, Escape for a composing or editing text input inside the overlay and the folder rename cancel. Evidence: `dashboard-sidebar-presentation.swift`, `muesli-overlay-dismiss-layer.swift`, `sidebar-view.swift`, `OverlayDismissLayerTests`
- [x] T020 `SidebarToggleShortcutTests` registered in `TEST_FILTERS`, and the toggle words in `WindowAppearanceTests` follow the new label. Evidence: `responsive-sidebar-tests.swift`, `scripts/fork.sh`
- [x] T021 Design-system entries and specimens link their references and name the key, `components.json` lists the toggle command, and the catalog, playbook, changelog, ARCHITECTURE and app README name the key. Evidence: done-check legs 6 and 7
- [x] T022 Build, two gates and the full render at the r109 code head, `check_set.py` with plain `python3`, and the done-check. Evidence: `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/render.log`, `scratch/check-set.log`, `scratch/done-check.log`
- [O] T023 The three new manual rows in `scratch/manual.md` for the shortcut, the tooltips and panel row, and Escape inside a rename

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T017 and T023 are the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` and `research/research.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md` and `decision.md`
- [x] CHK-103 [P1] q094b gate results read and the checker baseline captured at `53f49548`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and component metrics only in the new and changed code, no raw colour or size
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new native dropdown, menu, picker or context menu is added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] New suites `ResponsiveSidebarTests` and `OverlayDismissLayerTests` pass
- [x] CHK-121 [P0] `UIPolishConventionTests`, `DesignSystemManifestTests` and `DesignTokenExportTests` pass
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 2928 tests
- [x] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [x] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML and mapping aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live in `app/muesli-native/sources/muesli-native-app/`
- [x] CHK-151 [P1] Packet docs, scripts, scratch logs and research live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks pass. The only open items are the operator's manual and VoiceOver rows in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
