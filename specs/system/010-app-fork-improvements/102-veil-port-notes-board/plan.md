---
title: "Implementation Plan: Phase 102: veil-port-notes-board"
description: "Port the notes board on Veil's shape: a board store, a masonry layout, rich text and markdown editing, and a task rail that parses tasks out of notes, beside our per-meeting notes."
trigger_phrases:
  - "veil port notes board plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 102: veil-port-notes-board

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | The board's own store file under the app support directory, separate from meeting notes |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase ports Veil's notes board beside our per-meeting notes. The store follows `Veil/Sources/Veil/Board/BoardStore.swift:8-607`, the masonry layout follows `MasonryLayout.swift:8`, rich text and markdown follow `RichTextView.swift:144-615` and `NoteMarkdown.swift:13`, and the task rail follows `TaskRail.swift:5-318` with the parser at `TaskParser.swift:4`. The board keeps its own store file and touches no meeting note.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [ ] `fork.sh build` ends with `ok`
- [ ] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A separate store beside the meeting notes, with parsing pinned by tests before rendering

### Key Components
- **Store**: `S/board/board-store.swift`, new, on `Veil/Sources/Veil/Board/BoardStore.swift:8-607`.
- **Masonry layout**: `S/board/masonry-layout.swift`, new, on `Veil/Sources/Veil/Board/MasonryLayout.swift:8`.
- **Rich text and markdown**: `S/board/rich-text.swift` and `S/board/note-markdown.swift`, new.
- **Task rail**: `S/board/task-rail.swift` and `S/board/task-parser.swift`, new, on `Veil/Sources/Veil/Board/TaskRail.swift:5-318`.
- **Board tests**: `T/board-store-tests.swift`, `T/task-parser-tests.swift`, `T/note-markdown-tests.swift`, new.

### Data Flow
The board store holds notes in its own file. Cards render through the masonry layout in theme colours. The editor writes rich text and markdown. The task parser reads note text and feeds the rail with due chips.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Store tests, parser tests, markdown tests, layout tests at fixed widths, then the full gate twice at normal priority. Board renders re-taken. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation tokens
- 099-veil-port-theme-engine themes
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a store write that corrupts notes or a parser that flags prose. Revert the packet commit. The board is additive and stores its own file.
<!-- /ANCHOR:rollback -->

---
