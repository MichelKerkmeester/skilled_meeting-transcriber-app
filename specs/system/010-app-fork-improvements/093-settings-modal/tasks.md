---
title: "Tasks: Phase 93: settings-modal"
description: "The task list for the Settings window, each done line naming its evidence."
trigger_phrases:
  - "settings window tasks"
  - "phase 93 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 93: settings-modal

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
## Phase 1: Baseline

- [x] T001 092 passed its gates: 2998 tests in 260 suites twice, per `~/transcriber-recovery/builds/q092-summary.md`. The clone starts from its head `418aa70b`
- [x] T002 Checker baseline at `418aa70b`: catalog 277 entries with the one known agent-terminal finding, playbook 277 and 0, convention 0, README images PASS
- [x] T003 The c107 reference read for 093: give the tabs a toolbar type with the tabs keyboard and write the Escape layering once. Untitled UI's Tabs read in the local library copy
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Shared part and design system

- [x] T004 `TranscriberToolbarTabs`, `TranscriberToolbarTabButton`, `TranscriberToolbarTab` with count and dot badges, and `TranscriberToolbarTabsKeys` in `toolbar-tabs.swift`
- [x] T005 Design system README section "Settings window and toolbar tabs", the HTML Settings Window and Toolbar Tabs entry and a mapping row, with Untitled UI, React Aria and Radix named
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Window and route

- [x] T006 `settings-window.swift`: `SettingsTab`, `SettingsWindowStore`, `SettingsWindowMetrics`, `SettingsWindowEscape`, `SettingsWindowTitle`, `SettingsWindowSearch`, `SettingsWindowContent`, `SettingsWindowResults`, `SettingsPanelWindow` and `SettingsWindowController`
- [x] T007 `SettingsDestination` gains Shortcuts and About, `SettingsSearchIndex.open` selects the tab and asks the window to come forward, `SettingsPageLayout` drops the section list and its native menu
- [x] T008 `TranscriberController.openSettings`, `openSettings(movedPage:)` and `presentSettingsWindow`, with `openHistoryWindow(tab:)`, `presentHistoryWindow(tab:)`, `openSidebarDestination`, the tour and the permission flows redirected
- [x] T009 `AppState.selectedSettingsTab`, `settingsOpenedFrom` and `settingsWindowPresenter`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Callers, sidebar and inspection

- [x] T010 Chat's provider link, the meeting page, People, Time Turner, iCloud, App formatting and the menu bar's Time Turner item call `openSettings` with their pane and heading
- [x] T011 The sidebar keeps Chat and Terminal under App and one Settings row pinned at the foot with the merged badge, in the column and the rail. `SidebarOrder.footer` is Chat and Settings
- [x] T012 `UIWindowSelector.settings`, `--window settings` in the CLI help, and `ui navigate` through the redirected route
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Tests, renders and docs

- [x] T013 Four new suites with 17 tests in `TEST_FILTERS`, and the sidebar, settings, permission and inspection tests updated
- [x] T014 Settings, Models, Shortcuts and About renders drawn in the window, new `26e-settings-window-zoom`, `23e-sidebar-settings-update` and `23f-settings-window-about-update`, the full set at the code commit, `check_set.py` passes. Evidence: 202 pictures drawn at `ce00c42d` in `scratch/render.log`, committed as `378ffc22`, `check_set.py` PASS with 202 linked and none blank
- [x] T015 Catalog `app-shell/settings-window.md` rewritten, sidebar, About, Shortcuts, Models, updates, app menus and CLI entries, root catalog, playbook MUE-209, changelog section, architecture, README, user guide, `features.tsv`
- [x] T016 Catalog anchors moved after the line shifts, checkers at baseline. Evidence: 100 anchors moved, catalog 277 entries and 1020 anchors with the one known finding, playbook 277 and 0, convention 0, README images PASS
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T017 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log` at `378ffc22`, build exit 0
- [x] T018 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`, 3012 tests in 264 suites each, gate exit 0
- [x] T019 `scripts/done-check.sh` fails only on the manual and VoiceOver rows. Evidence: legs 0 to 12 OK, five FAILs, all in `scratch/manual.md`
- [O] T020 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T020 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A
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
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A approved in `decision.md`
- [x] CHK-103 [P1] 092 gate results read and the checker baseline captured at `418aa70b`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu`, checked by `customControlsOnly`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `SettingsWindowTabsTests`, `SettingsWindowRoutingTests`, `SettingsWindowSearchTests` and `TranscriberToolbarTabsKeysTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests. Evidence: 3012 tests in 264 suites twice
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The renders use the invented fixture
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research/research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md, README, user guide and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline. Evidence: 1020 anchors, one known finding as at the base
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 7 | 5/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
