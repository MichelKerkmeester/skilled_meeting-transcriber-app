---
title: "Meeting notes editing"
description: "Meeting notes are an always-editable notes block editor: blocks render as styled text, hover and focus block handles, a floating Notes toolbar over a selection, a selection bubble and page actions, round-trip Markdown losslessly and save edits to the meeting."
trigger_phrases:
  - "meeting notes editing"
  - "edit meeting notes"
  - "meeting notes markdown"
  - "manual notes"
version: 1.0.0.0
---

# Meeting notes editing

## 1. OVERVIEW

Meeting notes render a meeting's full Markdown, headings, nested lists, checkboxes, tables, code, rules and inline formatting, and save edits to the meeting.

The user reads and edits notes directly in the meeting detail view: clicking any block places the caret with no edit mode, and every change autosaves locally with a saved status.

---

## 2. HOW IT WORKS

On the approved meeting page, MeetingDetailView.documentReader hosts the always-editable NotesBlockEditor. MeetingNotesView stays for read-only previews and imports, including Granola's original manual notes. `MeetingNotesStructure` parses decision source times, action item owner and due metadata and chapter markers from stored notes read-only. Each decision draws as a `TranscriberDecisionRow` with its number, text and trailing `TranscriberTimeLink` seek pill. Each action item draws as a `TranscriberActionItemRow` with a checkbox, fixed 110 point owner chip and 68 point due column, while the Action items heading shows the completion count and meter. A source-time marker line feeds the context rail Chapters section and stays out of the prose. A search target highlights matching text through the shared `TranscriberSearchHighlightLogic` while a citation keeps its own block tint.

`MeetingNotesView` draws read-only blocks of the shared parser `TranscriberMarkdownBlock.parseLocated` in the design system for Meetings list previews and imported manual notes. `NotesBlockEditor` uses the same document model for the editable meeting page, and Chat answers use the same parser. The parser walks the lines once and gives each block the source lines it came from:

