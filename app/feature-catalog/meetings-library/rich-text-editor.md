---
title: "Rich text notes editor"
description: "The mode-based rich text notes editor is replaced by the always-editable notes block editor with the persistent Notes toolbar, block handles, selection bubble and action panel menus."
trigger_phrases:
  - "rich text notes editor"
  - "markdown notes editor"
  - "notes block editor"
  - "notes toolbar"
  - "block handle"
version: 1.0.0.0
---
---

# Rich text notes editor

## 1. OVERVIEW

The rich text notes editor shows Markdown as styled text and applies heading, bold, bullet and checkbox commands.

The user edits notes with it in the meeting detail view.

---

## 2. HOW IT WORKS

The earlier mode-based rich text editor and its `Edit notes` edit mode are retired. The notes surface is the always-editable notes block editor built on one TextKit 2 text view (`NSTextStorage` via `NSTextContentStorage` with `NSTextLayoutManager`) and the pure `NotesBlockDocument`. Clicking any block places the caret, typing autosaves locally and the footer reads `Saved on this Mac` after the local store reads back. The persistent `MuesliNotesToolbar` with `NotesToolbarModel` holds Undo, Redo, the block-type dropdown through `MuesliActionPanel`, the inline marks, the block commands, Insert timestamp, Improve and Ask, with the compact `More formatting` overflow at the narrow column. Hover and focus reveal `MuesliBlockHandle` with `+` and the grip for the block action menu and drag preview, the selection bubble carries marks and writing skills, and every menu uses the shared `MuesliActionPanel` with no native menus. Typing `/` in an empty block opens the slash inserter, the block-type dropdown lists the block types, the toolbar and bubble Link commands open the URL entry, dragging the grip moves blocks and reassigns task owners, dropping a task on an unassigned task or choosing Unassigned clears its owner, and Reduce Motion snaps editor motion. Rich-text paste stays in its block under the block identity, split block runs keep every same-id fragment in the saved model, and rendered typing and deletions shift inline marks with their characters. Command-Shift-M still marks a moment through `MeetingMark`, and the live and processing My notes panes use the same block editor. Markdown round-trips losslessly through the corpus tests.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/notes-block-editor.swift` | Handler | line 1870: NotesBlockEditor is the single TextKit 2 notes block editor with its toolbar, selection bubble, panels and suggestion card |
| `muesli-native/sources/muesli-native-app/notes-block-document.swift` | Handler | line 792: NotesBlockDocument parses and serializes the lossless Markdown blocks, task metadata and editor presentation |
| `muesli-native/sources/muesli-native-app/notes-block-interactions.swift` | Handler | line 9: NotesBlockInteractions holds pure block moves, drops, conversions, marks, links and slash commands |
| `muesli-native/sources/muesli-native-app/notes-ai-suggestions.swift` | Handler | line 101: NotesSuggestionModel drives writing skills and summary previews through the app Ask configuration |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | Provides the notes block editor, local autosave status, page actions and action bar wiring |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-notes-toolbar.swift` | Shared | line 232: MuesliNotesToolbar and NotesToolbarModel draw the persistent notes toolbar and compact overflow |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-block-handle.swift` | Shared | line 27: MuesliBlockHandle draws the hover and focus insert and grip controls |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-selection-bubble.swift` | Shared | line 82: MuesliSelectionBubble and SelectionBubbleModel draw marks, Ask and writing skills |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-page-actions.swift` | Shared | line 43: MuesliPageActions draws the always-visible page action row |
| `muesli-native/sources/muesli-native-app/design-system/tokens/muesli-notes-editor-metrics.swift` | Shared | line 9: NotesEditorMetrics holds the notes editor board geometry |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/notes-block-editor-tests.swift` | Automated test | Checks toolbar, handles, drag, block menu, slash inserter, selection bubble, suggestions, action items, page actions, undo, IME, VoiceOver, Reduce Motion and search highlight |
| `muesli-native/tests/muesli-tests/notes-markdown-corpus-tests.swift` | Automated test | Checks the byte-identical Markdown round trip and extensions |
| `muesli-native/tests/muesli-tests/notes-block-editor-spike-tests.swift` | Automated test | Checks the TextKit 2 single-view engine capabilities |
| `muesli-native/tests/muesli-tests/meeting-mark-moment-tests.swift` | Automated test | Checks the clock prefix of a mark, its zero padding, its time zone and the new line it starts |

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/rich-text-editor.md`
- Origin: fork-changed (live-meeting-layout)

Related references:
- [meeting-notes.md](meeting-notes.md) - Edits the notes stored with a meeting
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
