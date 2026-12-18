---
title: "Tasks: Phase 102: veil-port-notes-board"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port notes board tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 102: veil-port-notes-board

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

`S` is `app/muesli-native/sources/muesli-native-app/`. `C` is `app/muesli-native/sources/muesli-cli/`. `T` is `app/muesli-native/tests/muesli-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree.
- [ ] T002 Confirm the board placement recommendation in `R` Q5 phase 6. Verify: `rg` prints the phase row naming the board beside meetings.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the board store at `S/board/board-store.swift` with tests at `T/board-store-tests.swift`. Verify: `swift test --filter BoardStoreTests` passes for create, colour, label and delete.
- [ ] T004 Add the masonry layout at `S/board/masonry-layout.swift` with layout tests. Verify: layouts pass at the fixed widths.
- [ ] T005 Add the note cards and editor at `S/board/note-card.swift` and `S/board/note-editor.swift`. Verify: card and editor render tests pass.
- [ ] T006 Add rich text and markdown at `S/board/rich-text.swift` and `S/board/note-markdown.swift` with tests at `T/note-markdown-tests.swift`. Verify: `swift test --filter NoteMarkdownTests` passes and the editor round-trips.
- [ ] T007 Add the task parser and rail at `S/board/task-parser.swift` and `S/board/task-rail.swift` with tests at `T/task-parser-tests.swift`. Verify: `swift test --filter TaskParserTests` passes for tasks, due dates and completion.
- [ ] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite names inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [ ] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T011 Re-take the board renders. Verify: the render log names the board rows.
- [ ] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
