---
title: "Tasks: Phase 4: Organisms"
description: "Outline task list for phase 4 of the Skilled Transcriber component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber organism components tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 4: Organisms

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

- [x] T004 Build `TranscriberCard` (`transcriber-app/native/sources/native-app/design-system/organisms/card.swift`). Verify: card look-alike rule count falls to zero.
- [x] T005 Split action bar and panel (`transcriber-app/native/sources/native-app/design-system/organisms/action-panel.swift`). Verify: `swift test` passes.
- [x] T006 Build player controls (`transcriber-app/native/sources/native-app/design-system/organisms/player-controls.swift`). Verify: `MeetingPlayButtonStyle` is gone.
- [x] T007 Extract the list screen shell (`transcriber-app/native/sources/native-app/design-system/organisms/list-screen.swift`). Verify: three screens adopt it with an empty render diff.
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
