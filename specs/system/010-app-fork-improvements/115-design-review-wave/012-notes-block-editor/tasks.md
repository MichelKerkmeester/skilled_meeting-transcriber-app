---
title: "Tasks: Phase 012: notes block editor"
description: "Ordered tasks for the always-editable notes block editor: setup and engine spike first, the design-system foundation and lossless Markdown model, the block editor surfaces and action bars, design-system and product docs, nine authored-size renders, build, two gates, done-check, validation and the three Mistral reviews of component architecture, code style and comments."
trigger_phrases:
  - "notes block editor tasks"
  - "always editable notes tasks"
  - "notes toolbar tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 012: notes block editor

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed with evidence |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`.

Let `A` be `app/muesli-native`, `T` be `app/muesli-native/tests/muesli-tests`, `DS` be `app/design-system`, `C` be `app/muesli-native/sources/muesli-native-app` and `PKT` be `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup, engine spike and design-system foundation

- [ ] T001 Read the nine approved boards in `proposals/astra-2026-12-19/notes-editor/`, `DESIGN-NOTES.md`, the six operator reference images for direction only, `amendments.md` section A7, the parent call-site ledger, 011's landed shared names and 001's landed meeting page names, and record the build head, gate test count and four checker outputs in `PKT/scratch/baseline.md` and the landed APIs plus the integrator-agreed 38 point `MuesliActionBar` footer height in `PKT/scratch/011-001-api.md` (`PKT/scratch/`). Verify: `test -s PKT/scratch/baseline.md && test -s PKT/scratch/011-001-api.md` exits 0 and `git status --short` prints nothing before the first code edit.
- [ ] T002 Run the TextKit 2 single-view spike first in `C/notes-block-editor.swift` with `T/notes-block-editor-spike-tests.swift` covering one `NSTextView` with `NSTextLayoutManager` and `NSTextContentStorage`, block styling ranges, continuous selection across blocks, marked-text composition during styling, one undo group for a cross-block move, serialization round trip, accessibility attributes, Reduce Motion behavior and layout time on `SampleLibrary.fullMarkdownNotes`, and record the engine decision, rejected per-block stack and riskiest part in `PKT/scratch/engine-spike.md` (`C/notes-block-editor.swift`, `T/notes-block-editor-spike-tests.swift`, `PKT/scratch/engine-spike.md`). Verify: `rg -n 'NSTextLayoutManager|NSTextContentStorage' C/notes-block-editor.swift` prints at least one line and `rg -ni 'TextKit 2|riskiest' PKT/scratch/engine-spike.md` prints at least two lines.
- [ ] T003 Add `NotesEditorMetrics` with the board geometry from spec section 8 default 10, add any missing semantic theme role to `MuesliPalette` and `MuesliTheme`, update `DS/styles/mapping.md` and export `DS/tokens/tokens.json` through the token export test (`C/design-system/tokens/muesli-notes-editor-metrics.swift`, `muesli-theme.swift`, `muesli-palette.swift`, `DS/tokens/tokens.json`, `DS/styles/mapping.md`). Verify: `rg -n 'toolbarHeight[^0-9]*40|toolbarWidth[^0-9]*760|blockMenuWidth[^0-9]*268|slashPanelWidth[^0-9]*486|selectionBubbleWidth[^0-9]*460|suggestionCardWidth[^0-9]*696|taskOwnerChipWidth[^0-9]*120|taskDueChipWidth[^0-9]*90|dragPreviewWidth[^0-9]*660|handleStripWidth[^0-9]*46' C/design-system/tokens/muesli-notes-editor-metrics.swift` prints ten lines.
- [ ] T004 Build `MuesliBlockHandle` as a molecule with `+` Insert block and grip controls, 28 point height, 0 by 3 point padding, 6 point corner, hover and focus visibility, selected fill while active, drag source callbacks and accessible labels (`C/design-system/molecules/muesli-block-handle.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct MuesliBlockHandle' C/design-system/molecules/muesli-block-handle.swift` prints one line and `rg -n 'func hoverAndFocusRevealBlockHandles' T/notes-block-editor-tests.swift` prints one line.
- [ ] T005 Build `MuesliNotesToolbar` as a tier 2 organism with `NotesToolbarModel` covering Undo, Redo, block-type dropdown through `MuesliActionPanel`, Bold, Italic, Underline, Strikethrough, Inline code, Link, Bulleted list, Numbered list, To-do, Quote, Callout, Divider, Insert timestamp, Improve and Ask, with active and disabled states, keyboard traversal and the 624 point `More formatting` overflow panel (`C/design-system/organisms/muesli-notes-toolbar.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct MuesliNotesToolbar|struct NotesToolbarModel' C/design-system/organisms/muesli-notes-toolbar.swift` prints two lines and `rg -n 'func toolbarCommandsDriveBlocks|func compactToolbarOverflowKeepsAllCommands' T/notes-block-editor-tests.swift` prints two lines.
- [ ] T006 Build `MuesliSelectionBubble` as a tier 2 organism with `SelectionBubbleModel` covering the 460 point bubble, block-type dropdown through `MuesliActionPanel`, Bold, Italic, Underline, Strikethrough, Inline code, Link, Ask and the skills Improve writing, Proofread, Shorten and Make action item, with reduced-motion anchoring and keyboard reach (`C/design-system/organisms/muesli-selection-bubble.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct MuesliSelectionBubble|struct SelectionBubbleModel' C/design-system/organisms/muesli-selection-bubble.swift` prints two lines and `rg -n 'func selectionBubbleFormatsSelection' T/notes-block-editor-tests.swift` prints one line.
- [ ] T007 Build `MuesliPageActions` for the always-visible 48 point title row with trailing labelled action buttons, and update `MuesliActionBar` with the saved status treatment and footer key caps on the shared 38 point height, keeping the existing `design-system/organisms/muesli-action-bar.swift` path and tier 1 manifest entry (`C/design-system/molecules/muesli-page-actions.swift`, `C/design-system/organisms/muesli-action-bar.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct MuesliPageActions' C/design-system/molecules/muesli-page-actions.swift` prints one line, `rg -n 'static let height: CGFloat = 38' C/design-system/organisms/muesli-action-bar.swift` prints one line and `rg -n 'func pageActionsStayVisibleBesideTabs' T/notes-block-editor-tests.swift` prints one line.
- [ ] T008 Update `MuesliActionItemRow` with the editable block variant: 40 point row, 120 point owner chip with 18 point avatar and chevron, 90 point due chip with calendar glyph, timestamp chip, owner and due menus through `MuesliActionPanel`, checked styling and Markdown metadata tests, and update `MuesliTimeLink` for the notes player seek role (`C/design-system/molecules/muesli-action-item-row.swift`, `C/design-system/atoms/muesli-time-link.swift` or the 001 landed file, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'taskOwnerChipWidth|taskDueChipWidth|MuesliActionPanel' C/design-system/molecules/muesli-action-item-row.swift` prints at least one line and `rg -n 'func actionItemChipsEditInPlace|func timestampLinkSeeksPlayer' T/notes-block-editor-tests.swift` prints two lines.
- [ ] T009 Extend `MuesliActionPanel` and add its shared models for the block action menu (Search actions, Turn into, Color, More types, Duplicate, Move to, Copy link to block, Delete, Ask about this block, Improve) and the two-column slash inserter (Search blocks, Meeting, Text, Lists and Other blocks groups, Action item for and Insert from transcript submenus) with keyboard navigation, filter and focus return (`C/design-system/organisms/muesli-action-panel.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func blockActionMenuUsesActionPanel|func slashInserterUsesActionPanel|func turnIntoAndMoreTypesConvertBlock' T/notes-block-editor-tests.swift` prints three lines.
- [ ] T010 Build the pure `NotesBlockDocument` model in `notes-block-document.swift`: block parse and serialize, headings 1 to 3, bullets, numbers, tasks, quotes, callouts, dividers, code fences, toggles, inline marks and links, color spans, block anchors, exact source slices for every unmodeled construct, task metadata `@owner(slug)`, `@due(YYYY-MM-DD)` and `[mm:ss](#t=seconds)`, slug and display helpers, owner groups, group order and progress (`C/notes-block-document.swift`, `T/notes-markdown-corpus-tests.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct NotesBlockDocument|struct NotesBlock|struct NotesTaskMetadata' C/notes-block-document.swift` prints three lines.
- [ ] T011 Write `NotesMarkdownCorpusTests` in `T/notes-markdown-corpus-tests.swift` proving byte-identical serialize(parse) and idempotence over `SampleLibrary.longNotes`, `fullMarkdownNotes`, `notes`, empty notes, legacy editor output, template outputs `MeetingTemplatesPageLogic.starterSkeleton()` and `MeetingTemplatesPageLogic.skeletonFromPromptHeadings(_:)` over `SampleLibrary.headedTemplatePrompt`, the structured and prompt-only previews, raw transcript fallback notes, CRLF, trailing newline variants, setext headings, tables, nested and loose lists, tilde and backtick fences, raw HTML, images, escaped pipes, hard breaks, `***` and `___` rules and mixed bullet markers, plus edits changing only the edited slice and the color span and block anchor extensions (`T/notes-markdown-corpus-tests.swift`). Verify: `rg -n '@Suite\("Notes Markdown corpus"\)|func roundTripsFixtureNotes|func roundTripsTemplateOutputs|func unknownBlocksRoundTripByteForByte|func editsChangeOnlyEditedSlice|func extensionsRoundTrip' T/notes-markdown-corpus-tests.swift` prints five lines.
- [ ] T012 Build `NotesBlockInteractions` in `C/notes-block-interactions.swift` for block moves, same-group reorder, cross-owner task drops that update owner and order in one edit and keep due and source link, Move to targets, Duplicate, Delete, block anchor links, color and Turn into conversions, slash insert intents, chip edits, mark toggles and link wrapping, with unit tests (`C/notes-block-interactions.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'struct NotesBlockInteractions' C/notes-block-interactions.swift` prints one line and `rg -n 'func crossOwnerTaskDropIsOneUndoStep|func moveToKeyboardMovesBlock' T/notes-block-editor-tests.swift` prints two lines.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Block editor implementation and action bars

- [ ] T013 Replace the spike skeleton with the real `NotesBlockEditor`: one TextKit 2 text view drawing styled blocks, inline marks, task checkboxes and chips, headings, lists, quotes, callouts, toggles, code and dividers, caret and selection across blocks, click anywhere to edit, caret restoration, and the editor overlay geometry for handles, drop indicator, selection bubble and suggestion card (`C/notes-block-editor.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func clickAnywhereStartsEditing|func continuousSelectionAcrossBlocks|func markedTextSurvivesBlockStyling' T/notes-block-editor-tests.swift` prints three lines.
- [ ] T014 Wire the block editor into `meeting-detail-view.swift` for finished, note-only, recording and processing notes, remove the notes edit-mode state and `Edit notes` action for notes, retire the notes edit action in `C/meeting-detail-chrome.swift` and the `Edit notes` row in `C/shortcuts-table-layout.swift` while keeping transcript editing as `Edit transcript`, keep the AI notes and My notes source switch saving to the right source, delete `C/markdown-rich-text-editor.swift`, move its zoom tests into the block editor suite, keep `MeetingNotesView` for read-only previews and other hosts, and update `C/meeting-notes-view.swift` and `C/markdown-inline-parser.swift` as needed (`C/meeting-detail-view.swift`, `C/meeting-detail-chrome.swift`, `C/shortcuts-table-layout.swift`, `C/meeting-notes-view.swift`, `C/markdown-rich-text-editor.swift`, `T/notes-block-editor-tests.swift`). Verify: `test ! -e C/markdown-rich-text-editor.swift` exits 0 and `rg -n 'MarkdownRichTextEditor|isEditingNotes|"Edit notes"' C` prints no lines and `rg -n 'NotesBlockEditor\(' C/meeting-detail-view.swift` prints at least one line.
- [ ] T015 Wire local autosave and saved status: edits update the local draft at once, persist through the existing local save path with debounce and readback, show `Saving` while pending and `Saved on this Mac` after persistence, flush on tab switch, meeting switch, focus loss and termination, and keep everything local (`C/meeting-detail-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'Saved on this Mac' C` prints at least one line and `rg -n 'func localAutosaveShowsSavedStatus' T/notes-block-editor-tests.swift` prints one line.
- [ ] T016 Wire `MuesliNotesToolbar` above the notes document with the block-type dropdown through `MuesliActionPanel`, Undo and Redo availability, inline marks, block commands, Improve and Ask, the active states, the 624 point `More formatting` overflow and keyboard focus order, and apply `MuesliActionBar` with saved status and `Copy notes` `⇧⌘C`, `Ask` `⌘J` and `Actions` `⌘K` (`C/meeting-detail-view.swift`, `C/notes-block-editor.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'MuesliNotesToolbar\(' C` prints at least one line and `rg -n 'func compactToolbarOverflowKeepsAllCommands' T/notes-block-editor-tests.swift` prints one line.
- [ ] T017 Build the hover and focus handle flow with `MuesliBlockHandle`: reveal on hover or keyboard focus, `+` opens the same slash inserter, grip opens the block action menu, drag lifts the tilted preview, dims the source, draws the 2 point drop indicator with its dot, shows `Assign to <Owner>` across owners, auto-scrolls near edges, cancels on Escape, resolves the drop to the nearest boundary and commits cross-owner task moves in one undo step (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func hoverAndFocusRevealBlockHandles|func dragShowsDropIndicatorAndAssignLabel|func crossOwnerTaskDropIsOneUndoStep' T/notes-block-editor-tests.swift` prints three lines.
- [ ] T018 Wire every block action from the grip menu: Turn into subpage and More types (Text, H1 to H3, Bulleted list, Numbered list, To-do, Quote, Callout, Code block, Toggle, Divider), Color with the `<span data-color="amber">` extension and theme choices, Duplicate, Move to from the menu and `⇧⌘M` with keyboard targets, Copy link to block writing the `<a id="b7"></a>` anchor and local copied link, Delete, Ask about this block and Improve, with focus return and one undo step each (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `C/meeting-detail-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func blockActionMenuUsesActionPanel|func turnIntoAndMoreTypesConvertBlock|func moveToKeyboardMovesBlock' T/notes-block-editor-tests.swift` prints three lines.
- [ ] T019 Build the slash inserter flow: `/` in an empty block and `+` open the same panel, live `Search blocks` filter, two-column groups, arrow and Return navigation, Escape clearing the slash text, subtitle and key-cap rows, `Insert timestamp` at playhead or clock mark, `Action item for…` owner choice and task insertion, `Insert from transcript` searchable excerpt picker and quote insert with seek link, and Quote, Callout, Code block, Toggle, Divider, headings, lists and tasks (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `C/design-system/organisms/muesli-action-panel.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func slashInserterUsesActionPanel|func slashInsertTimestampAndTranscriptQuote' T/notes-block-editor-tests.swift` prints two lines and `rg -n 'Search blocks' C` prints at least one line.
- [ ] T020 Wire `MuesliSelectionBubble`: selection detection and anchoring, block-type button, Bold, Italic, Underline, Strikethrough, Inline code and Link toggles in one undo step while keeping selection, active mark states, Link entry with shared field style and URL validation, Escape dismissal, and `Make action item` creating a task block that inherits the owner inside an owner group (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func selectionBubbleFormatsSelection|func selectionMarksToggleInOneUndoStep|func makeActionItemFromSelection' T/notes-block-editor-tests.swift` prints three lines.
- [ ] T021 Build `NotesSuggestionModel` and the Ask adapter: skill requests for Improve writing, Proofread, Shorten and block Improve, existing Ask model configuration with an on-device label `Ask · On this Mac` or the provider label, pending and error notices with Retry, the 696 point suggestion card with Discard and Accept where Accept replaces only the selection or target block in one undo step, Discard preserving the original, Escape and Return rules, page Ask opening the meeting chat, toolbar Ask using the block or selection scope, and regenerated summaries previewing in the same card before replacing formatted notes with the existing snapshot kept (`C/notes-ai-suggestions.swift`, `C/notes-block-editor.swift`, `C/meeting-detail-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func suggestionAcceptReplacesSelectionOnly|func suggestionDiscardKeepsOriginal|func suggestionUsesAskOnThisMacModel|func regenerateSummaryPreviewsInCard' T/notes-block-editor-tests.swift` prints four lines and `rg -n 'Ask · On this Mac' C` prints at least one line.
- [ ] T022 Wire action item blocks with editable chips, owner and due menus through `MuesliActionPanel`, checkbox toggling, owner group headers with disclosure, counts and progress meter, per-group `+ Add item for <firstName>` rows inheriting the owner, `+ Add action item` flat row, flat and grouped presentations derived from tasks with the `Group by owner` action menu entry and slash entry, checked styling, and timestamp chips and links seeking the saved recording player (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `C/design-system/molecules/muesli-action-item-row.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func actionItemChipsEditInPlace|func ownerGroupsDeriveFromTasks|func flatAndGroupedTaskPresentations|func timestampLinkSeeksPlayer' T/notes-block-editor-tests.swift` prints four lines and `rg -n 'Add item for' C` prints at least one line.
- [ ] T023 Route the notes search target into the block editor through 011's `MuesliSearchHighlight`, `searchHighlight` role and `MuesliMatchCount` wording, keep selection plate, citation range and playback row tint as separate states, add no private tint helper, and test shared highlight ranges, count wording and state separation (`C/notes-block-editor.swift`, `C/meeting-detail-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func notesSearchUsesSharedHighlight|func selectionPlateIsSeparateFromSearchHighlight' T/notes-block-editor-tests.swift` prints two lines and `rg -n 'SearchExcerptHighlight|highlightTerms|snippetText|MeetingChatView\.highlighted' C/notes-block-editor.swift C/notes-block-document.swift C/notes-block-interactions.swift` prints no lines.
- [ ] T024 Apply `MuesliPageActions` beside the meeting Notes and Transcript tabs with `Template`, `Regenerate summary`, `Copy`, `Export` and `Ask` in place of the old `Edit notes` action, and build the transcript tab action bar pattern from board 9 with `Transcript`, `Add to notes`, `Copy`, `Export`, `Ask`, the find row with `All speakers` through `MuesliActionPanel` and `Follow playback`, the 42 point result rows with time chip, avatar, 92 point speaker column and message, the saved footer actions and `Add to notes` inserting a quote excerpt with seek link (`C/meeting-detail-view.swift`, `C/design-system/molecules/muesli-page-actions.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func pageActionsStayVisibleBesideTabs|func transcriptActionBarPattern' T/notes-block-editor-tests.swift` prints two lines and `rg -n 'Add to notes' C/meeting-detail-view.swift` prints at least one line.
- [ ] T025 Apply the All meetings list action bar pattern from board 9 in `meetings-view.swift` through the integrator with child 008: `MuesliPageActions` header with `All meetings`, `New folder`, `Move`, `Copy notes`, `Export` and `Ask`, search row with `Search meetings and folders…`, `Last meeting` through `MuesliActionPanel` and the Grid, List and Panel view switch, 42 point meeting rows with folder chip, avatar stack, time and duration, and the 38 point footer with `All meetings`, `Open meeting` `↵`, `Ask` `⌘J` and `Actions` `⌘K`, preserving 008's board contracts where they do not conflict (`C/meetings-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func meetingsListActionBarPattern' T/notes-block-editor-tests.swift` prints one line and `rg -n 'MuesliPageActions\(' C/meetings-view.swift` prints at least one line.
- [ ] T026 Build the narrow layout at 740 and 520 points: 624 point content and toolbar, compact `More formatting` overflow, shortened `Regenerate` page action while all five page actions stay visible, saved action bar fitting without clipping, right-aligned decision timestamps, fixed chips with text wrapping or truncation and no horizontal scroll (`C/notes-block-editor.swift`, `C/meeting-detail-view.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func narrowLayoutFitsWithoutHorizontalScroll' T/notes-block-editor-tests.swift` prints one line and `rg -n 'More formatting' C` prints at least one line.
- [ ] T027 Implement and test undo and redo across blocks through one undo manager, IME marked-text preservation through styling and autosave, VoiceOver roles and labels for blocks, handles, chips, menus, suggestion card and drag move announcements, and Reduce Motion snapping for handle, bubble, panel, preview, reorder and auto-scroll motion (`C/notes-block-editor.swift`, `C/notes-block-interactions.swift`, `T/notes-block-editor-tests.swift`). Verify: `rg -n 'func undoRedoAcrossBlocks|func imeCompositionSurvivesStylingAndAutosave|func voiceOverLabelsCoverBlocksHandlesAndDrag|func reduceMotionSkipsAnimations' T/notes-block-editor-tests.swift` prints four lines.
- [ ] T028 Update existing notes tests for blocks, retire the mode-based editor tests and register the new suites: move zoom coverage, update `meeting-notes-inline-markdown-tests.swift`, `meeting-notes-checkbox-tests.swift`, `meeting-notes-markdown-block-tests.swift`, `meeting-notes-switch-tests.swift`, `meeting-chat-notes-action-tests.swift`, `meeting-detail-chrome-tests.swift`, `shortcuts-table-layout` expectations for `Edit transcript`, delete `markdown-editor-zoom-tests.swift` after its coverage moves, update `screenshot-reference-render-tests.swift` for the block editor and add `NotesBlockEditorTests`, `NotesMarkdownCorpusTests` and `NotesBlockEditorSpikeTests` to `scripts/fork.sh` `TEST_FILTERS` (`T/`, `scripts/fork.sh`). Verify: `awk '/^readonly TEST_FILTERS=\(/{f=1,next} f&&/^\)/{f=0} f{gsub(/[[:space:]]/,""),print}' scripts/fork.sh | grep -Ec 'NotesBlockEditorTests|NotesMarkdownCorpusTests|NotesBlockEditorSpikeTests'` prints 3 and `test ! -e T/markdown-editor-zoom-tests.swift` exits 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design system, docs and renders

- [ ] T029 Update `DS/components.json` with `Notes toolbar` (tier 2, `MuesliNotesToolbar`, `NotesToolbarModel`), `Selection bubble` (tier 2, `MuesliSelectionBubble`, `SelectionBubbleModel`), `Block handle` (tier 1, `MuesliBlockHandle`), `Page actions` (tier 1, `MuesliPageActions`) and every changed axes, slots, model or part on Action panel, Action item row, Action bar and Time link, create or update one component folder `DS/components/<name>/README.md` with the five headings per component following 011's A1 layout, add the five-heading `DS/README.md` entries with linked references (Untitled UI Button Group, Radix Toolbar and Popover, React Aria drag and drop and shadcn/ui first), and add `DS/muesli-design-system.html` anchors and specimens `notes-toolbar`, `selection-bubble`, `block-handle` and `page-actions` (`DS/components.json`, `DS/components/`, `DS/README.md`, `DS/muesli-design-system.html`). Verify: `rg -n 'id="notes-toolbar"|id="selection-bubble"|id="block-handle"|id="page-actions"' DS/muesli-design-system.html` prints four lines and `rg -n '^#### (Notes toolbar|Selection bubble|Block handle|Page actions)$' DS/README.md` prints four lines.
- [ ] T030 Update the sections of `DS/DESIGN.md` this child touches: the notes block editor and TextKit 2 engine decision, Markdown mapping and round trip, notes toolbar, selection bubble, block handle, page actions, action item row, action bar, action panel block and slash modes, search highlight separation, motion including Reduce Motion, and dark theme rules, and confirm the token export and role map stay in sync (`DS/DESIGN.md`, `DS/tokens/tokens.json`, `DS/styles/mapping.md`). Verify: `rg -n 'TextKit 2|Notes toolbar|Selection bubble|Block handle|Page actions|Markdown round trip|Reduce Motion' DS/DESIGN.md` prints each term at least once and `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` and `DesignSystemConventionTests` pass in both gate logs.
- [ ] T031 Update the product docs and checkers: `app/feature-catalog/meetings-library/meeting-notes.md`, `rich-text-editor.md`, `meeting-detail.md`, `transcript-view.md` and `meetings-screen.md`, their `app/manual-testing-playbook/meetings-library/` counterparts, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` and `C/README.md` for the always-editable block editor, toolbar, handles, drag, slash inserter, selection bubble, Ask suggestions, task chips, page actions and action bar patterns, and keep the catalog anchor, playbook scenario, convention and README image checkers at or under the planning baseline (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `C/README.md`). Verify: `rg -ni 'notes block editor|always editable|notes toolbar|block handle' app/feature-catalog/meetings-library/meeting-notes.md app/manual-testing-playbook/meetings-library/meeting-notes.md app/changelog/v0.1.1.0.md app/ARCHITECTURE.md` prints at least four lines.
- [ ] T032 Add the nine authored-size notes editor shots and update affected standard meeting shots in `T/screenshot-reference-render-tests.swift`, then update the rows in `app/assets/screenshots/screens/index.md` and `app/assets/screenshots/screens/contact-sheet.html` (`T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html`). Verify: `rg -c '04p-notes-editor-1440|04q-notes-drag-1440|04r-notes-block-menu-1440|04s-notes-slash-1440|04t-notes-select-1440|04u-notes-review-1440|04v-notes-tasks-1440|04w-notes-narrow-740|04x-notes-actions-840' T/screenshot-reference-render-tests.swift` prints 9.
- [ ] T033 Run the screenshot render with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME`, save the bound render log with `head=<sha>`, `SCREENSHOT-RENDER wrote <n> pictures`, `render exit=0` and no `recorded an issue`, run `python3 specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/check_set.py app/assets/screenshots` with plain python3 and save the output, then write `PKT/scratch/side-by-side.md` with one row per board name (Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow, Actions) naming the board PNG, the render path, the surface differences checked and a Pass result (`PKT/scratch/render.log`, `PKT/scratch/check-set.log`, `PKT/scratch/side-by-side.md`). Verify: `rg -n 'SCREENSHOT-RENDER wrote|^render exit=0$' PKT/scratch/render.log` prints two lines and `rg -n 'RESULT: PASS' PKT/scratch/check-set.log` prints one line and `rg -c '^(Editor|Drag|Block|Slash|Select|Review|Tasks|Narrow|Actions)' PKT/scratch/side-by-side.md` prints 9.
- [ ] T034 Write `PKT/scratch/coverage.md` mapping all 25 mockup requirements R-001 to R-025 and 20 cross-cutting requirements X-001 to X-020 to the file, test, render or checklist proof that satisfies each one (`PKT/scratch/coverage.md`). Verify: `rg -c '^\| (R-[0-9]{3}|X-[0-9]{3})' PKT/scratch/coverage.md` prints 45.
- [ ] T035 Run the four checkers and save their ending lines in `PKT/scratch/checkers.log`, with catalog anchor violations at most 40, playbook violations 0, convention violations 0 and README images `RESULT: PASS` (`app/fork/conversion/`, `PKT/scratch/checkers.log`). Verify: `rg -n 'violations=0|RESULT: PASS' PKT/scratch/checkers.log` prints at least three lines.
- [ ] T045 Write this child's nine board rows into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the nine approved source boards in `proposals/astra-2026-12-19/notes-editor` and keeping the other children's rows intact. Each row records `child` as `012-notes-block-editor`, `sourceId` (Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow or Actions), `sourceHash` (the SHA-256 of the approved board source HTML in `proposals/astra-2026-12-19/notes-editor/project/<Name>.dc.html`), `viewport` (1440x900 for Editor, Drag, Block, Slash, Select, Review and Tasks, 740x900 for Narrow and 840x540 for Actions), `proposedRegion`, `fixture`, `state`, `productionRoute`, `owner`, `test`, `render` (the render path `app/assets/screenshots/screens/dark/<shot>.png`), `renderHash` (the SHA-256 of that PNG), `codeSha` (the 40 hex build head), `sideBySideDecision` (`Pass` with any difference and its fix named in `fixes`) and `fixes` (a list, empty when none) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `bash PKT/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger'` prints 1 and `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification, packet and Mistral review

- [ ] T036 Build with the shared cache and save `PKT/scratch/build.log` with `head=<sha>`, the fork `ok` line and `build exit=0` (`scripts/fork.sh`, `PKT/scratch/build.log`). Verify: `rg -c '^ok .*fork settings, fork markers, Shortcuts metadata$|^build exit=0$' PKT/scratch/build.log` prints 2.
- [ ] T037 Run the full filtered gate twice from the final tree through `/Users/michelkerkmeester/muesli-recovery/q061-work/bin/gate.sh`, saving `PKT/scratch/gate1.log` and `PKT/scratch/gate2.log`, each with one `head=<sha>` line, `gate exit=0`, zero failures, equal test counts at or above the recorded baseline (never below 3182 tests) and the `Notes block editor`, `Notes Markdown corpus` and `Notes block editor spike` suites passed (`PKT/scratch/gate1.log`, `PKT/scratch/gate2.log`). Verify: `rg -c 'Test run with [0-9]+ tests in [0-9]+ suites passed' PKT/scratch/gate1.log PKT/scratch/gate2.log` prints two counts and both logs end `gate exit=0`.
- [ ] T038 Validate the packet with strict validation and no recursion (`PKT`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints exactly one `RESULT: PASSED` line.
- [ ] T039 Run `PKT/scripts/done-check.sh` and confirm every automated leg passes and only the operator manual and VoiceOver rows stay open (`PKT/scripts/done-check.sh`, `PKT/scratch/manual.md`). Verify: `bash PKT/scripts/done-check.sh 2>&1 | grep '^FAIL' | grep -v -E '^FAIL (Manual|VoiceOver):' | wc -l` prints 0.
- [ ] T040 Write `PKT/implementation-summary.md`, tick the checklist rows with evidence and mark each acceptance criterion `Met` or `Deferred to the operator` with its evidence, then re-run strict validation and confirm the working tree is clean after the local commits (`PKT/implementation-summary.md`, `PKT/checklist.md`, `PKT/acceptance-criteria.md`). Verify: `rg -n 'RESULT: PASSED' PKT/scratch/validate.log` prints a line and every ticked line in `PKT/tasks.md` and `PKT/checklist.md` names its evidence.
- [O] T041 Operator manual and VoiceOver checks in the installed app (`PKT/scratch/manual.md`): record typing and autosave, toolbar commands and narrow overflow, hover and focus handles, drag and drop across owner groups, keyboard Move to, block action menu and slash inserter, selection formatting and link entry, Ask suggestion Accept and Discard, regenerate preview, chip editing and timestamp seek, page action rows, and VoiceOver reading of blocks, handles, drag move announcements and chips. This row is the operator's.
- [ ] T042 Mistral review of the component architecture: the atom, molecule and organism placement of Notes toolbar, Selection bubble, Block handle, Page actions, Action panel extensions, Action item row, Action bar and Time link, one shared component per pattern with no page-local copies, manifest parity, the TextKit 2 engine boundary and the pure model split (`PKT/scratch/mistral-architecture-review.md`). Verify: `test -s PKT/scratch/mistral-architecture-review.md` exits 0 and the file records `Verdict: PASS` with every finding fixed or cited.
- [ ] T043 Mistral review of code style following `sk-code` and the local Skilled Transcriber rules: module headers, MARK sections, naming, state handling, accessibility idioms, design-system token use and ratchet at baseline (`PKT/scratch/mistral-style-review.md`). Verify: `test -s PKT/scratch/mistral-style-review.md` exits 0 and the file records `Verdict: PASS` with every finding fixed or cited.
- [ ] T044 Mistral review of code comments: comments explain the durable why, stay accurate and name no packet, task, requirement or acceptance id (`PKT/scratch/mistral-comments-review.md`). Verify: `test -s PKT/scratch/mistral-comments-review.md` exits 0 and the added-comment scan in `done-check.sh` leg 5 prints no match.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- T041 is the operator's
- [ ] All three Mistral reviews are recorded with every finding closed
- [ ] `scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-101 [P0] Requirements documented in `spec.md` with R-001 to R-025 and X-001 to X-020
- [ ] CHK-102 [P0] Approach and engine decision defined in `plan.md` and `spec.md` section 7.2
- [ ] CHK-103 [P1] 011 and 001 landed names and the start baseline are recorded in `scratch/011-001-api.md` and `scratch/baseline.md`
- [ ] CHK-104 [P0] TextKit 2 single-view spike ran first and its decision and riskiest part are recorded in `scratch/engine-spike.md`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Build and tests compile with zero failures, and `DesignSystemConventionTests` holds or falls at baseline
- [ ] CHK-111 [P1] New values are theme roles or `NotesEditorMetrics` only, with no raw colour, radius, spacing, type or motion literal in main-window sources
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet, task, requirement or acceptance id
- [ ] CHK-113 [P0] Every dropdown, picker, menu, submenu and popover on a changed surface opens through `MuesliActionPanel` or `MuesliMenuTrigger`, with no native menu, menu picker, pop up button or context menu added
- [ ] CHK-114 [P1] Code follows `sk-code` and the local Skilled Transcriber style rules with module headers and MARK sections
- [ ] CHK-115 [P0] Mistral review of component architecture is recorded with verdict PASS and every finding closed
- [ ] CHK-116 [P0] Mistral review of code style is recorded with verdict PASS and every finding closed
- [ ] CHK-117 [P0] Mistral review of comments is recorded with verdict PASS and every finding closed
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `NotesBlockEditorSpikeTests` proves the TextKit 2 single-view engine capabilities first
- [ ] CHK-121 [P0] `NotesBlockEditorTests` passes in both gate runs and covers boards, toolbar, overflow, handles, drag, cross-owner move, Move to, block menu, slash, selection bubble, suggestions, chips, groups, timestamp seek, page actions, action bars, undo, IME, VoiceOver, Reduce Motion and shared highlight
- [ ] CHK-122 [P0] `NotesMarkdownCorpusTests` passes in both gate runs and proves the lossless round trip over fixture notes, template outputs, fallbacks, line endings, unmodeled blocks and extensions
- [ ] CHK-123 [P0] `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests` and `DesignSystemConventionTests` pass in enforced mode
- [ ] CHK-124 [P0] Two gate runs pass with zero failures and equal counts at or above the recorded baseline, never below 3182 tests
- [ ] CHK-125 [P1] `check_set.py` passes with plain python3 on the re-taken screenshot set
- [ ] CHK-126 [P0] The notes search target uses 011's shared highlight and count style, state separation is tested and no private tint helper exists in 012 files
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No real colleague name, private meeting title, email address or private meeting content appears in a tracked file or copied reference image
- [ ] CHK-131 [P0] No live library read, no installed app drive, no push and no install
- [ ] CHK-132 [P1] Dark theme only, local only, with no cloud, account, sharing or sync flow added, and Ask suggestions use only the app's existing Ask model configuration
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Design-system manifest, README entries, HTML specimens, component folder pages, `DESIGN.md`, tokens and role map are aligned
- [ ] CHK-141 [P0] Feature catalog, manual testing playbook, changelog, architecture and source READMEs are aligned and the four checkers keep their baselines
- [ ] CHK-142 [P0] Mistral review of component architecture row is satisfied and recorded
- [ ] CHK-143 [P0] Mistral review of code style row is satisfied and recorded
- [ ] CHK-144 [P0] Mistral review of comments row is satisfied and recorded
- [ ] CHK-145 [P0] The spec validator prints `RESULT: PASSED` with `--strict --no-recursive`
- [ ] CHK-146 [P0] `scripts/done-check.sh` has no automated FAIL, with only the operator manual and VoiceOver rows open
- [ ] CHK-152 [P0] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
- [ ] CHK-153 [P0] The nine board ledger rows for Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions are complete in `../board-ledger.json`, set equal to the nine approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New shared components live under `C/design-system/` and packet docs and scripts live in the packet folder
- [ ] CHK-151 [P1] Only this child folder and the 012-owned app paths changed, with other children and the track root untouched
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks are pending the build. The operator manual and VoiceOver rows and the three Mistral review tasks are the closing gates alongside two green gates and the done-check.
<!-- /ANCHOR:summary -->