- Headings of all six levels, "#" to "######", and a line underlined by "===" or "---". Each level is a step of its own, built from sizes and inks the theme already has (`MeetingNotesHeadingScale`). On a page they run 16, 14 and 13 point semibold in the primary ink, then 13 and 12 point semibold and 12 point medium in the secondary ink. In the reading type no heading drops below the 16 point body: the 24 and 18 point titles lead, then 16 point semibold in the primary ink, then, as on a page, 16 and 14 point semibold and 14 point medium in the secondary ink, so the fourth level reads apart from the third by ink and no heading matches the body in both size and ink. Chat answers take the reading scale and its inks.
- A rule for three or more "-", "*" or "_" alone on a line. A "---" under a line of text underlines a heading instead, and "- - -" is a rule, not a list.
- Bullets under "-", "*" and "+", each with "[ ]", "[x]" or "[X]" as a checkbox, and numbered items under "1." or "1)". Inside a list a marker alone, such as "- " or "1.", is an empty item and the list keeps going. Outside a list it stays text. A checkbox is drawn under those three bullet markers only, so "1. [ ] call" keeps its brackets as text. Indentation of two or four spaces nests a list, ordered and unordered mix, a nested bullet draws a ring in the notes and in Chat alike and a numbered list counts on from its first number. A block indented under an item after a blank line, such as the item's second paragraph, its code, a quote or a heading, belongs to the item: it starts at the item's text column and the list keeps one list margin around it, so a loose list reads as one list. Off the page edge and in Chat the blank line before such a block takes no room, so the block sits as close to its item as two items sit, and when the next item follows it straight after, the block keeps a blank line's room below it, so the loose item ends before the next one starts. Every number of a list sits in a column as wide as the list's widest number, with digits of one width, so the text of item 10 starts where the text of item 9 does, and a block a numbered item holds starts there too. A backslash that ends an item is kept as text. A list deeper than four levels draws at the fourth level's indent, so a narrow pane keeps room for the text. In the list pane a number's text starts where a bullet's text does. After a blank line, a list of the other kind, such as numbered steps after a checklist, takes a list's margin above it, so the two lists read apart.
- Fenced code under three or more backticks or tildes, with an optional language. Its lines stay verbatim in the theme's monospaced font, which follows the zoom in notes and in Chat alike, and are never read as markdown. A long line scrolls sideways inside the box. In the compact Meetings preview pane a long code line wraps inside its box instead. Other surfaces keep the sideways scroll. A fence that never closes runs to the end.
- GitHub tables: a header row, a delimiter row whose colons set each column's alignment, and body rows padded or cut to the header. An escaped pipe and a pipe inside a code span stay in their cell, cells keep inline markdown and a `<br>` breaks the line inside its cell, as it does in a paragraph outside code. Chat hands the parser the answer as written, so a `<br>` reaches the table, and its link and tag policy runs on each run of inline text, never on code: fenced code and inline code spans keep their angle brackets and link-like text. A long cell's text wraps at 280 points (180 in the list pane), past the cell padding. When the columns are too wide together and one column of long text can give up the room alone, the other columns keep their width. When more columns have to narrow, each gives up room in proportion to how far it can, so a short header wraps before the long text runs one word to a line. No column narrows below its widest word as drawn, so a word never breaks in two, and on a page none narrows below 72 points either. In the list pane the widest word alone sets the floor and cells keep 8 points of padding, so a four column table of short words fits the pane's 294 point text width. A table that does not fit even then scrolls sideways with every column at its floor, so it overflows as little as its words allow. A table indented under a list item is a table of its own, and the list goes on after it. Lines with pipes and no delimiter row stay text, and a line of pipes alone over `---` is no heading. A table runs to a blank line or the start of another block, as GFM has it, so a body line with no pipe is a row of one cell. Chat table cells take the answer's own font, so a table reads at the size of the text around it.
- Quotes that hold any other block: text, a list, a checkbox, a heading, code or a nested quote, with a bar for each quote level. A list item inside a quote takes the quote's gray ink, so one quote reads in one ink off the page edge and in Chat too. A checkbox inside a quote is drawn but takes no click, because the quote is cited text.
- A trailing backslash or two trailing spaces as a line break that does not show.

Code blocks and tables sit on the raised surface with the list hairline as their edge and an 8 point corner. A box too wide for the pane scrolls sideways on the page, in Chat and for every table, with no scroll bar, so its padding stays the same with any scroller setting, and a fade at its right edge shows there is more. Code in the list preview wraps instead. Its surface and edge stay put while the content moves, so the rounded edge stays whole. Chat answers draw the same boxes through the same `TranscriberMarkdownBox` and `TranscriberMarkdownTableLayout`. A line break in the source stays a line break, so each line of text is its own row, as typed. `MarkdownInlineParser` renders bold, italic, both together, strikethrough, inline code, links and bare addresses inside a block, and an image as its alt text with no picture loaded. A link reads in the accent text, Mist, with an underline on every surface the notes sit on, set on the notes view itself so a parent's tint cannot leak in. Off the page edge, a blank line beside a rule, code or a table adds no height, so every box keeps the same margin. `MeetingNotesDocument` keeps the parsed blocks of the last few documents, so a view update that leaves the notes alone does not parse them again. A 2,011 line summary of headings, nested and loose lists, tables, code, quotes and rules parses in about 2 milliseconds (median of 50 runs of the parser built with `-O`, timed with `ContinuousClock`, with the fastest run at 1.7), and ten times the lines took about ten times as long, about 20. Reading the loose items and number columns of its lists (`TranscriberMarkdownListLayout`) takes about 0.1 milliseconds more, once per document.

`notesContent` on the meeting detail view chooses the text. Note-only meetings and imported manual notes show `manualNotes`, Granola imports show `formattedNotes`, a meeting without structured notes shows its transcript under a title heading and other meetings show `formattedNotes`. `notesState` reads the transcript fallback by its whole text, so notes that start with its heading and were edited count as notes, also when a single line was corrected or removed. Only below the opening line of a recovery, which the page never shows, does an older copy of the transcript count as the fallback.

