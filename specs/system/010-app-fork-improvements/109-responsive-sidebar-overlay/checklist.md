---
title: "Checklist: responsive sidebar overlay"
description: "The working checklist for the responsive sidebar: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "responsive sidebar checklist"
  - "sidebar overlay checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: responsive sidebar overlay

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and screenshots land locally on branch `q109` with the Spec trailer, never pushed and never installed.

## Foundation and behaviour

- [x] CHK-001 The four references were read and `research/research.md` records anatomy, states, dismissal rules, focus and keyboard behaviour and the state split. `decision.md` names the reference for each rule. Met: `research/research.md`, `decision.md`.
- [x] CHK-002 `DashboardSidebarPresentation` owns the mode, the remembered regular collapse choice and the overlay state, with the `inline`, `rail`, `overlay` style and the `closed`, `open` overlay state. Met: `ResponsiveSidebarTests`, done-check leg 3.
- [x] CHK-003 The compact breakpoint is 760 points at actual size compared in unzoomed points through `rem`, and compact mode starts as the 68 point rail whatever the wide choice is. Met: `ResponsiveSidebarTests`, done-check leg 3.
- [x] CHK-004 In compact mode opening the sidebar shows the full 196 point sidebar as an overlay above the detail on a raised surface with a theme shadow and theme scrim, and the detail width stays unchanged. Met: `ResponsiveSidebarTests`, done-check legs 3 and 5.
- [x] CHK-005 The overlay closes on an outside click or tap, the collapse button, Escape, a chosen destination and the window growing past the breakpoint. Met: `ResponsiveSidebarTests`, `OverlayDismissLayerTests`, done-check leg 3.
- [x] CHK-006 Focus moves into the overlay on open and returns to the rail toggle on close, VoiceOver focus moves to the labelled modal Sidebar region and the scrim is hidden from accessibility. Met: `DashboardSidebarOverlay`, `DashboardContentLayout`, done-check leg 5.
- [x] CHK-007 Wide mode keeps today's behaviour and the remembered collapse choice survives a compact round trip untouched. Met: `ResponsiveSidebarTests`, done-check leg 3.
- [x] CHK-008 Dismissal is the reusable `MuesliOverlayDismissLayer` with `outsideClick` and `escape` triggers and a protected frame, used behind the overlay and not inside the sidebar. Met: `OverlayDismissLayerTests`, done-check leg 3.
- [x] CHK-009 Motion is the theme navigation slide and fade, removed under Reduce Motion. Met: `DashboardSidebarOverlay`, done-check leg 5.
- [x] CHK-010 Sidebar, Sidebar overlay and Overlay dismiss layer are registered in `components.json` with tiers and enum axes, with five-heading README entries naming their references, HTML specimens and the mapping ledger row. Met: `DesignSystemManifestTests`, done-check leg 7.

## Tests, docs and verification

- [x] CHK-011 `ResponsiveSidebarTests` and `OverlayDismissLayerTests` exist and are registered in `TEST_FILTERS`. Met: done-check leg 4.
- [x] CHK-012 The catalog entry, sidebar entry, root catalog, fork table, features row, playbook MUE-281, root playbook, changelog section, architecture paragraph and app target README are aligned and anchors refreshed. Met: checkers output, done-check leg 8.
- [x] CHK-013 Checkers keep their baselines: catalog one known `agent-terminal` finding, playbook 281 and 0, convention 0, README images PASS. Met: done-check leg 8.
- [x] CHK-014 Reference renders at 600 points for the rail and the open overlay are added, changed screens are re-taken and `check_set.py` passes with plain `python3`. Met: done-check leg 9.
- [x] CHK-015 Build prints its `ok` line, both gate runs pass at or above 2928 tests and the spec validator reports `RESULT: PASSED`. Met: done-check legs 2 and 3, validator output.
- [ ] CHK-016 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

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
- [x] CHK-111 [P1] Theme roles and component metrics only in the new and changed code, no raw colour
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton`, `.popover` choice list or `DatePicker`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] New suites in `TEST_FILTERS` pass
- [x] CHK-121 [P0] `UIPolishConventionTests`, `DesignSystemManifestTests` and `DesignTokenExportTests` pass
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 2928 tests
- [x] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set
- [x] CHK-124 [P0] `SidebarToggleShortcutTests` passes and is in `TEST_FILTERS`
- [x] CHK-125 [P1] The Shortcuts table names the sidebar row Show or hide sidebar in both states (`shortcutsTableRowIsStable`)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [x] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:documentation -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML and mapping aligned
- [x] CHK-143 [P0] Each component entry and specimen links its open-source reference and names Control-Command-S where it applies
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:documentation -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live in `app/muesli-native/sources/muesli-native-app/`
- [x] CHK-151 [P1] Packet docs, scripts, scratch logs and research live in the packet folder
<!-- /ANCHOR:file-org -->

---

## Verification Summary

- All automated checks pass. The only open items are the operator's manual and VoiceOver rows in `scratch/manual.md`.
