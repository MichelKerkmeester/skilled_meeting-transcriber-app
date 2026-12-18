---
title: "Tasks: Phase 3: Molecules"
description: "Outline task list for phase 3 of the Muesli component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "muesli molecule components tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: Molecules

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

`A` is `muesli-app/native/muesli-native/sources/muesli-native-app`. `T` is `muesli-app/native/muesli-native/tests/muesli-tests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the parent research and this spec (`../research.md`, `spec.md`). Verify: the operator decisions this phase needs are answered in `../spec.md`.
- [x] T002 Render the screenshot reference set before any change (`muesli-app/native/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: the render run writes the manifest and exits 0.
- [x] T003 [P] Rerun the measured-behavior commands in `spec.md`. Verify: they print the recorded numbers or the difference is noted.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Build `MuesliPaneHeader` (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-pane-header.swift`). Verify: both old headers deleted and render diff reviewed.
- [x] T005 Build `MuesliNotice` (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-notice.swift`). Verify: the three notice structs are gone.
- [x] T006 Extend and adopt `MuesliListRow` (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift`). Verify: custom row count falls from 14.
- [x] T007 Unify menu labels (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-menu-label.swift`). Verify: ratchet rule for raw menu labels falls.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the suite (`muesli-app/native/muesli-native`). Verify: `swift test` exits 0.
- [x] T009 Render the reference set again and compare (`muesli-app/assets/screenshots/`). Verify: no unapproved changed picture.
- [x] T010 Update component pages, catalogs, playbooks and the pending app changelog (`muesli-app/design-system/components/`, `muesli-app/changelog/`). Verify: `rg -n` finds each new component name in its doc page.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Every P0 requirement in `spec.md` passes its acceptance check
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `../research.md`
<!-- /ANCHOR:cross-refs -->

---
