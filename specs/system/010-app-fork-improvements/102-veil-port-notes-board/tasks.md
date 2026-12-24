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

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Verified `BoardStore.swift:8-630`, `BoardFilter.swift:4-145`, `MasonryLayout.swift:8-75`, `NoteMarkdown.swift:13-246`, `TaskParser.swift:4-65`, `BoardMetrics.swift:5-307`, `NoteCard.swift:5-319`, `NoteEditor.swift:15-482`, `RichTextView.swift:12-656`, `TaskRail.swift:5-340`, `NotesArea.swift:7-220` and `BoardWidgetView.swift:12-201`; the provenance lines cite the ported ranges.
- [x] T002 Confirm the board placement recommendation in `R` Q5 phase 6. Verify: `rg` prints the phase row naming the board beside meetings. The row reads "New `board/*.swift`, sidebar registration" and `spec.md` section 7 answers the sidebar question with Board under Library beside Meetings and Templates, not inside a meeting.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the board store at `S/board/board-store.swift` with tests at `T/board-store-tests.swift`. Verify: `swift test --filter BoardStoreTests` passes for create, colour, label and delete. `BoardStoreTests` passes all 7 tests in the focused run and both full gates, covering create, colour, label and delete, undo, tasks, conversions, ordering, persistence and sample data.
- [x] T004 Add the masonry layout at `S/board/masonry-layout.swift` with layout tests. Verify: layouts pass at the fixed widths. `BoardLayoutTests.masonryColumns` and `masonryPlacement` pass at widths 190, 200, 400, 610, 800 and 2000 with fixed-height cards, shortest-column placement and a full-width break row.
- [x] T005 Add the note cards and editor at `S/board/note-card.swift` and `S/board/note-editor.swift`. Verify: card and editor render tests pass. `BoardLayoutTests.noteCardRenders`, `noteEditorRenders` and the board render pass and print 8 `BOARD-RENDER` lines per gate log covering the card body, text card, task rail, board, notes board, checklist editor, text editor and label manager.
- [x] T006 Add rich text and markdown at `S/board/rich-text.swift` and `S/board/note-markdown.swift` with tests at `T/note-markdown-tests.swift`. Verify: `swift test --filter NoteMarkdownTests` passes and the editor round-trips. `NoteMarkdownTests` passes all 6 tests for parsing, plain text, canonical round trip, escaping, card groups and the `NoteTextView` Markdown round trip.
- [x] T007 Add the task parser and rail at `S/board/task-parser.swift` and `S/board/task-rail.swift` with tests at `T/task-parser-tests.swift`. Verify: `swift test --filter TaskParserTests` passes for tasks, due dates and completion. `TaskParserTests` passes all 6 tests for titles, important marks, day words, clock times and rolling a passed time to tomorrow, invalid times, completion and sections, and the task rail renders in `BoardLayoutTests`.
- [x] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite names inside the filter list. `BoardStoreTests`, `TaskParserTests`, `NoteMarkdownTests` and `BoardLayoutTests` sit in `scripts/fork.sh` `TEST_FILTERS` after `WidgetLayoutTests`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. Focused new suites passed 28 tests in 5 suites and the focused convention and sidebar run passed 155 tests in 19 suites. Gate run 1 and gate run 2 each passed 3308 tests in 312 suites with zero failures and `gate exit=0` at feature head `2a2e8f59`.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. `scratch/build.log` starts `head=2a2e8f59023414ad429ab5746fd86fc520246768`, passes the README image check and ends with the signed staging `ok` line covering signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, with `build exit=0`.
- [x] T011 Re-take the board renders. Verify: the render log names the board rows. `scratch/render.log` reports `SCREENSHOT-RENDER wrote 262 pictures`; `58-board` (1225x800), `58b-board-narrow` (860x760) and `58c-board-note-editor` (720x600) are new and all stable, the whole set was drawn again with the Board row under Library, and `check_set.py` prints `pngs=262 linked=262 missing_links=0 unlinked=0`, `contact_sheet_images=262 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS`.
- [x] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. The validator output is recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
