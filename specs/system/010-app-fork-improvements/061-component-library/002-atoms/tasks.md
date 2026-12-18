---
title: "Tasks: Phase 2: Atoms"
description: "Outline task list for phase 2 of the Muesli component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "muesli atom components tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 2: Atoms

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

- [x] T004 Split and size `MuesliButtonStyle` (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-button-style.swift`). Verify: render sheet shows every kind at every size.
- [x] T005 Add the icon-button style (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-icon-button.swift`). Verify: ratchet count for `.buttonStyle(.plain)` falls.
- [x] T006 Land and reconcile `MuesliSwitchStyle` (`muesli-app/native/muesli-native/sources/muesli-native-app/design-system/atoms/muesli-switch-style.swift`). Verify: `rg -n TimelineStatlineSwitchStyle muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing.
- [x] T007 Move badge, field and divider look-alikes (`muesli-app/native/muesli-native/sources/muesli-native-app/models-list-layout.swift`, `muesli-app/native/muesli-native/sources/muesli-native-app/sidebar-view.swift`). Verify: `rg -n 'struct ModelsStatusChip' muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing.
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
