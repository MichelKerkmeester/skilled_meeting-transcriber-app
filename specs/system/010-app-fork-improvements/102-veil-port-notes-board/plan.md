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
- [x] All acceptance criteria met
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`
- [x] `fork.sh build` ends with `ok`
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A separate store beside the meeting notes, with parsing pinned by tests before rendering

### Key Components
- **Store**: `S/board/board-store.swift`, new, on `Veil/Sources/Veil/Board/BoardStore.swift:8-607`, with notes, tasks and labels in their own `board.json` file, undo, conversions and sample data.
- **Filtering and sorting**: `S/board/board-filter.swift`, new, on `Veil/Sources/Veil/Board/BoardFilter.swift:56`, with `BoardFilter`, `BoardSort`, `TaskSort` and `NoteSort`.
- **Shared parts and palette**: `S/board/board-metrics.swift`, new, on `Veil/Sources/Veil/Board/BoardMetrics.swift:5-307`, with the metrics, motion, board context, token palette and shared headers, fields, icons, chips, scroll and reorder parts.
- **Masonry layout**: `S/board/masonry-layout.swift`, new, on `Veil/Sources/Veil/Board/MasonryLayout.swift:8`.
- **Cards and notes grid**: `S/board/note-card.swift`, new, on `Veil/Sources/Veil/Board/NoteCard.swift:168-319`, and `S/board/notes-area.swift`, new, on `Veil/Sources/Veil/Board/NotesArea.swift:7-220`.
- **Editor and rich text**: `S/board/note-editor.swift`, new, on `Veil/Sources/Veil/Board/NoteEditor.swift:15-482`, `S/board/rich-text.swift`, new, on `Veil/Sources/Veil/Board/RichTextView.swift:12-656`, and `S/board/note-markdown.swift`, new, on `Veil/Sources/Veil/Board/NoteMarkdown.swift:13-246`.
- **Task rail and parser**: `S/board/task-rail.swift`, new, on `Veil/Sources/Veil/Board/TaskRail.swift:5-318`, and `S/board/task-parser.swift`, new, on `Veil/Sources/Veil/Board/TaskParser.swift:4-65`.
- **Board view and page**: `S/board/board-view.swift`, new, on `Veil/Sources/Veil/Board/BoardWidgetView.swift:12-201`, with the filter bar, board view and `BoardPage` host.
- **Sidebar registration**: `S/app-state.swift` adds `DashboardTab.board`, `S/sidebar-order.swift` adds its label and icon under Library, and `S/dashboard-root-view.swift` shows `BoardPage` on that tab.
- **Board tests**: `T/board-store-tests.swift`, `T/task-parser-tests.swift`, `T/note-markdown-tests.swift` and `T/board-layout-tests.swift`, new.
- **Design-token chrome**: the ported views draw cards, text, buttons and icons with `TranscriberCard`, `TranscriberTheme` roles, `TranscriberBadge`, `TranscriberEmptyState` and the Menu panel rather than Veil's theme-coloured styling.

### Data Flow
The board store keeps its own items in its own file. Cards render through the masonry layout on the design tokens. The editor writes Markdown and the format bar edits the selection. The task parser reads note and quick-add text and feeds the rail's due chips. The board page hosts the rail and notes beside the meetings in the main window, and replaces no per-meeting note surface.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Store tests, parser tests, markdown tests, layout tests at fixed widths, then the full gate twice at normal priority. Board renders re-taken: the whole screenshot set was drawn again with the Board page renders `58-board` and `58b-board-narrow` and the note editor render `58c-board-note-editor` added, and the sidebar component render updated for the Board row. The focused new suites pass 28 tests in 5 suites and the focused convention and sidebar run passes 155 tests in 19 suites. The new suites are `BoardStoreTests` (7 tests), `TaskParserTests` (6 tests), `NoteMarkdownTests` (6 tests) and `BoardLayoutTests` (5 tests), and both full gates report 3308 tests in 312 suites.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation tokens
- 099-veil-port-theme-engine themes
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
- The sidebar destination registration beside the Library destinations
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a store write that corrupts notes or a parser that flags prose. Revert the packet commit. The board is additive and stores its own file.
<!-- /ANCHOR:rollback -->

---
