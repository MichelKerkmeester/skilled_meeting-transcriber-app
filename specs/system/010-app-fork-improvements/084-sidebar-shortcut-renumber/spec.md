---
title: "Feature Specification: Phase 84: sidebar-shortcut-renumber"
description: "The sidebar keys Command-1 to Command-9 were fixed per destination, so a row moved in the reorderable sidebar kept its old number and the numbers stopped running from the top. They now count the rows from the top in the saved order, and the View menu renumbers when a drag saves a new order."
trigger_phrases:
  - "sidebar shortcut renumber"
  - "phase 84 sidebar shortcut renumber"
  - "sidebar command number follows position"
  - "view menu keys follow sidebar order"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 84: sidebar-shortcut-renumber

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, an operator bug report from the installed app |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual check in the running app deferred to the operator |
| **Created** | 2026-12-16 |
| **Branch** | `main` of the fork, no feature branch |
| **Parent Spec** | ../spec.md |
| **Phase** | 84 of 84 |
| **Predecessor** | 083-meeting-templates-page |
| **Successor** | None |
| **Handoff Criteria** | The sidebar suites pass, the gate passes twice, the build prints `ok`, the installed app shows the new numbers and this packet validates with `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 84** of the app fork improvements specification. It sits outside the Wednesday queue order as an operator bug fix.

**Scope Boundary**: the sidebar's View menu keys, their hover hints and tooltips, the View menu items, their tests and the docs that list the keys. It changes no row order, drag behavior, section or other shortcut.

**Dependencies**:
- The reorderable sidebar and its saved order (`SidebarOrder`, preference key `dashboard.sidebar.order.v1`).

**Deliverables**:
- Position-based keys in `sidebar-order.swift`, a View menu that renumbers in `app-delegate.swift`, updated tests, catalog, playbook, design-system note and changelog.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Operator, 2026-12-16 (verbatim): "numbered shortcuts dont make sense. Should be dynamically renumbered based on position in left nav side bar", then "moving a item changes number of shortcut". `SidebarShortcuts.destinations` was a fixed table, so People showed Command-6 wherever it sat and the hints read out of order once the operator reordered rows.

### Purpose
The number on each sidebar row is its position from the top, and it moves with the row.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
sidebar-order.swift before the change:
    (.dictations, "1"), (.meetings, "2"), (.timeTurner, "4"), (.vidshots, "5"),
    (.people, "6"), (.meetingChat, "7"), (.dictionary, "8"), (.models, "9")
Default display order: Meetings, People, Dictionary, Time Turner, Dictations, Vidshots,
then Chat, Models, Shortcuts. The operator's screenshot showed People with Command-6
as the second row.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Derive Command-1 to Command-9 from the saved order: Library rows, then Capture rows, then Chat, Models and Shortcuts.
- Rebuild the View menu destination items in sidebar order whenever the saved order changes.
- Pass the saved order to the hover hint and the tooltips of the full sidebar and the collapsed rail.
- Update the tests, catalog, playbook, design-system note and pending app changelog.

### Out of Scope
- Settings and About keys: Settings keeps Command-comma and About keeps none, as the operator confirmed on 2026-12-16.
- Screenshot re-renders: the hint shows only under the pointer and no reference screenshot holds a hover state.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-order.swift` | Modify | Keys from the saved order |
| `muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-view.swift` | Modify | Pass the saved order to hints and tooltips |
| `muesli-app/native/muesli-native/sources/muesli-native-app/app-delegate.swift` | Modify | Rebuild View menu items on an order change |
| `muesli-app/native/muesli-native/tests/muesli-tests/sidebar-layout-tests.swift` | Modify | Position and renumber tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/meetings-activity-tests.swift` | Modify | Command-3 now opens the third row only |
| `muesli-app/native/muesli-native/tests/muesli-tests/zoom-menu-tests.swift`, `standard-menu-shortcut-tests.swift` | Modify | Dictations and Meetings keys follow the saved order |
| `muesli-app/feature-catalog/`, `muesli-app/manual-testing-playbook/`, `muesli-app/design-system/README.md`, `muesli-app/changelog/v0.8.6-fork.1.md` | Modify | Describe the new numbering |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The keys count the rows from the top of the saved order | `SidebarShortcutTests` "Command-1 to Command-9 count the rows from the top" passes |
| REQ-002 | Moving a row moves its number and the View menu follows | `SidebarShortcutTests` "Moving a row moves its number" passes and the installed app shows it |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | No key is bound twice, Command-3 included | The Timeline redirect test finds exactly one Command-3 item |
| REQ-004 | The docs name the new numbering | `rg -n 'Command-6 selects' muesli-app` returns nothing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: In the installed app, dragging Dictionary to the top makes its hover hint read Command-1 and Command-1 opens it.
- **SC-002**: The fork gate passes twice and `fork.sh build` prints `ok`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `UserDefaults.didChangeNotification` reaches the delegate | Without it the menu keeps stale keys | The handler compares the saved order with the one the menu was built from and rebuilds only on a change. A test drives the rebuild |
| Risk | Users who learned the fixed keys find them moved | Low | The hover hint and the View menu always show the current key |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None. The operator chose numbering the top nine rows on 2026-12-16.
<!-- /ANCHOR:questions -->

---
