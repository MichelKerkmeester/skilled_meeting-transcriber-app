---
title: "Checklist: notes block editor"
description: "The working checklist for phase 012: what must be true before the always-editable notes block editor is called done, and how each line is proven."
trigger_phrases:
  - "notes block editor checklist"
  - "always editable notes checklist"
  - "notes toolbar checklist"
importance_tier: "important"
contextType: "general"
---

# Checklist: notes block editor

One line per thing that has to be true before packet 012 closes. A line is ticked only when the command or check beside it ran and its output was read. The packet is planned and every box starts open. The work lands locally on the build lane after 001, never pushed and never installed, and the manual and VoiceOver checks in the running app stay for the operator.

## Approved boards

- [x] CHK-001 The Editor board is built: always-editable notes with caret in any block and no edit mode, the persistent 40 point toolbar in the 760 point column, 720 point prose, decision time pills, Action items header with progress meter and the 38 point footer with `Notes`, `Saved on this Mac`, `Copy notes` `⇧⌘C`, `Ask` `⌘J` and `Actions` `⌘K`. Met when built: render `04p-notes-editor-1440`, `NotesBlockEditorTests.clickAnywhereStartsEditing`, `toolbarCommandsDriveBlocks`, `localAutosaveShowsSavedStatus`.
- [x] CHK-002 The Drag board is built: hover and focus handles, 660 point tilted drag preview, source dimming, 2 point drop line with dot, `Assign to Jordan Vale` pill, auto-scroll, Escape cancel and cross-owner drop in one undo step keeping due date and source link. Met when built: render `04q-notes-drag-1440`, `NotesBlockEditorTests.hoverAndFocusRevealBlockHandles`, `dragShowsDropIndicatorAndAssignLabel`, `crossOwnerTaskDropIsOneUndoStep`.
- [x] CHK-003 The Block board is built: 268 point block action `TranscriberActionPanel` with Search actions and all rows, 224 point Turn into second panel with More types, block selected plate, Duplicate, Move to, Copy link to block, Delete, Ask about this block and Improve. Met when built: render `04r-notes-block-menu-1440`, `NotesBlockEditorTests.blockActionMenuUsesActionPanel`, `turnIntoAndMoreTypesConvertBlock`, `moveToKeyboardMovesBlock`.
- [x] CHK-004 The Slash board is built: slash trigger, 486 point two-column `TranscriberActionPanel` with Search blocks, Meeting, Text, Lists and Other blocks groups, exact rows and badges, filter, keyboard navigation and insert commands including timestamp, owner task and transcript quote. Met when built: render `04s-notes-slash-1440`, `NotesBlockEditorTests.slashInserterUsesActionPanel`, `slashInsertTimestampAndTranscriptQuote`.
- [x] CHK-005 The Select board is built: 460 point selection bubble with block type, marks, Ask and Improve writing, Proofread, Shorten and Make action item, selection plate, mark toggles in one undo step and Link entry. Met when built: render `04t-notes-select-1440`, `NotesBlockEditorTests.selectionBubbleFormatsSelection`, `selectionMarksToggleInOneUndoStep`, `makeActionItemFromSelection`.
- [x] CHK-006 The Review board is built: 696 point suggestion card with skill title, `Ask · On this Mac`, proposal text, Discard and Accept, Accept replacing only the selection in one undo step, Discard preserving the original, Escape and Return rules, and focus return. Met when built: render `04u-notes-review-1440`, `NotesBlockEditorTests.suggestionAcceptReplacesSelectionOnly`, `suggestionDiscardKeepsOriginal`, `suggestionUsesAskOnThisMacModel`, `regenerateSummaryPreviewsInCard`.
- [x] CHK-007 The Tasks board is built: task rows with owner, due and timestamp chips, chip editing through `TranscriberActionPanel`, owner group headers with counts, collapse, progress meter, per-group add rows inheriting the owner, flat and grouped presentations and timestamp seek. Met when built: render `04v-notes-tasks-1440`, `NotesBlockEditorTests.actionItemChipsEditInPlace`, `ownerGroupsDeriveFromTasks`, `flatAndGroupedTaskPresentations`, `timestampLinkSeeksPlayer`.
- [x] CHK-008 The Narrow board is built: 68 point rail, 624 point content and toolbar, `More formatting` overflow with every hidden command reachable, shortened `Regenerate` while all page actions stay visible, fitting action bar, wrapping or truncating chips and no horizontal scroll at 740 and 520 points. Met when built: render `04w-notes-narrow-740`, `NotesBlockEditorTests.narrowLayoutFitsWithoutHorizontalScroll`, `compactToolbarOverflowKeepsAllCommands`.
- [x] CHK-009 The Actions board is built: 48 point `TranscriberPageActions` rows, transcript header actions, find row with `All speakers` and `Follow playback`, 42 point result rows, 38 point footers, `Add to notes` transcript quote insert, and the All meetings header, search row, view switch, rows and footer. Met when built: render `04x-notes-actions-840`, `NotesBlockEditorTests.pageActionsStayVisibleBesideTabs`, `transcriptActionBarPattern`, `meetingsListActionBarPattern`.