Note-only, recording, processing and failed meetings show the always-editable notes block editor bound to the manual notes. The editor stays for the visit once it was edited, also with empty notes. A page opens with `typedManualNotes`, which is ahead of the loaded row while a write still waits. **Mark this moment** (Command-Shift-M) puts the time on a line below the notes as one undo step, and an editor that opens for the mark takes the keyboard. An edit calls `cacheMeetingManualNotes`, which writes at most every 0.75 seconds. The end of the processing and `shutdown` write what still waits first. A stop, the end of the processing and a resume each draw another editor, and `NotesEditorHandle` lets it go on with the same text, caret and keyboard. A meeting that finishes while someone types there, in the window in use, opens on **My notes**. A quiet "Saving" label shows in the notes area until the local store reads the text back. A highlighted citation range keeps its own role apart from the shared search highlight and the neutral selection plate.

The notes block grip shows an open hand on hover and a closed hand throughout its own drag through `TranscriberDragHandCursorModifier` and `DragHandCursorOwner`. Release, cancellation, a hidden handle, a vanished view and a window without the keyboard restore the arrow. The plus keeps the arrow, and hover stays inside the cursor modifier rather than redrawing the notes page.

A finished meeting shows Template and Regenerate beside the Notes and Transcript tabs and Copy notes in the header action bar, and the Command-K panel lists all three: Shift-Command-C copies the notes, "Change template" (Command-T) picks a template and "Regenerate summary" (Command-R, "Apply template" after a choice) rewrites the notes with it through `beginSummary`; the action is disabled while a summary runs, while notes or transcript are being edited, and when the chosen summary provider cannot be used, and its help text names the provider. An edit that waits for its save is stored at the click and again before the summary is written, through `flushWaitingNotesSave`. Right before the write, `MeetingRegenerateUndo` in the app state takes the notes the store holds, so what was typed meanwhile is in it. A re-transcription and a resumed recording do the same. Until the app quits, "Restore previous notes" in the panel writes them back through `updateMeetingNotes` and holds the notes that made place. Every edited version stays, a summary nobody touched pushes none of them out, and choosing it again walks through them. It shows for an import too, whose Regenerate stands beside the tabs; it hides when the notes did not change or were blank.

When a finished meeting has typed notes, `showsNotesSwitch` shows an "AI notes / My notes" switch above the notes. It is there without AI notes too, stays when the notes in view were just emptied, and `editorNotes` keeps them empty instead of showing the other notes or the transcript. `editorSource` saves an edit to the notes the editor shows, read from the present record, so an import that just got its first summary keeps its own notes. **My notes** shows `manualNotes`, and Copy, the notes block editor and **Export notes** follow whichever notes are showing, because `showsMyNotes` threads through `notesContent`, `notesSource`, `notesCopyContent` and `notesExportOverride`. The automatic export after a meeting does not read this view state and keeps writing the AI notes. A chat source in the typed notes and a search hit that stands only there open the page on **My notes**, through `opensOwnNotes` and `MeetingSearchTarget.locate`. An import has no switch, so the section with its own notes unfolds.

