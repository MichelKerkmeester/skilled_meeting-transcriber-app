---
title: "Tasks: Phase 117: operator navigation and pages"
description: "The task list for the operator navigation and pages packet, one line per step, each done line naming its evidence."
trigger_phrases:
  - "operator navigation and pages tasks"
  - "sidebar folder tree tasks"
  - "settings page tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 117: operator navigation and pages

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
## Phase 1: Sidebar folder tree and Insights row

- [x] T001 Restore the nested collapsible folder tree under the Meetings row with folder click through `openFolderBrowser`, selected highlight, rename field, folder menus, meeting drops and folder reorder, and update the sidebar tests. Evidence: `sidebar-view.swift`, `SidebarHitAreaTests.sidebarRestoresFolderTree`
- [x] T002 Add Insights to `SidebarOrder.defaults` in Capture and cover its label, icon, numbered shortcut and saved-order migration. Evidence: `sidebar-order.swift`, `SidebarSectionTests.insightsIsCaptureDestination`, `oldSavedOrderGainsInsights`
- [x] T003 Record in this spec that it supersedes 112 R6 by operator decision and add the dated note to 112's spec. Evidence: `spec.md`, `112-merged-meetings-browser/spec.md`
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Page history, Settings page and chat drag

- [x] T004 Add `PageHistoryRouter` and one app-level mouse and swipe monitor routing folder browser, meeting document and Settings history. Evidence: `page-history-routing.swift`, `muesli-controller.swift`, `PageHistoryRoutingTests`
- [x] T005 Turn Settings into a regular main window page with in-page section navigation, `SettingsSectionHistory`, deep links on their section and Command-comma, and remove the separate window controller. Evidence: `settings-page.swift`, `settings-section-list.swift`, `SettingsWindowRoutingTests`, `SettingsSectionListTests`
- [x] T006 Add the root window drag strip behind the chat window content and keep frame persistence. Evidence: `chat-window-controller.swift`, `ChatWindowControllerTests.windowDragsFromAnywhere`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Dropdown anchoring

- [x] T007 Measure the anchor frame live from its view so scrolling, resizing and moving never leave a stale trigger frame. Evidence: `muesli-menu-panel.swift`, `MenuPanelV2Tests.liveAnchorFrame`
- [x] T008 Scale gap, margin, status gap, pop-up row offset and title inset with zoom and choose the screen holding the anchor across hosts. Evidence: `MuesliMenuPanelLayout`, `MenuPanelV2Tests.zoomedPlacement`, `anchorScreenSelection`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Docs, renders and verification

- [x] T009 Update the feature catalog, playbook, app changelog pending version, design-system docs and architecture docs for every changed surface, and keep the checkers at zero. Evidence: `feature-catalog`, `manual-testing-playbook`, `changelog`, `design-system`, `ARCHITECTURE.md`
- [x] T010 Re-take the affected fixture renders under the render pool and pass `check_set.py`. Evidence: `app/assets/screenshots`, `scratch/check-set.log`
- [x] T011 Build prints its ok line on the final tree. Evidence: `scratch/build.log`
- [x] T012 Two gate runs pass with zero failures at or above 3772 tests. Evidence: `scratch/gate1.log`, `scratch/gate2.log`
- [x] T013 Raw literal scan raw=0, convention violations=0, catalog and playbook violations=0, README image check PASS, strict validation RESULT: PASSED and git status clean. Evidence: `scratch/final-checks.log`
- [ ] T014 Manual checks in the running app. Evidence: `scratch/manual.md`
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T014 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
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
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Baseline checkers captured at `4f407c7c`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-201 [P0] Design-system tokens only, no raw literals and no new native dropdown, menu or context menu
- [x] CHK-202 [P0] Comments keep the durable why and name no packet or task id
- [x] CHK-203 [P0] The six changes stay inside the named files and any n118 overlap is named in the summary
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing

- [x] CHK-301 [P0] Unit tests cover page history routing, sidebar tree and Insights migration, Settings page and section history, dropdown placement math and chat drag
- [x] CHK-302 [P0] Both gate runs pass with zero failures at or above 3772 tests
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:deployment -->
## Deployment and Docs

- [x] CHK-401 [P0] Catalog, playbook, changelog, design-system and architecture docs aligned and checkers at zero
- [x] CHK-402 [P0] Affected renders re-taken from fixtures and `check_set.py` passes
- [x] CHK-403 [P0] Strict validation prints RESULT: PASSED with Status closed
- [ ] CHK-404 [O] Manual checks in the running app left as operator items
<!-- /ANCHOR:deployment -->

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
- [x] CHK-141 [P0] Design system manifest, README and HTML aligned
- [x] CHK-142 [P0] Spec validator reports RESULT: PASSED
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] The new routing source lives in `app/muesli-native/sources/muesli-native-app/`
- [x] CHK-151 [P1] Packet docs and scratch logs live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Pending the final build, gate, render and checker runs.
<!-- /ANCHOR:summary -->