## Engine, Markdown round trip and accessibility

- [x] CHK-010 The TextKit 2 single-view engine decision is recorded with the rejected per-block stack and the riskiest part (Markdown, source links and selection through cross-block edits and undo), and the spike task ran first with its result in `scratch/engine-spike.md`. Met when built: `scratch/engine-spike.md`, `NotesBlockEditorSpikeTests` in both gate logs.
- [x] CHK-011 Markdown round trip is lossless for every fixture note, template output, raw fallback, line ending case and unmodeled construct, edits change only their slice and the color and block anchor extensions round-trip. Met when built: `NotesMarkdownCorpusTests` in both gate logs.
- [x] CHK-012 Undo and redo across blocks covers typing, marks, block conversions, chips, add, remove, duplicate, delete, slash inserts, cross-owner moves, suggestion Accept, summary Accept and link insertion in one undo step each with selection restored. Met when built: `NotesBlockEditorTests.undoRedoAcrossBlocks`, `crossOwnerTaskDropIsOneUndoStep`.
- [x] CHK-013 IME composition survives block styling, toolbar commands and autosave until commit. Met when built: `NotesBlockEditorTests.imeCompositionSurvivesStylingAndAutosave`.
- [x] CHK-014 VoiceOver exposes block roles, content, handles, chips, menus, suggestion card and spoken move announcements with a keyboard alternative to drag. Met when built: `NotesBlockEditorTests.voiceOverLabelsCoverBlocksHandlesAndDrag` and operator rows in `scratch/manual.md`.
- [x] CHK-015 Reduce Motion snaps handle and bubble reveals, panel fades, preview tilt, reorder, suggestion card and scroll without changing function. Met when built: `NotesBlockEditorTests.reduceMotionSkipsAnimations`.
- [x] CHK-016 Always-editable notes have no edit mode or `Edit notes` action for notes, the old `markdown-rich-text-editor.swift` is gone, and AI notes and My notes still save to their own source. Met when built: done-check leg 4, `NotesBlockEditorTests.clickAnywhereStartsEditing`, `notesPreviewUsesRemain`.

## Search highlight and operator rules

- [x] CHK-017 The notes search target uses 011's `TranscriberSearchHighlight`, `searchHighlight` role and `TranscriberMatchCount` wording, 012 adds no private tint helper, and selection plate, citation range and playback row tint stay separate states. Met when built: `NotesBlockEditorTests.notesSearchUsesSharedHighlight`, `selectionPlateIsSeparateFromSearchHighlight`, done-check leg 4.
- [x] CHK-018 Every dropdown, picker, menu, submenu and popover on a changed surface goes through `TranscriberActionPanel` or `TranscriberMenuTrigger`, with no native menu, picker, pop-up button or context menu added. Met when built: done-check leg 5.
- [x] CHK-019 New values are theme roles or `NotesEditorMetrics`, the manifest and tokens export are in sync and the raw-literal ratchet holds or falls. Met when built: done-check leg 6, `DesignSystemConventionTests`, `DesignTokenExportTests`.
- [x] CHK-020 Dark only, local only, invented fixtures only, no real names, email addresses or copied reference images in tracked files, and no em dash or semicolon in prose, docs, notes or copy. Met when built: done-check legs 5 and 7.
- [x] CHK-021 Code comments explain the durable why only and name no packet, task, requirement or acceptance id. Met when built: done-check leg 5, Mistral comments review.

