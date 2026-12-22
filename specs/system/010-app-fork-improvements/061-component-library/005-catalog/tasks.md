---
title: "Tasks: Phase 5: Catalog"
description: "Outline task list for phase 5 of the Skilled Transcriber component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber component render sheet tasks"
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

`A` is `transcriber-app/native/sources/native-app`. `T` is `transcriber-app/native/tests/transcriber-tests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the parent research and this spec (`../research.md`, `spec.md`). Verify: the operator decisions this phase needs are answered in `../spec.md`.
- [x] T002 Render the screenshot reference set before any change (`transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: the render run writes the manifest and exits 0.
- [x] T003 [P] Rerun the measured-behavior commands in `spec.md`. Verify: they print the recorded numbers or the difference is noted.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Add the forced-interaction value (`transcriber-app/native/sources/native-app/design-system/tokens/forced-state.swift`). Verify: a hover gallery shot differs from the rest shot.
- [x] T005 Rebuild galleries per component (`transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: render run writes one picture per component.
- [x] T006 Add the completeness test (`transcriber-app/native/tests/transcriber-tests/design-system-catalog-tests.swift`). Verify: removing a doc page fails it.
- [x] T007 Regroup the contact sheet (`transcriber-app/assets/screenshots/components/index.md`). Verify: its link checker passes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the suite (`transcriber-app/native`). Verify: `swift test` exits 0.
- [x] T009 Render the reference set again and compare (`transcriber-app/assets/screenshots/`). Verify: no unapproved changed picture.
- [x] T010 Update component pages, catalogs, playbooks and the pending app changelog (`transcriber-app/design-system/components/`, `transcriber-app/changelog/`). Verify: `rg -n` finds each new component name in its doc page.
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
