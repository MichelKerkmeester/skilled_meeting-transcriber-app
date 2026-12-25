---
title: "Rich text notes editor"
description: "The mode-based rich text notes editor is replaced by the always-editable notes block editor with a floating formatting bar over a selection, block handles, divider blocks and action panel menus."
trigger_phrases:
  - "rich text notes editor"
  - "markdown notes editor"
  - "notes block editor"
  - "notes toolbar"
  - "block handle"
version: 1.0.0.0
---

# Rich text notes editor

## 1. OVERVIEW

The rich text notes editor shows Markdown as styled text and applies heading, bold, bullet and checkbox commands.

The user edits notes with it in the meeting detail view.

---

## 2. HOW IT WORKS

The earlier mode-based rich text editor and its `Edit notes` edit mode are retired. The notes surface is the always-editable notes block editor built on one TextKit 2 text view (`NSTextStorage` via `NSTextContentStorage` with `NSTextLayoutManager`) and the pure `NotesBlockPage`, which holds the `NotesBlockDocument`, the text on the page and the place of each block in it. Every typed edit and every command goes through that page, and the view only draws it. Clicking any block places the caret, typing autosaves locally and the page header bar reads `Saved on this Mac` after the local store reads back. No fixed toolbar is drawn. A bar floats just above a text selection, or below it near the top edge, and only while text is selected. From 460 points of column it is `TranscriberSelectionBubble` in two rows: the block type, the marks, the lists, `More formatting` and Ask, then the writing skills Improve writing, Proofread, Shorten and Make action item. A narrower column takes the one row of `TranscriberNotesToolbar` with `NotesToolbarModel.groups`: Improve writing and Ask, the block-type dropdown through `TranscriberActionPanel` with the two list commands, the inline marks, then `More formatting` with the other writing skills, To-do, Quote, Callout, Divider and Insert timestamp. A column with too little room drops the words of Improve writing and Ask first and then moves the list commands and the marks into `More formatting`, one step at a time, so the bar never leaves its column. Undo and redo stay on the keyboard and the Edit menu. A line of three or more `*`, `-` or `_` characters becomes a divider block that keeps its raw characters, so Copy notes and every copy or export write them back unchanged. This holds for typed, pasted and loaded lines, also directly under a line of text, where a dash run is never read as a heading underline. A divider line inside a paste, or a line break beside a divider, splits the block at that line in one undo step. The controller keeps the text on screen equal to what `NotesBlockPage` shows: it redraws when typing completes an inline mark, changes a block's kind or joins two blocks, and puts the caret back by block and character. It records whole pages for undo instead of the text view's character ranges, so one step restores the exact text and saves it, and notes replaced from outside drop their steps. Text typed into empty notes starts a paragraph, a line that starts with a clock is hidden only when it was loaded as a chapter line of AI notes and the context rail beside them lists the chapters, and only a numbered line draws its time as a chip, so a time link elsewhere stays in the text. Empty notes show the inline empty state with Add notes instead of an editor frame. Hover and focus reveal `TranscriberBlockHandle` with `+` and the grip for the block action menu and drag preview, and every menu uses the shared `TranscriberActionPanel` with no native menus. The grip shows an open hand on hover and a closed hand throughout its own drag through the shared cursor modifier. Release, cancellation, a hidden handle and a window without the keyboard restore the arrow. The plus keeps the arrow. Typing `/` on a line of its own opens the slash inserter, in an empty block and on a new line below other text. That line becomes a block of its own first, so the chosen block replaces the slash and nothing beside it. The keyboard stays in the notes: letters typed behind the slash narrow the list, the arrow keys move through it, Return puts the highlighted block in place of the slash and its letters, and Escape closes it. It also closes when the caret leaves the line, a new line starts or no block matches, and a slash left over by Backspace opens nothing. Every menu of the editor gives the keyboard back to the notes when it closes. In a quote, code or a toggle that holds text a `/` stays text, and `+` beside the block adds one below. After Divider the caret stands on an empty line below it, because text behind the dashes would undo the divider. The block-type dropdown lists the block types, the floating bar's Link command opens the URL entry, dragging the grip moves blocks and reassigns task owners, dropping a task on an unassigned task or choosing Unassigned clears its owner, and Reduce Motion snaps editor motion. An edit is read from the range it replaced, so only the blocks it touched change, and inline marks move with their characters. Notes stored with Windows line endings edit the same way and keep those endings. Quotes and callouts draw their marks and links, a mark that runs over two lines of a heading or list item closes on each line, and two quotes that an edit brings together keep a blank line between them, so the saved Markdown loads back as it was shown. Turning a nested list, a table or a toggle into another block keeps all of its lines. A toggle stands open: its summary is the first line and its body the lines below, so every line of it is in view and can be edited. A command leaves each block it was not run on as it was, and what it writes takes the form a load of the saved notes gives. The kinds in the bar and Make action item work on the lines the selection touches, or on the line with the caret, through `turnSelectionInto`. `NotesBlockPage` first puts those lines in blocks of their own, also in a selection of several blocks, and the other lines stay as they are. A heading, a list item and a to-do take one line each, a quote, a callout, code and a toggle take the lines of plain text together, and a divider goes below them. Out of a quote, a callout or code the bar also takes single lines for a heading, a list or a to-do, and changes the whole block for any other kind. The block menu beside a block still turns the whole block. Insert timestamp asks `playheadSeconds` at the press, so the time is the present one, and `insertingTime` puts it at the end of the line with the caret, or on a line below a divider, a code block, a toggle or a table. A mark goes on all of the selected text, or off when all of it has the mark, and the bar shows it as on only then. Command-B, Command-I, Command-U, Shift-Command-S, Command-E and Command-K run the marks and the link on selected text. Pasted, dropped and sent text comes in as plain text without null characters. A writing skill whose answer was cut, failed or never completed gives the failed card without Accept. The card says On this Mac for a model on this Mac, and for Ollama and LM Studio only with a local address. An accepted suggestion replaces the text it was made from where that still stands once, and goes below the block otherwise. Copy link to block puts its anchor above a code block or a divider and never inside the code. Command-Shift-M still marks a moment through `MeetingMark`. Below a quote, callout, code block, toggle or table the mark gets a paragraph of its own through `addLine`, and the live and processing My notes panes use the same block editor. Markdown round-trips losslessly through the corpus tests.