## Design system, docs and renders

- [x] CHK-022 `TranscriberNotesToolbar` with `NotesToolbarModel`, `TranscriberSelectionBubble` with `SelectionBubbleModel`, `TranscriberBlockHandle` and `TranscriberPageActions` exist in the design system with tests, plus the updates to `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar` and `TranscriberTimeLink`. Met when built: done-check leg 4, `DesignSystemManifestTests`, `NotesBlockEditorTests`.
- [x] CHK-023 `components.json` lists every new and changed component with valid axes, slots and models, zero parity and unlisted findings, and each has a component folder page with the five headings, a README five-heading entry with linked references and HTML anchors `notes-toolbar`, `selection-bubble`, `block-handle` and `page-actions`. Met when built: done-check leg 6, `DesignSystemManifestTests`, `DesignSystemCatalogTests`.
- [x] CHK-024 `tokens.json` matches the theme golden export, `NotesEditorMetrics` holds the board geometry and `styles/mapping.md` stays in sync. Met when built: done-check leg 6, `DesignTokenExportTests`, `TranscriberTokenTierTests`, `TranscriberModeStyleTests`.
- [x] CHK-025 `app/design-system/DESIGN.md` records the TextKit 2 engine decision, Markdown mapping and round trip, notes toolbar, selection bubble, block handle, page actions, action item row, action bar, action panel block and slash modes, search highlight separation, motion including Reduce Motion and dark theme rules. Met when built: done-check leg 6.
- [x] CHK-026 Product docs, feature catalog, manual testing playbook, changelog, architecture and source READMEs name the notes block editor, and the four checkers keep their baselines (catalog violations at most 40, playbook 0, convention 0, README images PASS). Met when built: done-check leg 7.
- [x] CHK-027 The nine authored-size renders exist, are indexed in `index.md` and `contact-sheet.html`, and `check_set.py` with plain python3 prints `RESULT: PASS`. Met when built: done-check leg 8.
- [x] CHK-028 `scratch/side-by-side.md` records one Pass row each for Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions with board and render paths. Met when built: done-check leg 8.

## Build, gates, packet and Mistral reviews

- [x] CHK-029 Build prints the fork ok line and `build exit=0` under a bound head. Met when built: done-check leg 2.
- [x] CHK-030 Two full gate runs pass with zero failures, equal counts and a count at or above the recorded baseline, never below 3182 tests, with the three new suites passed. Met when built: done-check leg 3.
- [x] CHK-031 `scripts/done-check.sh` has no automated FAIL, with only the operator manual and VoiceOver rows open. Met when built: done-check leg 10.
- [x] CHK-032 `validate.sh <folder> --strict --no-recursive` prints `RESULT: PASSED`. Met when built: `scratch/validate.log`.
- [x] CHK-033 The packet holds `spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `checklist.md`, `description.json`, `graph-metadata.json`, `scripts/done-check.sh` and `implementation-summary.md`, and no image or email address is tracked in the packet. Met when built: done-check leg 7.
- [x] CHK-034 Mistral review of component architecture is recorded in `scratch/mistral-architecture-review.md` with verdict PASS and every finding closed. Met when built: task T042 evidence.
- [x] CHK-035 Mistral review of code style following `sk-code` is recorded in `scratch/mistral-style-review.md` with verdict PASS and every finding closed. Met when built: task T043 evidence.
- [x] CHK-036 Mistral review of code comments is recorded in `scratch/mistral-comments-review.md` with verdict PASS and every finding closed. Met when built: task T044 evidence.
- [ ] CHK-037 Manual and VoiceOver rows in `scratch/manual.md` are the operator's, checked in the installed app when nothing is recording. Open: deferred to the operator.
- [x] CHK-038 Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Met when built: done-check leg 5 and renders `04p-notes-editor-1440`, `04w-notes-narrow-740` and `04x-notes-actions-840`.
- [x] CHK-039 The nine board ledger rows for Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions are written into `../board-ledger.json`, set equal to the nine approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision. Met when built: done-check leg 9.
