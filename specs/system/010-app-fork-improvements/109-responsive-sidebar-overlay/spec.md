---
title: "Feature Specification: Phase 109: responsive sidebar overlay"
description: "A responsive sidebar for narrow dashboard windows: below a compact breakpoint the sidebar starts as the 68 point icon rail and opens the full 196 point sidebar as a dismissable overlay above the detail, with a raised theme surface, shadow, scrim, slide and fade motion, focus movement and restore, one presentation model, a reusable overlay dismiss layer, design-system registration and entries, aligned catalog, playbook, changelog and architecture docs, tests and re-taken renders."
trigger_phrases:
  - "responsive sidebar"
  - "sidebar overlay"
  - "compact sidebar"
  - "sidebar rail"
  - "overlay dismiss layer"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 109: responsive sidebar overlay

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request for a collapsed-by-default responsive sidebar that opens over the detail |
| **Status** | Built on branch `q109`, refined on branch `r109` and refined again on branch `o109` in the clone `~/muesli-recovery/land/o109/src`, not pushed and not installed |
| **Created** | 2026-12-18 |
| **Branch** | `q109`, started from the q094b head `53f49548` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `research/research.md`, `decision.md` and the 107 component library reference |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked, verbatim (2026-12-17):

> "When it really becomes narrow the left navigation sidebar should be collpased by default, than when you open it it opens expanded but overlaid on higher z index and close : collapses again once ou touch something outside of side nav or click collpase button, this will help respnsive design ok small widths. Also make sure this whole thing was designed based or inspired or whilst referencing from those opensource libraries and has proper component setup and architecture"

### Problem Statement

The dashboard sidebar toggled one inline column between 196 points and the 68 point rail at every window width. Below the width where a full column would crowd the detail, it still took 196 points beside the page, and no compact mode or overlay existed. The app had one presentation flag (`isCollapsed`) with no mode, no overlay state and no reusable dismissal layer for overlays inside the window.

### Purpose

Below a compact breakpoint of 760 points at actual size, compared in unzoomed points through `rem(760)`, the sidebar starts as the 68 point icon rail whatever the wide-mode collapse choice is. Opening it shows the full 196 point sidebar as an overlay above the detail on a raised theme surface with a theme shadow and scrim, leaving the detail width unchanged. The overlay closes on an outside click or tap, the collapse button, Escape, a chosen destination and the window growing past the breakpoint. Focus moves into the overlay on open and returns to the rail button on close. One presentation model owns the mode, the remembered wide choice and the overlay state. Dismissal is one reusable layer. The shared components are registered in the design system with five-heading README entries naming shadcn/ui Sidebar, Untitled UI sidebar navigation, React Aria overlays and Radix Primitives DismissableLayer.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the q094b head 53f49548
$ git show 53f49548:app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift | rg -n 'isCollapsed' | head -4
74:    var isCollapsed = false
77:        isCollapsed.toggle()
270:            isCollapsed: sidebarPresentation.isCollapsed,
288:                sidebarWidth: sidebarPresentation.isCollapsed ? rem(68) : rem(DashboardWindowLayout.sidebarWidth)