The Action items heading carries the count of done tasks, a meter and the **By owner** and **In order** switch. By owner groups the tasks per person while the rest of the note stands above and below, drawn to read, and a click there or on a task goes to that place in the note. The saved Markdown keeps its order, the choice is kept in `notes.groupsTasksByOwner` for every note, and a note with search words or a citation opens in its own order. A note without a heading above its tasks has no switch. By owner the keyboard never goes to the note behind the items, and a mark or a block inserted there goes to the note itself. **Add action item** stands under the last task of the list in both orders.

`NotesEditorLayout` places what stands beside and over the text. The chips of a task end at the right side of the text, and with too little room for the words the chips of every task go on a line below. A suggestion card is measured and the page keeps that height free below its block, so the card never covers text, and a failed suggestion closes with Discard. Markdown the editor keeps as source, such as a table or a nested list, is drawn with `TranscriberMarkdownResponse` until the caret enters it. Raw HTML stays visible as source. The pages that hold the editor leave the margin the whole handle needs at every zoom, so the plus and the grip both show beside the hovered line. Under 44 points of margin only the grip shows, as the last resort, and its menu starts with Insert below. Ask in the bar hands over exactly the selected text and Ask about this block hands over the text of the block.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/notes-block-editor.swift` | Handler | line 2931: NotesBlockEditor is the single TextKit 2 notes block editor with its toolbar, selection bubble, panels and suggestion card |
| `native/sources/native-app/notes-block-document.swift` | Handler | line 973: NotesBlockDocument parses and serializes the lossless Markdown blocks, task metadata and editor presentation |
| `native/sources/native-app/notes-block-page.swift` | Handler | line 24: NotesBlockPage takes every typed edit and command into the notes without a view |
| `native/sources/native-app/notes-block-interactions.swift` | Handler | line 9: NotesBlockInteractions holds pure block moves, drops, conversions, marks, links and slash commands |
| `native/sources/native-app/notes-editor-layout.swift` | Handler | line 11: NotesEditorLayout holds the pure placement rules for the handle, the chips, the bar and the cards |
| `native/sources/native-app/notes-ai-suggestions.swift` | Handler | line 118: NotesSuggestionModel drives writing skills and summary previews through the app Ask configuration |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | Provides the notes block editor, local autosave status, page actions and action bar wiring |
| `native/sources/native-app/design-system/organisms/notes-toolbar.swift` | Shared | line 325: TranscriberNotesToolbar and NotesToolbarModel draw the floating selection toolbar and its More formatting overflow |
| `native/sources/native-app/design-system/molecules/block-handle.swift` | Shared | line 27: TranscriberBlockHandle draws the hover and focus insert and grip controls |
| `native/sources/native-app/design-system/atoms/drag-hand-cursor.swift` | Shared | `TranscriberDragHandCursorModifier` and `DragHandCursorOwner` show an open hand over the grip and a closed hand during its own drag, while the plus keeps the arrow |
| `native/sources/native-app/design-system/organisms/selection-bubble.swift` | Shared | line 84: TranscriberSelectionBubble and SelectionBubbleModel draw marks, Ask and writing skills |
| `native/sources/native-app/design-system/molecules/page-actions.swift` | Shared | line 46: TranscriberPageActions draws the always-visible page action row |
| `native/sources/native-app/design-system/tokens/notes-editor-metrics.swift` | Shared | line 9: NotesEditorMetrics holds the notes editor board geometry |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/notes-block-editor-tests.swift` | Automated test | Checks toolbar, handles, drag, block menu, slash inserter, selection bubble, suggestions, action items, page actions, undo, IME, VoiceOver, Reduce Motion and search highlight |
| `native/tests/transcriber-tests/drag-hand-cursor-tests.swift` | Automated test | Checks pointer states and cleanup and that only the grip takes the shared modifier |
| `native/tests/transcriber-tests/notes-editor-look-tests.swift` | Automated test | Checks the placement rules, the view by owner, the add row, drawn Markdown, the card room and where the keyboard goes |
| `native/tests/transcriber-tests/notes-block-editor-random-tests.swift` | Automated test | Runs the seeded page run and its named cases, and drives the editor beside the page through every menu command |
| `native/tests/transcriber-tests/notes-page-run.swift` | Automated test | Holds the random edits and commands and the checks that no word is lost, changed or out of reach |
| `native/tests/transcriber-tests/notes-page-cases.swift` | Automated test | Holds each edit that once changed other notes, with the notes it has to save |
| `native/tests/transcriber-tests/notes-markdown-corpus-tests.swift` | Automated test | Checks the byte-identical Markdown round trip and extensions |
| `native/tests/transcriber-tests/notes-block-editor-spike-tests.swift` | Automated test | Checks the TextKit 2 single-view engine capabilities |
| `native/tests/transcriber-tests/meeting-mark-moment-tests.swift` | Automated test | Checks the clock prefix of a mark, its zero padding, its time zone and the new line it starts |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/rich-text-editor.md`
- Origin: fork-changed (live-meeting-layout)

Related references:
- [meeting-notes.md](meeting-notes.md) - Edits the notes stored with a meeting
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