A click on a checkbox square in a finished meeting's notes ticks or unticks that line and saves it. `onToggleCheckbox` hands the first source line of the clicked item to `MeetingNotesCheckbox.toggled`, which flips that one marker of the stored text, under "-", "*" or "+", and leaves every other line as it was, and the view saves the result through the notes source it is showing. Only the square takes the click, so a drag across the words still selects text. The squares answer clicks while no citation narrows the view, the notes are not being edited and the meeting is no longer being captured, and the saved line reads as a ticked box in the notes and in the PDF and HTML export.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-notes-view.swift` | Handler | line 8: MeetingNotesView draws read-only list previews and imported manual notes |
| `native/sources/native-app/notes-block-editor.swift` | Handler | line 2940: NotesBlockEditor draws and edits the blocks on the approved meeting page |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | `MeetingDetailView.documentReader` hosts NotesBlockEditor and the read-only Granola import |
| `native/sources/native-app/design-system/molecules/decision-row.swift` | Shared | line 11: TranscriberDecisionRow draws a numbered decision with its time link |
| `native/sources/native-app/design-system/molecules/action-item-row.swift` | Shared | line 133: TranscriberActionItemRow draws an action item with owner and due columns |
| `native/sources/native-app/design-system/atoms/time-link.swift` | Shared | line 40: TranscriberTimeLink draws the note source-time pill |
| `native/sources/native-app/meeting-page-models.swift` | Shared | line 281: MeetingNotesStructure parses decisions, action items and chapter markers |
| `native/sources/native-app/design-system/organisms/markdown-block.swift` | Shared | line 12: TranscriberMarkdownBlock parses the blocks for the notes and for Chat answers |
| `native/sources/native-app/design-system/organisms/markdown-layout.swift` | Shared | `TranscriberMarkdownBox`, `TranscriberMarkdownTableLayout` and `TranscriberMarkdownQuoteBars` lay out code, tables and quotes for the notes and for Chat answers |
| `native/sources/native-app/design-system/molecules/block-handle.swift` | Shared | line 27: TranscriberBlockHandle draws the insert and grip controls and line 115 applies the shared drag pointer to the grip alone |
| `native/sources/native-app/design-system/atoms/drag-hand-cursor.swift` | Shared | line 27: DragHandCursorOwner owns pointer cleanup, and line 183: TranscriberDragHandCursorModifier tracks the grip without taking hits |
| `native/sources/native-app/markdown-inline-parser.swift` | Shared | Parses inline bold, italic, strikethrough, code, links and image alt text |
| `native/sources/native-app/controller.swift` | Handler | `updateMeetingNotes` and `updateMeetingManualNotes` persist edits |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-notes-inline-markdown-tests.swift` | Automated test | Checks inline Markdown, block markers and whitespace |
| `native/tests/transcriber-tests/meeting-notes-markdown-block-tests.swift` | Automated test | Checks every block of the shared parser, its edge cases, quotes that hold other blocks, a table under a list item, blocks a loose list item holds, the blank lines a loose item drops off the page edge, the number column of a list, empty items, a table row with no pipe, the table column widths, the widest drawn word of a column, a four column table that fits the list pane, the six heading steps, the blank lines beside boxes, the Chat link and tag policy sparing code, empty notes, the source lines of each block and a 2,000 line summary |
| `native/tests/transcriber-tests/meeting-notes-switch-tests.swift` | Automated test | Checks when the My notes switch is offered, that content, copy, export and save follow it and that emptied notes stay empty |
| `native/tests/transcriber-tests/meeting-notes-page-tests.swift` | Automated test | Checks the notes a live meeting opens with after Back, that cleared notes keep the editor and its undo, that the last keys before the end of the processing, a quit and a regenerate are stored and that Add to notes keeps the AI notes |
| `native/tests/transcriber-tests/meeting-regenerate-undo-tests.swift` | Automated test | Checks which meeting and which notes Restore previous notes puts back |
| `native/tests/transcriber-tests/meeting-notes-checkbox-tests.swift` | Automated test | Checks the tick and the untick of a notes line under each bullet marker, the indentation and line ending it keeps, the lines it leaves alone, the page rhythm of every block, the gap between two lists and the link underline |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the reading surface, decision rows, action item rows, owner and due metadata and shared highlight |
| `native/tests/transcriber-tests/drag-hand-cursor-tests.swift` | Automated test | Checks the notes grip integration, pointer cleanup and that the plus keeps the arrow |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-notes.md`
- Origin: fork-changed (meeting-notes-toolbar)

Related references:
- [rich-text-editor.md](rich-text-editor.md) - Formats notes with Markdown commands
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
