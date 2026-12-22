---
title: "Implementation Plan: Phase 109: responsive sidebar overlay"
description: "How the responsive sidebar lands: research and decision, the presentation model and breakpoint, the layout and overlay, the reusable dismiss layer, the sidebar surface and callbacks, the tests, the design system and product docs, re-taken renders, build, two gates and done-check."
trigger_phrases:
  - "responsive sidebar plan"
  - "sidebar overlay plan"
  - "compact sidebar plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 109: responsive sidebar overlay

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `~/transcriber-recovery/q061-work/bin/gate.sh` |
| **Clone** | `~/transcriber-recovery/land/q109/src`, branch `q109` from the q094b head `53f49548` |

### Overview

`dashboard-sidebar-presentation.swift` holds the one responsive sidebar model and its enums. `dashboard-root-view.swift` holds the breakpoint and width maths and the presentation-driven `DashboardContentLayout`. `dashboard-sidebar-overlay.swift` holds the compact overlay, its metrics and its accessibility region. `overlay-dismiss-layer.swift` holds the reusable outside-interaction dismiss layer. `sidebar-view.swift` gains the surface colour, toggle focus binding and destination callback. Tests live in `responsive-sidebar-tests.swift`, and the design system, catalog, playbook, changelog, architecture and renders are aligned before the build, the two gate runs and the done-check.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] q094b passed its gates at `53f49548`, per `~/transcriber-recovery/builds/q094b-summary.md`
- [x] 107 research files read as the starting point
- [x] shadcn/ui Sidebar, Untitled UI sidebar navigation, React Aria overlays and Radix DismissableLayer read before writing code

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

```text
DashboardSidebarPresentation (dashboard-sidebar-presentation.swift)
  mode: regular | compact
  isWideCollapsed (remembered regular choice) | isOverlayOpen (compact overlay)
  style: inline | rail | overlay
  toggle(), update(isCompact:), openOverlay(), closeOverlay(),
  outsideInteraction(), escapePressed(), destinationChosen()
        |
DashboardContentLayout (dashboard-root-view.swift)
  regular: inline 196 column or 68 rail beside the detail
  compact: 68 rail beside the detail plus DashboardSidebarOverlay above the detail
        |
DashboardSidebarOverlay (dashboard-sidebar-overlay.swift)
  scrim + raised 196 panel + trailing edge + top highlight + floating shadow
  slide + fade with TranscriberMotion.navigation, nil under Reduce Motion
  labelled modal Sidebar accessibility region
        |
TranscriberOverlayDismissLayer (overlay-dismiss-layer.swift)
  outsideClick: protected frame geometry, consumes outside mouse-down
  escape: local key monitor for the host window with no attached sheet
        |
SidebarView (sidebar-view.swift)
  expanded or collapsed content, surface colour, toggle focus, destination callback
```

The model is the one source of truth. The layout, the overlay and the sidebar read it and call its transitions. The dismiss layer is independent of the sidebar and reusable by later overlays.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Research the four requested references and write `research/research.md` and `decision.md`.
2. Add the presentation model, the breakpoint and width maths, and the detail width maths.
3. Add the reusable dismiss layer and the compact overlay view with its surface, shadow, scrim, motion and accessibility region.
4. Rewrite `DashboardContentLayout` to read the presentation, lay out the inline column or the rail plus overlay, hide the detail from interaction and accessibility while the overlay is open, and move focus in and back to the rail toggle.
5. Update `SidebarView` with the surface colour, toggle focus binding and destination callback, and wire `DashboardRootView`.
6. Add the two Swift Testing suites, register them in `TEST_FILTERS`, and update the existing `WindowAppearanceTests` harnesses.
7. Register Sidebar, Sidebar overlay and Overlay dismiss layer in the design system with README entries, HTML specimens and the ledger row.
8. Align the feature catalog, sidebar entry, root catalog, fork table, features row, playbook MUE-281, root playbook, changelog, ARCHITECTURE and app target README, and refresh catalog anchors.
9. Add the two 600 point reference renders, run the build and two gates, re-take the full render set, update the indexes and contact sheet, and pass `check_set.py`.
10. Write the packet closure docs, run the spec validator and `scripts/done-check.sh`, and leave only the manual and VoiceOver rows for the operator.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `ResponsiveSidebarTests`: breakpoint maths at 100 and 200 percent, the model following the window width, compact start state with both wide choices, opening the overlay, opening ignored in regular mode, each close path (outside interaction, collapse button, Escape, destination, leaving compact), wide memory across a compact round trip, overlay never changing the wide choice, and the detail width unchanged while the overlay is open.
- `OverlayDismissLayerTests`: protected frame geometry and the trigger cases.
- `WindowAppearanceTests`: existing leading edge, top edge, detail identity, sidebar toggle and compact quick notes coverage updated to the presentation-driven layout.
- `DesignSystemManifestTests`: manifest parity and unlisted view checks for the three new components, in report mode as before.
- `UIPolishConventionTests` and `DesignTokenExportTests`: unchanged theme roles and no raw state hues.
- `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py`: keep their baselines.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

q094b head `53f49548` on top of q095, which includes q087, the 095 Phosphor icons, 107 component manifest, design token export, 091 to 093 chat and settings changes, 088 to 089 inline table parts and the 094 custom menus everywhere. No external library is added. The shadcn/ui, Untitled UI, React Aria and Radix Primitives copies are reference documents in the gitignored 107 context folder and are not embedded in the app.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed. Drop branch `q109` or revert its commits to return to `53f49548`. No data migration runs and no stored setting changes shape. Reverting restores the single width-independent inline sidebar toggle.
<!-- /ANCHOR:rollback -->
