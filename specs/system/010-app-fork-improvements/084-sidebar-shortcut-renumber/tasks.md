---
title: "Tasks: Phase 84: sidebar-shortcut-renumber"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "sidebar shortcut renumber tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 84: sidebar-shortcut-renumber

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`S` is `muesli-app/native/muesli-native/sources/muesli-native-app/`. `T` is `muesli-app/native/muesli-native/tests/muesli-tests/`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Find every reader of the fixed key table (`S/sidebar-order.swift`, `S/sidebar-view.swift`, `S/app-delegate.swift`, `T/`). Verify: `rg -n 'SidebarShortcuts' S T` lists only those files.
- [x] T002 Confirm the key set with the operator. Verify: the operator chose numbering the top nine rows on 2026-12-16.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Derive the keys from the saved order (`S/sidebar-order.swift`). Verify: `destinations(in: "")` returns nine rows keyed 1 to 9.
- [x] T004 Pass the saved order to hints and tooltips (`S/sidebar-view.swift`). Verify: the build compiles.
- [x] T005 Rebuild the View menu items on an order change (`S/app-delegate.swift`). Verify: the renumber test reads Dictionary on key 1 after a move.
- [x] T006 Update the tests (`T/sidebar-layout-tests.swift`, `T/meetings-activity-tests.swift`). Verify: 11 tests in 3 suites pass.
- [x] T007 Update the catalog, playbook, design-system note and changelog (`muesli-app/`). Verify: `rg -n 'Command-6 selects' muesli-app` prints nothing.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Build the app (`scripts/fork.sh build`). Verify: the last line reads `ok`.
- [x] T009 Run the gate twice (`059-ui-ux-improvement-loop/scripts/gate.sh`). Verify: both logs end `gate exit=0`. Run 5 passed; run 6 passed after `--rerun` of the dictionary relay flake.
- [x] T010 Install hidden and check in the app. Verify: dragging Dictionary to the top shows Command-1 on its hover hint. Installed hidden 2026-12-16 19:07 local after meeting 190 ended: codesign passed, the installed binary matches the staged build, `muesli-cli` answers. The drag check is the operator's. Operator item: the drag check in the installed app stays unticked in the scratch record and is listed in `implementation-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` Evidence: T001 to T010 are checked, with the install and drag check recorded in T010 and the drag check left as an operator item in `implementation-summary.md`
- [x] No `[B]` blocked tasks remaining Evidence: no task in this file carries `[B]`
- [ ] Manual verification passed. Operator item: the drag check in the running app stays unticked in the scratch record and is listed in `implementation-summary.md`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
