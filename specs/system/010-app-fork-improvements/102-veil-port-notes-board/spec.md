---
title: "Feature Specification: Phase 102: veil-port-notes-board"
description: "Veil's notes board beside our meetings: masonry notes with colours and labels, rich text, markdown and a task rail with parsing and due chips."
trigger_phrases:
  - "veil port notes board"
  - "phase 102 veil port notes board"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 102: veil-port-notes-board

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 6 of the 086 Veil research |
| **Status** | Withdrawn by the operator on 2026-12-22: the whole Board was removed again in `131-remove-board`. Built and closed on 2026-12-20 in the veil lane |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 102 |
| **Predecessor** | 101-veil-port-widget-system |
| **Successor** | 103-veil-port-sounds-and-music |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 102** of the app fork improvements specification, port phase 6 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the new `S/board/` files and their tests. The board sits beside our per-meeting notes and replaces nothing.

**Dependencies**:
- 097-veil-port-foundation tokens
- 099-veil-port-theme-engine themes
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A board store with notes, colours and labels
- A masonry layout for the note cards
- Rich text editing and markdown rendering
- A task rail that parses tasks from notes with due chips
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app takes meeting notes inside each meeting. Veil has a separate notes board with masonry layout, colours, labels, rich text, markdown and a task rail that parses tasks out of notes. Porting it means the board sits beside meetings, not instead of them, and reuses our editor surfaces where they exist instead of growing a second notes app.

### Purpose
Give our app Veil's board for capture and tasks without displacing the per-meeting notes that our meetings already produce.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our notes today: per-meeting notes and templates, no board under app/native/sources (rg verified 2026-12-18).
Veil board store: BoardStore and BoardItem at Veil/Sources/Veil/Board/BoardStore.swift:8-607.
Veil masonry layout: MasonryLayout at Veil/Sources/Veil/Board/MasonryLayout.swift:8.
Veil rich text and markdown: RichTextView.swift:144-615 and NoteMarkdown.swift:13.
Veil task rail: TaskRail and TaskParser at Veil/Sources/Veil/Board/TaskRail.swift:5-318 and TaskParser.swift:4.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A board store with notes, colours and labels
2. A masonry layout for the note cards
3. Rich text editing and markdown rendering
4. A task rail that parses tasks from notes with due chips

### Out of Scope
- Replacing our per-meeting notes. The board sits beside them
- Cloud sync of the board. Phase 105 decides the sync shape
- A second full notes app. Scope stays beside meetings

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/board/board-store.swift` | New | The store with notes, colours, labels, on `Veil/Sources/Veil/Board/BoardStore.swift:8-607` |
| `S/board/masonry-layout.swift` | New | The masonry layout, on `Veil/Sources/Veil/Board/MasonryLayout.swift:8` |
| `S/board/note-card.swift` | New | The note cards, on `Veil/Sources/Veil/Board/NoteCard.swift:168-302` |
| `S/board/note-editor.swift` | New | The note editor, on `Veil/Sources/Veil/Board/NoteEditor.swift:15-400` |
| `S/board/rich-text.swift` | New | Rich text, on `Veil/Sources/Veil/Board/RichTextView.swift:144-615` |
| `S/board/note-markdown.swift` | New | Markdown, on `Veil/Sources/Veil/Board/NoteMarkdown.swift:13` |
| `S/board/task-rail.swift` | New | The task rail, on `Veil/Sources/Veil/Board/TaskRail.swift:5-318` |
| `S/board/task-parser.swift` | New | The task parser, on `Veil/Sources/Veil/Board/TaskParser.swift:4` |
| `T/board-store-tests.swift` | New | Store tests |
| `T/task-parser-tests.swift` | New | Parser tests |
| `T/note-markdown-tests.swift` | New | Markdown tests |

The port also adds `S/board/board-metrics.swift` for the shared measurements, palette and shared parts, `S/board/board-filter.swift` for sorting and filtering, `S/board/notes-area.swift` for the notes grid and `S/board/board-view.swift` for the filter bar, board view and page host, all on their Veil sources. `S/board/note-editor.swift` holds `NoteSheet` and `LabelManager` and `S/board/rich-text.swift` holds the editor text view and format bar. The board is registered as the `Board` destination under Library in the sidebar: `S/app-state.swift`, `S/sidebar-order.swift` and `S/dashboard-root-view.swift` gain the tab, its label and icon, and the detail view. `T/board-layout-tests.swift` holds the masonry and render tests. All four suites sit in `scripts/fork.sh` `TEST_FILTERS`: `BoardStoreTests`, `TaskParserTests`, `NoteMarkdownTests` and `BoardLayoutTests`.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A board store holds notes with colours and labels | Store tests pass for create, colour, label and delete |
| REQ-002 | A masonry layout renders the cards | Layout tests pass at fixed widths |
| REQ-003 | Rich text and markdown edit and render | Markdown tests pass and the editor round-trips |
| REQ-004 | A task rail parses tasks from notes | Parser tests pass for tasks, due dates and completion |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The store, layout, markdown and parser tests pass.
- **SC-002**: The board renders beside meetings and replaces no per-meeting note surface.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Scope creep into a second notes app | The port grows past the brief | Keep the board beside meetings, per `R` Q5 phase 6 |
| Risk | Task parsing misfires on prose | False tasks appear | Parser tests pin the syntax before the rail renders |
| Dependency | Themes from 099 | Cards draw in theme colours | Land 099 first |
| Dependency | The foundation tokens from 097 | Board chrome stays on our roles | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Answered: the board sits in the sidebar as the Board destination under Library, beside Meetings and Templates, not inside a meeting.
- Answered: tasks stay in the board's own file and do not sync to Reminders in this phase. The board has no cloud sync either, and phase 105 decides any sync shape.
<!-- /ANCHOR:questions -->

---