# At the q109 head
$ rg -n 'usesCompactSidebar|sidebarOverlayBreakpoint|detailWidth' app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift | head -4
26:    static let sidebarOverlayBreakpoint: CGFloat = 760
42:    static func usesCompactSidebar(width: CGFloat) -> Bool {
43:        usesCompactSidebar(width: width, factor: MuesliTheme.zoom.factor)
48:    static func usesCompactSidebar(width: CGFloat, factor: CGFloat) -> Bool {
```

Before the change the sidebar was one inline column of 196 or 68 points at every width. After the change the compact mode adds the rail default and the overlay presentation at the same 196 and 68 point widths.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- `research/research.md` and `decision.md` first, grounded in shadcn/ui Sidebar, Untitled UI sidebar navigation, React Aria overlay behaviour and Radix Primitives DismissableLayer, with the 107 tiered hybrid as the architecture base.
- `DashboardSidebarPresentation` owning the regular or compact mode, the remembered regular collapse choice and the compact overlay open state, with the style (`inline`, `rail`, `overlay`), overlay state (`closed`, `open`), mode and focus target enums.
- The responsive breakpoint, inline width and detail width maths in `DashboardWindowLayout`, compared in unzoomed points through `rem(760)`.
- `DashboardContentLayout` reading the model and laying out the inline column or the rail plus the overlay above the detail.
- `DashboardSidebarOverlay` with the theme scrim, raised panel, trailing edge, shadow, slide and fade motion, Reduce Motion handling, labelled modal region and VoiceOver focus movement.
- `MuesliOverlayDismissLayer` as the reusable outside-interaction dismiss layer with `outsideClick` and `escape` triggers, protected frame geometry, inactive hit-test pass-through and host window Escape handling.
- `SidebarView` surface, toggle focus binding and destination callback updates.
- Design-system registration of Sidebar, Sidebar overlay and Overlay dismiss layer in `components.json`, five-heading README entries naming the references, HTML specimens and the ledger row in `styles/mapping.md`.
- Docs: catalog entry `app-shell/sidebar-overlay.md`, updated `app-shell/sidebar.md`, root catalog section and fork table row, `app/fork/features.tsv` row, playbook MUE-281 and the updated root playbook, the pending changelog section, `ARCHITECTURE.md`, the app target README and refreshed catalog anchors.
- Tests: `ResponsiveSidebarTests` and `OverlayDismissLayerTests` in `TEST_FILTERS`, plus updated `WindowAppearanceTests` and screenshot render tests.
- The operator's added sidebar shortcut (2026-12-18): Control-Command-S through one `DashboardSidebarCommand`, shown in the View menu's Show Sidebar or Hide Sidebar item, the rail and overlay toggle tooltips and the last row of each dashboard page's Command-K panel, with the window controller owning the one sidebar model.
- Refinement: the toggle reads Hide sidebar or Show sidebar like the menu, the wide column toggle uses the theme motion token and Reduce Motion, a sidebar hidden by compact quick notes cannot be toggled, a text input composing or editing inside the overlay takes Escape first, a sidebar folder rename cancels on Escape, and the design-system entries and specimens link their references.
- Reference renders at 600 points wide for the compact rail and the open overlay, and re-taken renders for the screens whose sidebar changed at the existing widths, checked with `check_set.py` under plain `python3`.

### Out of Scope

- Pushing, installing or driving the installed app.
- Persistence of the wide collapse choice across launches.
- Converting other overlays to the dismiss layer in this packet.
- Changes to `usesCompactQuickNotes`, the top edge rule, folder drag and drop, sidebar reordering or the file and folder picker work of other packets.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/dashboard-sidebar-presentation.swift` | New presentation model and its style, overlay state, mode and focus target enums |
| `app/muesli-native/sources/muesli-native-app/dashboard-sidebar-overlay.swift` | New compact overlay view and metrics |
| `app/muesli-native/sources/muesli-native-app/muesli-overlay-dismiss-layer.swift` | New reusable overlay dismiss layer, trigger and geometry |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Breakpoint, width and detail width maths, presentation-driven layout and overlay slot |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift` | Surface colour, toggle focus binding and destination callback |
| `app/muesli-native/tests/muesli-tests/responsive-sidebar-tests.swift` | New `ResponsiveSidebarTests` and `OverlayDismissLayerTests` |
| `app/muesli-native/tests/muesli-tests/window-appearance-tests.swift` | Presentation-driven layout harnesses and updated sidebar width steps |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Sidebar fixture state and the two 600 point compact renders |
| `scripts/fork.sh` | Two new suites in `TEST_FILTERS` |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `styles/mapping.md` | Components registered, entries, Responsive sidebar subsection, specimens and ledger row |
| `app/feature-catalog/app-shell/sidebar-overlay.md`, `sidebar.md`, `feature-catalog.md`, `app/fork/features.tsv` | New feature entry, updated sidebar entry, root catalog and fork table row, refreshed anchors |
| `app/manual-testing-playbook/app-shell/sidebar-overlay.md`, `manual-testing-playbook.md`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` | Playbook MUE-281, root playbook entry, changelog section and architecture paragraph |
| `app/muesli-native/sources/muesli-native-app/README.md` | New files in the target tree and key files table |
| `app/assets/screenshots/` | Re-taken reference renders, indexes and contact sheet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Research first: `research/research.md` records the anatomy, states, dismissal rules, focus and keyboard behaviour and state split of shadcn/ui Sidebar, Untitled UI sidebar navigation, React Aria overlays and Radix DismissableLayer. `decision.md` picks the SwiftUI shape and names the reference for each rule |
| REQ-002 | Below the compact breakpoint (detail under 560 points with the full sidebar beside it, a 760 point window at actual size, compared in unzoomed points with `rem`) the sidebar starts as the 68 point rail whatever the wide-mode setting is |
| REQ-003 | In compact mode opening the sidebar shows the full 196 point sidebar as an overlay above the detail in a higher z order with a raised theme surface, theme shadow and theme scrim. The detail keeps its width and does not reflow |
| REQ-004 | The overlay closes on an outside click or tap, the collapse button, Escape, choosing a destination in it and the window growing past the breakpoint |
| REQ-005 | Focus moves into the overlay on open and returns to the rail button on close. VoiceOver reads it as a navigation region and the scrim is not a VoiceOver stop |
| REQ-006 | Wide mode keeps today's behaviour. The remembered regular collapse choice returns after a compact round trip and opening or closing the overlay never changes it |
| REQ-007 | One presentation model owns the compact or regular mode, the wide-mode collapse choice and the overlay open state. `DashboardContentLayout` reads it. Dismissal is one reusable outside-interaction dismiss layer, not code in the sidebar |
| REQ-008 | Sidebar, Sidebar overlay and Overlay dismiss layer are registered in `components.json` with tiers and enum axes, have five-heading README entries naming their references, and have HTML specimens |
| REQ-009 | Motion is a short slide and fade from the theme motion tokens, removed under Reduce Motion |
| REQ-010 | Swift Testing covers breakpoint maths at two zoom factors, the compact start state, overlay open and each close path as model transitions, wide memory across a compact round trip and detail width unchanged while the overlay is open. The suites are in `TEST_FILTERS` |
| REQ-011 | Reference renders are added at 600 points for the rail and the open overlay, every screen whose sidebar changed is re-taken, the 520 point Dictionary render shows the rail, and the full set passes `check_set.py` with plain `python3` |
| REQ-012 | Feature catalog entry, sidebar entry, root catalog, fork table, features row, playbook scenario for each close path, root playbook, pending changelog section, ARCHITECTURE and app target README are aligned, and the catalog, playbook, convention and README image checkers keep their baselines |
| REQ-014 | Control-Command-S toggles the wide inline sidebar between expanded and the rail and opens and closes the compact overlay. One shortcut constant feeds the View menu Show Sidebar or Hide Sidebar item with its key equivalent, the toggle and overlay collapse button tooltips and a Command-K panel row with its key cap. The Shortcuts table lists it once as Show or hide sidebar, a name that does not change with the menu title. Tests cover the constant, the menu item and the toggle in both modes, and the catalog, playbook and design-system Sidebar entry name the key |
| REQ-015 | Every component this packet adds or changes names its open-source reference with a link in its design-system README entry and HTML specimen, and says which anatomy, state, keyboard and accessibility rules came from it |
| REQ-013 | The build prints its `ok` line, two gate runs pass with zero failures at or above 2928 tests, the spec validator prints `RESULT: PASSED`, and `scripts/done-check.sh` fails only on the manual and VoiceOver rows |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- The compact sidebar starts as the rail below 760 unzoomed points and opens the full sidebar as an overlay above the detail without moving the detail.
- Every close path returns the rail, and the remembered wide collapse choice survives a compact round trip untouched.
- The three shared components are registered, documented with linked references and shown in the design system HTML.
- Control-Command-S toggles the sidebar in both modes and is shown in the View menu, the toggle tooltips and the Command-K panel.
- The checkers keep their baselines, the renders are re-taken and checked, the build prints `ok`, both gates pass and `done-check.sh` fails only on the operator's manual and VoiceOver rows.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| A zoomed window breaks the breakpoint | `usesCompactSidebar(width:factor:)` multiplies the 760 point threshold by the zoom factor and `ResponsiveSidebarTests` checks 100 and 200 percent |
| Opening the overlay reflows the detail | Both `rail` and `overlay` styles resolve to the 68 point inline width and `detailWidth` is tested equal for both |
| The overlay leaks input or focus when closed | `MuesliOverlayDismissLayer` returns nil from hit testing and installs no key monitor while inactive, and the overlay view draws nothing when closed |
| Escape steals keys from a sheet or another window | The dismiss layer's monitor requires the event window to be its host window with no attached sheet |
| The wide collapse choice is overwritten by compact transitions | `isWideCollapsed` is private(set) and written only by `toggle()` in regular mode, with tests over every close path |
| The shortcut toggles a sidebar the person cannot see | The View menu item acts only while the dashboard is the key window with no sheet, and a sidebar hidden by compact quick notes reports `canToggle` false, so the item is disabled and the panel row absent |
| Escape closes the overlay while a field inside it is being edited | The dismiss layer lets a composing input or a field editor inside the protected frame take Escape first, and the folder rename cancels on Escape |
| Source line changes break catalog anchors | The catalog anchor checker is rerun and every stale anchor is refreshed |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The design is `decision.md`. The model follows shadcn/ui's `useSidebar` split of state from parts. The rail and mobile drawer anatomy follows Untitled UI's sidebar navigation. The overlay behaviour follows React Aria's `useModalOverlay` and `FocusScope` and Radix Primitives' DismissableLayer. The tiered hybrid follows the 107 architecture analysis: a pure tested model and thin SwiftUI views, with components registered in `components.json`.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

1. The clone started from the q094b head `53f49548`, the newest passing clone in the named order, per `~/muesli-recovery/builds/q094b-summary.md`. Default, pending operator.
2. The compact breakpoint is 760 points at actual size, the round number just over 560 + 196 + 1. Compact when the window content width is under `rem(760)`. Default, pending operator.
3. The scrim strength is `MuesliTheme.opacityStrong` (0.60). Default, pending operator.
4. Choosing a destination in the compact overlay closes it before the destination opens. Default, pending operator.
5. The wide collapse choice is remembered for the window session only and not persisted across launches, matching today's behaviour. Default, pending operator.
6. The overlay panel uses the floating shadow values (black at `opacityHeavy` 0.80, radius 25, y 18), a one point `listBorder` trailing edge and no rounded corners. Default, pending operator.
7. Keyboard focus on open lands on the overlay's collapse button and VoiceOver focus lands on the labelled Sidebar region. Default, pending operator.

On 2026-12-18 the operator accepted defaults 2 to 7 and added the Control-Command-S shortcut. The refinement on branch `r109` takes four defaults of its own, recorded in `decision.md` section 6, each pending operator.
<!-- /ANCHOR:questions -->
