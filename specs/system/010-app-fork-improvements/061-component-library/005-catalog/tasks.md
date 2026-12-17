---
title: "Tasks: Phase 5: Catalog"
description: "Outline task list for phase 5 of the Muesli component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "muesli component render sheet tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 5: Catalog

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

- [ ] T001 Read the parent research and this spec (`../research.md`, `spec.md`). Verify: the operator decisions this phase needs are answered in `../spec.md`.
- [ ] T002 Render the screenshot reference set before any change (`muesli-app/native/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: the render run writes the manifest and exits 0.
- [ ] T003 [P] Rerun the measured-behavior commands in `spec.md`. Verify: they print the recorded numbers or the difference is noted.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T004 Add the forced-interaction value (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-forced-state.swift`). Verify: a hover gallery shot differs from the rest shot.
- [ ] T005 Rebuild galleries per component (`muesli-app/native/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`). Verify: render run writes one picture per component.
- [ ] T006 Add the completeness test (`muesli-app/native/muesli-native/tests/muesli-tests/design-system-catalog-tests.swift`). Verify: removing a doc page fails it.
- [ ] T007 Regroup the contact sheet (`muesli-app/assets/screenshots/components/index.md`). Verify: its link checker passes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T008 Run the suite (`muesli-app/native/muesli-native`). Verify: `swift test` exits 0.
- [ ] T009 Render the reference set again and compare (`muesli-app/assets/screenshots/`). Verify: no unapproved changed picture.
- [ ] T010 Update component pages, catalogs, playbooks and the pending app changelog (`muesli-app/design-system/components/`, `muesli-app/changelog/`). Verify: `rg -n` finds each new component name in its doc page.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Every P0 requirement in `spec.md` passes its acceptance check
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `../research.md`
<!-- /ANCHOR:cross-refs -->

---
