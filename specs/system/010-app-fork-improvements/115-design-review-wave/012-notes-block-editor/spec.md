---
title: "Feature Specification: Phase 012: notes block editor"
description: "Build the always-editable Notion-style meeting notes block editor from the nine approved notes-editor boards and operator amendment A7: no edit mode, local autosave, persistent NotesToolbar with narrow overflow, hover plus and grip handles, drag with drop indicator and one-step cross-owner action item moves, keyboard Move to, block action menu and slash inserter through TranscriberActionPanel, selection bubble and Ask suggestion card with Accept and Discard, action items with owner, due and timestamp chips, timestamp links that seek the player, visible page actions and action bar pattern for the transcript tab and meetings list, lossless Markdown round trip with a corpus test, TextKit 2 single-view engine decision with a spike first, undo and redo across blocks, IME composition, VoiceOver and Reduce Motion."
trigger_phrases:
  - "notes block editor"
  - "always editable notes"
  - "meeting notes block editor"
  - "notion style notes"
  - "notes toolbar"
  - "selection bubble ask suggestions"
  - "design review wave 012"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 012: notes block editor

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator approved all nine notes editor boards Build on 2026-12-19 and directed amendment A7 |
| **Status** | Done: closed on 2026-12-20 in the design lane at commit 0249be22, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-19 |
| **Branch** | `bd-012` build lane, merged with spike-012 and 001-meeting-page |
| **Parent Spec** | `../spec.md` |
| **Parent Packet** | `system/010-app-fork-improvements/115-design-review-wave` |
| **Phase** | 12 of 12, builds after 001 because it lives inside the meeting page |
| **Predecessor** | `../001-meeting-page/spec.md` and the 011 foundation commit |
| **Successor** | None |
| **Design** | `proposals/astra-2026-12-19/notes-editor/DESIGN-NOTES.md`, `png/` (nine approved boards), `project/*.dc.html` and `project/canvas.json`, plus operator references in `proposals/astra-2026-12-19/notes-editor-refs/` |
| **Handoff Criteria** | All 25 mockup requirements and 20 cross-cutting requirements are met. The TextKit 2 single-view engine is chosen after a spike first and its riskiest part is recorded. `TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberBlockHandle`, `TranscriberPageActions` and `NotesEditorMetrics` land with tests and design-system entries. Notes are always editable with local autosave and no edit mode. Markdown round trip is lossless for every fixture note and template output in the corpus tests. Drag, cross-owner moves, Move to, block menu, slash inserter, selection bubble, Ask suggestions, task chips, timestamp seek, page actions and the transcript and meetings action bars follow the nine boards. 011's shared search highlight is consumed on the notes search target and no private tint is added. Renders are re-taken at authored sizes, the nine board ledger rows are complete and set equal to the nine approved boards with source ids and hashes, viewports, render paths and hashes, code SHA and side-by-side decisions, two gate runs pass at or above the baseline (never below 3182 tests), the done-check passes every automated leg, strict validation passes and Mistral reviewed component architecture, code style and comments. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 012** of the design review wave under parent 115. It builds after `001-meeting-page` because it lives inside the meeting page and replaces `markdown-rich-text-editor.swift`'s mode-based editing with an always-editable block editor. It consumes the names landed by 011 (the shared `TranscriberSearchHighlight`, `searchHighlight` role and `TranscriberMatchCount`) and by 001 (`TranscriberTimeLink`, `TranscriberActionItemRow`, `TranscriberActionBar`, `MeetingNotesView` and the meeting page frame).

**Scope Boundary**: the notes block editing surface and its visible action bars only. This packet owns the nine notes editor boards, the block editor engine and Markdown model, the persistent notes toolbar and its narrow overflow, hover plus and grip handles, drag and drop with cross-owner action item moves, keyboard Move to, the block action menu and slash inserter as `TranscriberActionPanel`, the selection bubble and Ask suggestion card, action items as blocks with owner, due and timestamp chips, timestamp links that seek the player, the visible page action row beside the meeting tabs, the action bar pattern for the transcript tab and the All meetings list, and the lossless Markdown round trip. It does not own the meeting page header, player, context rail, transcript find bar, recording bar, processing banner, Insights charts, library pages, chat window or settings surfaces. Where board 9 changes the transcript tab and the All meetings list action bars, the change goes through the integrator for shared files and cites the 001 and 008 board contracts it extends.

**Dependencies**:

- Parent `../spec.md` sections 5.1 to 5.6, in particular the search highlight ledger, the build order and the board ledger requirement.
- `001-meeting-page` lands the meeting page frame, `TranscriberTimeLink`, `TranscriberActionItemRow`, `TranscriberActionBar` and the notes surface this packet extends.
- `011-component-library-and-search-highlight` lands `TranscriberSearchHighlight`, `searchHighlight`, `TranscriberMatchCount`, chart tokens, `app/design-system/DESIGN.md` and component folders.
- `proposals/astra-2026-12-19/notes-editor/` with `DESIGN-NOTES.md`, `png/` (Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow, Actions) and `project/*.dc.html`.
- `proposals/astra-2026-12-19/notes-editor-refs/` operator references, read for design direction only and never copied into tracked files.
- `proposals/astra-2026-12-19/operator-picks.md` update 2026-12-19 08:45, all nine notes editor boards marked Build.
- `/Users/michelkerkmeester/transcriber-recovery/lanes/design-briefs/amendments.md` section A7.
- Current code: `app/native/sources/native-app/markdown-rich-text-editor.swift`, `meeting-notes-view.swift`, `markdown-inline-parser.swift` and `meeting-detail-view.swift`.
- Existing model paths for Ask and summaries: `chat-model-catalog.swift`, `meeting-summary-client.swift` and the meeting chat window.
- `scripts/fork.sh`, `scripts/check_set.py` from `112-merged-meetings-browser` and the screenshot render harness.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement

Meeting notes today look finished but are not always editable. A finished meeting opens a read-only notes document and hides changes behind an `Edit notes` action, a formatting menu that appears only when text is selected, and `TranscriberActionPanel` commands with no always-visible control. The live and processing editor `MarkdownRichTextEditor` is a single AppKit text view that switches into a styled edit state for manual notes only, while generated notes use the read-only `MeetingNotesView`. Small corrections take two modes and several shortcut-only commands, blocks cannot be hovered, inserted, dragged or transformed, action items are reading rows with no owner grouping, and there is no slash inserter, block action menu or selection bubble. The operator asked for notes as easy to edit as a Notion Markdown editor, always editable with the caret in place, with visible formatting and drag interactions and more always-visible action bars across the app instead of actions hidden behind shortcut menus.

The notes editor audit does not apply here because the source is a proposal folder. Nine approved notes editor boards define the target: Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions. `DESIGN-NOTES.md` records the Markdown mapping, the component reuse list, and the recommendation of one TextKit 2 block view for continuous selection, input composition and undo, with the warning that the biggest risk is preserving Markdown, source links and selection through cross-block edits and undo.

### Purpose

Replace the mode-based notes editing surface in the meeting page with one always-editable block editor, built from the nine approved boards on the names 011 and 001 land. Turn every board into a requirement, type every observable mark and block into the shared design system (`TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberBlockHandle`, `TranscriberPageActions` and `NotesEditorMetrics`), prove the TextKit 2 single-view engine with a spike first, write a corpus test that makes the Markdown round trip lossless for every existing note and template output, adopt 011's shared search highlight on the notes search target and keep selection, citation and playback states separate, and close on re-rendered boards with a side-by-side result, two gates, the done-check, strict validation and the three Mistral reviews.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Run at planning head `5bc5a658` in this clone:

```text
$ wc -l app/native/sources/native-app/markdown-rich-text-editor.swift app/native/sources/native-app/meeting-notes-view.swift app/native/sources/native-app/markdown-inline-parser.swift
     870 app/native/sources/native-app/markdown-rich-text-editor.swift
     671 app/native/sources/native-app/meeting-notes-view.swift
      16 app/native/sources/native-app/markdown-inline-parser.swift
    1557 total

$ rg -n "struct MarkdownRichTextEditor|var isEditable|func serializedMarkdown|private func markdownLine|private func markdownInline" app/native/sources/native-app/markdown-rich-text-editor.swift
52:struct MarkdownRichTextEditor: NSViewRepresentable {
56:    var isEditable: Bool = true
703:        func serializedMarkdown(from textView: NSTextView) -> String {
717:        private func markdownLine(from storage: NSTextStorage, range: NSRange) -> String {
741:        private func markdownInline(from storage: NSTextStorage, contentRange: NSRange) -> String {

$ rg -n "isEditingNotes|Edit notes|MarkdownRichTextEditor\(" app/native/sources/native-app/meeting-detail-view.swift | wc -l
      23

$ rg -n "struct MeetingNotesView|highlightedRange|onToggleCheckbox|private func block\(" app/native/sources/native-app/meeting-notes-view.swift
9:struct MeetingNotesView: View {
11:    var highlightedRange: NSRange? = nil
13:    var onToggleCheckbox: ((Int) -> Void)? = nil
106:        .onChange(of: highlightedRange) { _, _ in
114:        guard let range = highlightedRange, range.location >= 0, range.location <= (markdown as NSString).length else { return nil }
122:    private func block(_ located: AIMarkdownLocatedBlock, quietBlank: Bool, widestNumber: String?) -> some View {

$ ls proposals/astra-2026-12-19/notes-editor/png | wc -l
       9

$ ls proposals/astra-2026-12-19/notes-editor/project/*.dc.html | wc -l
       9

$ rg -n "static let height: CGFloat = 38" app/native/sources/native-app/design-system/organisms/action-bar.swift
39:    static let height: CGFloat = 38

$ rg -n "searchMatchOpacity|searchMatch" app/native/sources/native-app/design-system/tokens/theme.swift
302:    static let searchMatchOpacity = accentTintHover
303:    static var searchMatch: Color { accent.opacity(searchMatchOpacity) }

$ rg -n "MeetingNotesView\(" app/native/sources/native-app | wc -l
       4
```

The old editor is an 870 line AppKit text view with an `isEditable` flag and per-line Markdown serialization that only covers headings, bullets, checkboxes, bold, italic, code and links. The meeting detail view carries 23 references to note edit mode and the old editor. `MeetingNotesView` is read-only and highlights a whole block through `highlightedRange`. The nine notes editor boards exist with nine rendered PNGs and nine HTML sources. The shared `TranscriberActionBar` is 38 points high. The theme at this head still carries the old `searchMatchOpacity` and `searchMatch` pair that 011 replaces with `searchHighlight`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Build the nine approved notes editor boards at their authored sizes: Editor, Drag, Block, Slash, Select, Review and Tasks at 1440 by 900, Narrow at 740 by 900, and Actions at 840 by 540. The `project/*.dc.html` files are the exact source for sizes, copy and structure, `DESIGN-NOTES.md` is the approved design rationale and `png/` holds the approved renders for the side-by-side check.
- Always-editable notes with no edit mode: click any block to type, typing saves locally with a saved status, the old notes `Edit notes` action and edit-mode state leave the meeting page, and the existing source selection between AI notes and My notes keeps working.
- The persistent `TranscriberNotesToolbar` above the document with Undo, Redo, block-type dropdown, inline marks (Bold, Italic, Underline, Strikethrough, Inline code, Link), block commands (Bulleted list, Numbered list, To-do, Quote, Callout, Divider, Insert timestamp), Improve and Ask, plus the compact `More formatting` overflow at narrow width.
- Hover and keyboard-focus reveal of the block handle strip with `+` Insert block and grip actions, the floating drag preview, the 2 point drop indicator with its dot, the `Assign to <owner>` label and one-step cross-owner task moves.
- Keyboard `Move to` and the grip block action menu as `TranscriberActionPanel`: Search actions, Turn into (Text, H1 to H3, Bulleted list, Numbered list, To-do, Quote, Callout, More types), Color, Duplicate, Move to, Copy link to block, Delete, Ask about this block and Improve.
- The slash inserter as the same `TranscriberActionPanel` pattern, opened by `/` or `+`: Search blocks, Meeting group (Insert timestamp, Action item for…, Insert from transcript), Text group, Lists group and Other blocks group with filter, keyboard navigation and insert commands.
- The selection bubble with block type, inline marks, Ask and the skills Improve writing, Proofread, Shorten and Make action item, and the Ask suggestion card with Accept and Discard through the app's own Ask model, including the same preview treatment for regenerated summaries.
- Action items as blocks with owner, due date and timestamp chips, inline chip editing through `TranscriberActionPanel`, owner groups, counts, progress meter, per-group add rows and flat and grouped presentations derived from tasks.
- Timestamp links and chips that seek the saved recording player.
- The visible page action row beside the meeting tabs (Template, Regenerate summary, Copy, Export, Ask), the transcript tab action bar pattern with Add to notes, Copy, Export, Ask, the find and result rows and the footer, and the All meetings list action bar pattern with New folder, Move, Copy notes, Export, Ask, the search row, the view switch, the row contents and the footer.
- The TextKit 2 single-view engine decision with the spike task first, its riskiest part recorded, undo and redo across blocks, IME composition, VoiceOver for blocks, handles and drag, and Reduce Motion.
- Lossless Markdown round trip: exact block and inline mapping, source-slice preservation for unmodeled constructs, the proposed `<span data-color="amber">` and `<a id="b7"></a>` extensions and a corpus test over fixture notes and template outputs.
- Design-system deliverables: `TranscriberNotesToolbar` with `NotesToolbarModel`, `TranscriberSelectionBubble` with `SelectionBubbleModel`, `TranscriberBlockHandle`, `TranscriberPageActions`, `NotesEditorMetrics`, updates to `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar`, `TranscriberTimeLink` where usage changes, tokens and `tokens.json`, `components.json`, component pages, README five-heading entries, HTML anchors and specimens, and the sections of `app/design-system/DESIGN.md` this child touches.
- Adoption of 011's shared `TranscriberSearchHighlight`, `searchHighlight` role and `TranscriberMatchCount` on the notes search target this editor now draws, with no private tinting, and with selection plate, citation highlight and playback row tint kept as separate states.
- The nine 012 rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the nine approved notes-editor boards with unique source ids and hashes, exact viewports, proposed regions, fixture and state, production route, owner, test, render paths and hashes, code SHA and side-by-side decisions, leaving other children's rows intact.
- Tests, re-rendered boards at authored sizes, a recorded side-by-side check against each approved board, two gate runs, the done-check, strict validation, product docs and the three Mistral reviews.

### Out of Scope

- Any edit to another child folder 001 to 011, the parent phase map in `../spec.md` (other than the parent row and counts this amendment run adds for 012), other children's rows in the parent `board-ledger.json`, or the track root `specs/system/010-app-fork-improvements/spec.md`.
- The meeting header, path bar, player card, context rail, transcript speaker gutter and find bar, recording chooser and bar, processing banner and context rail behavior owned by 001, except for the action row, action bar, saved status and notes surface wiring this packet extends.
- The meetings area columns, preview pane, folders and Today surface owned by 008, except for the All meetings action bar pattern on board 9 applied through the integrator to shared `meetings-view.swift`.
- Global search panel, library pages, floating surfaces, chat window, settings, shortcuts, models, onboarding and Insights, each owned by its own child.
- New database schema or stored fields. Owner, due and timestamp metadata live in the existing Markdown notes text through the documented task extensions. No network service is added. AI suggestions use the app's existing Ask model configuration only.
- Native dropdowns, menus, pop-up buttons or context menus. Every menu goes through `TranscriberActionPanel`.
- Light mode, cloud, account, sharing, sync, push, install or release.
- Copying operator reference images from `notes-editor-refs/` into tracked files. They carry real names and private text and stay untracked references only.

### Files to Change

Paths are planned targets. The build lane may split a file further, and every new shared component still lives under `app/native/sources/native-app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/native/sources/native-app/notes-block-editor.swift` | Create | `NotesBlockEditor`, the TextKit 2 single-view `NSViewRepresentable` and coordinator for blocks, selection, IME, undo, accessibility and drag overlays |
| `app/native/sources/native-app/notes-block-document.swift` | Create | Pure `NotesBlockDocument`, `NotesBlock`, task metadata, owner groups, inline marks, block anchors and lossless Markdown parse and serialize |
| `app/native/sources/native-app/notes-block-interactions.swift` | Create | Pure interaction model for block moves, cross-owner drops, Move to, slash intents, chip edits, selection commands and formatting |
| `app/native/sources/native-app/notes-ai-suggestions.swift` | Create | Selection skill requests, Ask model adapter, provider label, Accept and Discard state and regenerate preview state |
| `app/native/sources/native-app/markdown-rich-text-editor.swift` | Delete | Mode-based notes editor replaced by the block editor, with zoom and toolbar tests moved to the new suite |
| `app/native/sources/native-app/meeting-notes-view.swift` | Modify | Keep read-only notes previews for the meetings list, Granola original notes and other non-editor uses, share parsed document helpers and route the meeting page notes to the editor |
| `app/native/sources/native-app/meeting-detail-view.swift` | Modify | Always-editable notes pane, remove notes edit mode and `Edit notes`, saved status, page action row, shared highlight on notes search target, toolbar Ask scope, transcript tab action bar, route Ask about block and Improve |
| `app/native/sources/native-app/meeting-detail-chrome.swift`, `shortcuts-table-layout.swift` | Modify | Retire the notes edit action and label, keep transcript editing as the shortcut's remaining use with `Edit transcript`, update the shortcuts table row and its tests |
| `app/native/sources/native-app/meetings-view.swift` | Modify | All meetings action bar pattern from board 9, coordinated with 008 through the integrator |
| `app/native/sources/native-app/markdown-inline-parser.swift` | Modify | Keep inline parsing for read-only previews and chat answers, align shared highlight terms where it serves notes previews |
| `app/native/sources/native-app/design-system/molecules/block-handle.swift` | Create | `TranscriberBlockHandle` plus and grip controls with hover, focus, drag source and accessibility labels |
| `app/native/sources/native-app/design-system/molecules/page-actions.swift` | Create | `TranscriberPageActions` always-visible page action row component |
| `app/native/sources/native-app/design-system/molecules/action-item-row.swift` | Modify | Editable block variant with 120 point owner chip, 90 point due chip and timestamp chip through `TranscriberActionPanel` |
| `app/native/sources/native-app/design-system/organisms/action-bar.swift` | Modify | Saved status slot or detail treatment for the notes and transcript footers and key caps matching board 9 |
| `app/native/sources/native-app/design-system/organisms/notes-toolbar.swift` | Create | `TranscriberNotesToolbar` tier 2 Root and `NotesToolbarModel` with command states and compact overflow |
| `app/native/sources/native-app/design-system/organisms/selection-bubble.swift` | Create | `TranscriberSelectionBubble` tier 2 Root and `SelectionBubbleModel` with marks, block type, Ask and skills |
| `app/native/sources/native-app/design-system/organisms/action-panel.swift` | Modify | Block action menu search, Turn into and Color subpages, More types and the two-column slash inserter sections |
| `app/native/sources/native-app/design-system/tokens/notes-editor-metrics.swift` | Create | `NotesEditorMetrics` for every board size and rhythm |
| `app/native/sources/native-app/design-system/tokens/theme.swift`, `palette.swift` | Modify | Any missing semantic role the boards need, exported to `tokens.json` and the role map |
| `app/native/tests/transcriber-tests/notes-block-editor-spike-tests.swift` | Create | `NotesBlockEditorSpikeTests` proving the TextKit 2 single-view engine capabilities first |
| `app/native/tests/transcriber-tests/notes-block-editor-tests.swift` | Create | `NotesBlockEditorTests` covering boards, interactions, undo, IME, VoiceOver, Reduce Motion, search highlight consumption and action bars |
| `app/native/tests/transcriber-tests/notes-markdown-corpus-tests.swift` | Create | `NotesMarkdownCorpusTests` over fixture notes, template outputs, raw fallback, line endings, unknown blocks and extensions |
| `app/native/tests/transcriber-tests/markdown-editor-zoom-tests.swift`, `meeting-notes-inline-markdown-tests.swift`, `meeting-notes-checkbox-tests.swift`, `meeting-notes-switch-tests.swift`, `meeting-chat-notes-action-tests.swift`, `screenshot-reference-render-tests.swift` | Modify/Delete | Move zoom tests to the block editor, update notes and checkbox expectations for blocks, retire edit-mode cases, add approved-size shots |
| `scripts/fork.sh` | Modify | Register the new test suites in `TEST_FILTERS` |
| `app/design-system/components.json`, `tokens/tokens.json`, `README.md`, `design-system.html`, `DESIGN.md`, `components/<name>/README.md`, `styles/mapping.md` | Modify/Create | Manifest entries, component folder pages, five-heading README entries, HTML anchors and specimens, DESIGN.md sections, exported tokens and role map |
| `app/feature-catalog/meetings-library/meeting-notes.md`, `rich-text-editor.md`, `meeting-detail.md`, `transcript-view.md`, `meetings-screen.md`, their `app/manual-testing-playbook/meetings-library/` counterparts, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/native/sources/native-app/README.md` | Modify | Product docs, playbook scenarios, changelog, architecture and source README |
| `app/assets/screenshots/screens/dark/`, `app/assets/screenshots/screens/index.md`, `app/assets/screenshots/screens/contact-sheet.html` | Modify | Nine authored-size notes editor renders and the updated index and contact sheet |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | Modify | Write this child's nine board ledger rows, set equal to the nine approved notes-editor boards, leaving other children's rows intact |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids follow the proposal child style: `R-` rows are the approved board requirements, one table row each, and `X-` rows are cross-cutting requirements copied from the parent and the brief. Acceptance criteria for these requirements live in `acceptance-criteria.md`, which decides whether the packet may close.

### 4.1 Approved board requirements

The nine boards in `proposals/astra-2026-12-19/notes-editor/project/` are the approved visual source of truth for their surfaces, with `png/` as their approved renders at 1440 by 900, 740 by 900 and 840 by 540. Where a board disagrees with current code, the board wins. All values use design-system token roles or `NotesEditorMetrics`.

| ID | Requirement | Source | Priority |
|----|-------------|--------|----------|
| R-001 | Always-editable notes with no edit mode. Clicking any block places the caret and types immediately. The notes edit mode, `isEditingNotes` path and `Edit notes` action leave the meeting page. Notes for finished meetings, note-only meetings, live My notes and processing My notes use the one block editor. Editing writes back to the displayed source (AI notes or My notes) through the existing save path. Return inserts a line break or continues a list and never triggers a command. The only non-editable note state is the existing policy that disables manual notes for a meeting. | Board 1 Editor | P0 |
| R-002 | Persistent notes toolbar above the document in the 760 point content column: 40 point height, 8 point corner, 1 point border, raised surface, 6 point horizontal padding, controls 28 points high with 7 or 8 point horizontal padding and 6 point corner, 16 point separators, 6 point leading gap. It holds Undo, Redo (disabled in tertiary ink when unavailable), a block-type dropdown showing the current block type (`Text`, `To-do`, `Numbered` and the like), Bold, Italic, Underline, Strikethrough, Inline code, Link, Bulleted list, Numbered list, To-do, Quote, Callout, Divider, Insert timestamp, Improve and Ask. Active toggles use the selected fill. The toolbar stays visible with no selection required, each control has an accessible label and tooltip, arrow keys move focus and the block-type dropdown opens through `TranscriberActionPanel`. | Board 1 Editor | P0 |
| R-003 | Notes document and text surface: 720 point prose measure inside the 760 point column, 15 point semibold headings (`Summary`, `Decisions`, `Action items`, `Open questions`), 16 point body with 25 point line height, 14 point decision rows with a 12 point medium tertiary index (`01`, `02`, `03`), right-aligned 22 point `TranscriberTimeLink` pill with play glyph, 0 by 6 point padding and 6 point corner, hairlines between decision rows, action item rows at 40 points with checkbox, text, chips, and a section header with `1 of 4 complete` at 12 point medium plus a 52 by 4 point meter (track `#2F3031`, success fill `#59D499`). Inline Markdown draws as edited text with caret and text selection, and existing notes blocks, citations and playback links keep their meaning. | Board 1 Editor | P0 |
| R-004 | Local autosave and saved status. Typing and every block edit update the local draft at once and persist with the existing local debounce and controller save methods, with no network. The bottom bar shows `Notes` and, after a check glyph, `Saved on this Mac` in 11 point tertiary ink. While a change is pending it shows the saving label and returns to saved only after readback from the local store. Pending edits flush before a tab switch, a meeting switch, focus loss and termination. State resets when another meeting loads. | Board 1 Editor | P0 |
| R-005 | Bottom action bar for the notes surface uses the shared 38 point `TranscriberActionBar` with left `Notes` at 12 point semibold and saved status, and right `Copy notes` with `⇧⌘C`, divider, `Ask` with `⌘J`, divider and `Actions` with `⌘K`, in the board 9 footer anatomy. The keys copy notes, open the meeting Ask window and open the actions panel. `⌘J` and `⌘K` stay in the footer and Return stays reserved for typing. | Board 1 Editor | P0 |
| R-006 | Hover and focus block handles. Hovering a block or landing keyboard focus in it reveals a 46 point control strip at its left edge (49 points left of the 720 point column, 6 points below a 40 point row start) holding a 28 point `+` Insert block control and a 28 point grip control with 0 by 3 point padding and 6 point corner. The strip stays hidden when no block is hovered or focused and stays visible while its panel is open. The grip takes the selected fill while active. Controls expose accessible labels naming the block, such as `Insert block` and `Block actions`. | Board 2 Drag | P0 |
| R-007 | Drag with drop indicator and floating preview. Dragging from the grip lifts a floating preview of the row 660 points wide with 2 by 10 point padding, raised surface, 1 point border, 12 point corner, top highlight, shadow and a 1 degree tilt, dims the source row to 46 percent opacity, and marks the target boundary with a 2 point line across the 720 point column with an 8 point dot at its left end. The drop resolves to the nearest boundary between rows and auto-scrolls near the edges. Escape cancels with no change. A drop commits once. | Board 2 Drag | P0 |
| R-008 | Cross-owner action item moves. Dropping a task block into another owner group updates its owner and order in one undo step while keeping its due date and source timestamp link. The target group header count updates. A drag that crosses owners shows the `Assign to <Owner>` label as a 26 point high pill with 12 point medium dark ink on a light fill, 6 point corner and an arrow glyph. A drop inside the same group only reorders. Non-task blocks reorder between top-level blocks. Undo restores the original owner, order, due date and timestamp in one step and redo reapplies both. | Board 2 Drag | P0 |
| R-009 | Block action menu through `TranscriberActionPanel` opened from the grip or its keyboard command: 268 point wide panel, 12 point corner, raised surface, 1 point border, shadow and 6 point padding, a 34 point `Search actions` field at 13 point, 32 point rows with 9 point gap, 0 by 10 point padding and 6 point corner, leading glyphs and right-aligned 11 point key caps. Rows are `Turn into` with a submenu indicator, `Color` with a submenu indicator, divider, `Duplicate` `⌘D`, `Move to` `⇧⌘M`, `Copy link to block` `⌥⌘L`, `Delete` `⌫` in destructive coral, divider, `Ask about this block` `⌘J` and `Improve` `⌥⌘I`. The focused row uses the selected fill, search filters by title, unavailable rows explain why, and the block being acted on draws the selected plate across the 720 point column. | Board 3 Block | P0 |
| R-010 | Turn into subpage and block transforms: 224 point wide second panel with 6 point padding, a 28 point `Turn into` header at 11 point and 32 point rows `Text`, `H1 Heading 1` with `#`, `H2 Heading 2` with `##`, `H3 Heading 3` with `###`, `Bulleted list` with `-`, `Numbered list` with `1.`, `To-do` with `[]`, `Quote`, `Callout` and `More types` with a chevron. `More types` offers the remaining block kinds `Code block`, `Toggle` and `Divider`. Choosing converts the block in place, keeping text and inline marks, in one undo step. Escape closes the subpage first and returns focus to the block. Both panels are `TranscriberActionPanel` surfaces, never a native menu. | Board 3 Block | P0 |
| R-011 | Block action behavior. `Duplicate` copies the block with inline marks and task metadata in one undo step. `Move to` opens a keyboard menu of target positions and owner groups, from the menu item or `⇧⌘M`, and moves the block in one undo step. `Copy link to block` writes a stable local block anchor (`<a id="b7"></a>`) and copies an in-app link with visible feedback and no network call. `Delete` removes the block in one undo step. `Ask about this block` opens the Ask flow on that block and `Improve` requests an improvement for that block. `Color` applies the proposed `<span data-color="amber">` extension and the other theme color choices. Focus returns to the block after a command. | Board 3 Block | P0 |
| R-012 | Slash inserter through `TranscriberActionPanel`: opened by typing `/` in an empty block or from the block `+` control, 486 points wide, 12 point corner, 1 point border, raised surface, shadow, 6 point padding and a 34 point `Search blocks` row with magnifier and live filter. Two columns split by a hairline show 20 point 11 point group labels and 32 point rows: Meeting group (`Insert timestamp` with a current-time badge, `Action item for…` with submenu, `Insert from transcript` with submenu), Text group (`Text`, `H1 Heading 1` `#`, `H2 Heading 2` `##`, `H3 Heading 3` `###`), Lists group (`Bulleted list` `-`, `Numbered list` `1.`, `To-do` `[]`) and Other blocks (`Quote`, `Callout`, `Code block` with triple backtick badge, `Toggle`, `Divider` `---`). The selected row uses the selected fill, arrow keys move, Return inserts, Escape closes and clears the slash text, and the filter narrows both columns. | Board 4 Slash | P0 |
| R-013 | Slash insert commands. `Insert timestamp` inserts a timestamp link at the playhead time or the current mark time in the form `[08:27](#t=507)`. `Action item for…` lists the meeting's people through `TranscriberActionPanel` and inserts `- [ ] … @owner(slug)` with the caret in the task text. `Insert from transcript` opens a searchable transcript excerpt picker and inserts a quote block holding the excerpt and the same seek link (`> … [08:24](#t=506)`). Quote, Callout (`> [!NOTE]`), Code block (triple backtick fence), Toggle (`<details>` with `<summary>`), Divider (`---`), headings, lists and tasks follow the Markdown mapping. Insertion replaces the slash query, places the caret and is one undo step. Inserted timestamp links seek the player. | Board 4 Slash | P0 |
| R-014 | Selection bubble. Selecting text in a block shows a floating bubble anchored above the selection, 460 points wide, 12 point corner, raised surface, 1 point border, shadow and 4 by 6 point padding. Its first 32 point row holds a block-type button showing the current block type (`To-do` on the board) with chevron opening `TranscriberActionPanel`, a divider, Bold, Italic, Underline, Strikethrough, Inline code, Link, flexible space, divider and `Ask` with its glyph. A hairline separates a 36 point second row with `Improve writing`, `Proofread`, `Shorten` and `Make action item`. Controls are 28 points high with 7 or 8 point padding and 6 point corner, active marks reflect the selection, the bubble hides on collapse or Escape, keyboard focus reaches every control and text never reflows. | Board 5 Select | P0 |
| R-015 | Selection formatting and link behavior. Bold, Italic, Underline, Strikethrough and Inline code toggle marks on the selected text using `**bold**`, `*italic*`, `<u>…</u>`, `~~strike~~` and single backticks, each in one undo step while keeping the selection. Active mark state shows in the bubble. Link turns the selection into `[label](url)` through an inline URL field or `TranscriberActionPanel` with validation and one undo step. Block type conversion applies to the block holding the selection. The selection plate uses its own neutral role and never imitates a search match, citation or playback state. | Board 5 Select | P0 |
| R-016 | Selection skills and Make action item. `Make action item` converts the selected text into a task block `- [ ] …` in one undo step, inheriting the owner when the selection sits in an owner group and otherwise unowned. `Improve writing`, `Proofread` and `Shorten` send the selected text (with only the block or meeting context the skill needs) through the app's existing Ask model path and show the result in the Review card. No new external service is added. A failure shows a `TranscriberNotice` with Retry and keeps the selection. The selection stays in place while work is pending. | Board 5 Select | P0 |
| R-017 | Ask suggestion card. The suggestion card is 696 points wide with a 24 point inset in the 720 point column, 12 point corner, raised surface, 1 point border, shadow and 10 by 12 point padding. Its 24 point header row holds a sparkle glyph, the skill name (`Improve writing`) at 12 point medium and the trailing provider label `Ask · On this Mac` at 12 point medium tertiary. The proposed text body sits 8 points below and 12 points above the action row at body size. The 28 point action row has flexible space, quiet `Discard` and primary `Accept` with a check glyph on a light fill with dark ink. `Accept` replaces only the selected text (or the target block for block Improve) in one undo step and dismisses. `Discard` preserves the original and dismisses. Escape discards, Return accepts only when Accept has focus, pending and error states use `TranscriberNotice`, and focus returns to the selection. | Board 6 Review | P0 |
| R-018 | Ask model, scope and summary preview. Selection skills use the app's own Ask model configuration (the same model catalog and configuration path as Ask, on-device when Ask resolves to an on-device model) and show `Ask · On this Mac` only for an on-device model, otherwise the provider label from the existing catalog. Page `Ask` beside the tabs opens the existing meeting chat with meeting scope. Toolbar and selection `Ask` use the block or selection scope. A regenerated summary from `Regenerate summary` or the template flow opens in the same suggestion card with Accept replacing the formatted notes and Discard keeping the current notes, preserving the existing regenerate snapshot and undo behavior. `⌘J` and `⌘K` stay in the footer. | Board 6 Review | P0 |
| R-019 | Action items as blocks with chips. A task block draws as a 40 point row with 8 point gap: a checkbox glyph, 14 point task text (checked uses success glyph, tertiary ink and strikethrough), a 120 point by 22 point owner chip with 12 point corner, 0 by 6 by 0 by 2 point padding, 18 point avatar, 11 point name and chevron, a 90 point by 22 point due chip with 6 point corner, calendar glyph and 11 point date, and a timestamp chip 22 points high with 0 by 6 point padding, 6 point corner, play glyph and 12 point `mm:ss`. Chips edit in place through `TranscriberActionPanel`: owner lists the meeting's people and updates `@owner(slug)`, due offers Today, Tomorrow, weekday choices and a date field and updates `@due(YYYY-MM-DD)`, timestamp seeks the player. Markdown stores tasks as `- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)` with `[x]` for checked. Checkbox toggling is one undo step. | Board 7 Tasks | P0 |
| R-020 | Owner groups, progress and add rows. The Action items header is a 26 point row with 15 point semibold label, trailing 24 point count row (`1 of N complete` at 12 point medium and 52 by 4 point meter with success fill scaled to checked over total). The owner-grouped presentation derives group order from meeting people then first-seen task order, draws 32 point group headers with disclosure chevron, 22 point avatar, owner name and count, collapses groups, and gives each group a 30 point `+ Add item for <firstName>` row at 13 point tertiary that inserts a task in that group with that owner and the caret in the text. The flat presentation on the document boards draws the same rows without group headers and a 30 point `+ Add action item` row. Grouping is derived from task marks and never changes stored Markdown. Progress updates on every check or task change. | Board 7 Tasks | P0 |
| R-021 | Narrow notes layout at 740 by 900: 68 point sidebar rail, 672 point page width, 24 point horizontal inset, 624 point content column and player card, 624 point notes toolbar and prose measure. The 38 point action bar fits `Notes` with `Saved on this Mac`, `Copy notes` `⇧⌘C`, `Ask` `⌘J` and `Actions` `⌘K` without clipping. Decision rows keep right-aligned timestamp pills. Task rows keep the fixed owner and due chips and truncate or wrap text without horizontal scroll. The layout holds down to the app's 520 point minimum with no horizontal scroll and with caret and selection usable. | Board 8 Narrow | P0 |
| R-022 | Compact toolbar overflow and shortened page actions at 624 points. The toolbar keeps Undo, Redo, block-type dropdown, Bold, Italic, Underline, Strikethrough, Inline code, Link, Bulleted list, To-do and Insert timestamp, then a `More formatting` control with an ellipsis glyph opening a `TranscriberActionPanel` with the hidden commands (Numbered list, Quote, Callout, Divider and any other hidden block command), then Improve and Ask. The overflow control appears only when the row lacks room and every command stays reachable. Page actions shorten `Regenerate summary` to `Regenerate` while `Template`, `Regenerate`, `Copy`, `Export` and `Ask` stay visible. No common action becomes shortcut-only and nothing clips at 740. | Board 8 Narrow | P0 |
| R-023 | Visible page action row pattern. A 48 point title row with 12 point horizontal padding, 4 point gap, a 15 point semibold title at the left and trailing always-visible labelled buttons at 28 points high, 0 by 8 point padding, 6 point gap and corner, 12 point medium ink and 14 point glyph. `Ask` uses the tinted `#201C19` fill. The shared `TranscriberPageActions` component carries this pattern. Beside the meeting tabs it shows `Template`, `Regenerate summary`, `Copy`, `Export` and `Ask` in place of 001's `Edit notes` trailing action. On the transcript tab it shows `Add to notes`, `Copy`, `Export` and `Ask`. The shared 38 point `TranscriberActionBar` footer holds the left title and `Copy transcript` `⇧⌘C`, divider, `Ask` `⌘J`, divider and `Actions` `⌘K`. Keys and focus states work. | Board 9 Actions | P0 |
| R-024 | Transcript tab action bar and rows. The transcript card pattern is 792 points wide with a 48 point header `Transcript` and `Add to notes`, `Copy`, `Export`, `Ask`, a 44 point find row with magnifier, `Find in transcript`, `All speakers` dropdown through `TranscriberActionPanel` at 28 points on tinted fill, and quiet `Follow playback` with waveform glyph, result rows 42 points high with 10 point gap and padding, 6 point corner, selected fill on the active row, 22 point timestamp chip, 24 point initials avatar, 92 point speaker name column and 14 point message, and a 38 point footer with `Transcript` and the shared actions. Existing transcript find, highlight and match count from 001 and 011 keep working. `Add to notes` inserts a transcript excerpt into notes as a quote block with the same seek link. | Board 9 Actions | P0 |
| R-025 | All meetings list action bar pattern. The All meetings card pattern is 792 points wide with a 48 point header `All meetings` and `New folder`, `Move`, `Copy notes`, `Export`, `Ask` (tinted), a 44 point search row with `Search meetings and folders…`, `Last meeting` sort dropdown through `TranscriberActionPanel` and a 30 point view switch with Grid, List (selected) and Panel segments at 28 points, 2 point padding and gap, 8 point corner and `#ffffff24` selected fill, meeting rows 42 points high with 14 point gap and padding, 6 point corner, selected fill, waveform glyph, title, 22 point folder chip, 24 point avatar stack with overflow, 12 point time and duration, and a 38 point footer with `All meetings`, `Open meeting` `↵`, divider, `Ask` `⌘J`, divider and `Actions` `⌘K`. Applied to `meetings-view.swift` through the integrator with 008, with no native menu. | Board 9 Actions | P0 |

### 4.2 Cross-cutting requirements

| ID | Requirement | Source |
|----|-------------|--------|
| X-001 | Search highlight consistency. The notes search target this editor draws uses 011's `TranscriberSearchHighlight` component, `searchHighlight` role and `TranscriberMatchCount` wording for matched run ranges, including folded case and accents. No private `highlighted`, `highlightTerms`, `snippetText`, `subtitleHighlights` or tint helper exists in 012 files. Selection plate, citation highlight and playback row tint stay separate states and never imitate a search match. The parent ledger rows owned by 001, 004, 005, 008, 009, 010 and 011 keep their owners, and 001's notes search target row moves into the block editor as a consumer of 011. | Parent CC-1 to CC-4, parent 5.1 ledger |
| X-002 | Build order and shared names. 011 first as the tested foundation commit, then 001 lands the meeting page, then 012 builds after 001 because it lives inside the meeting page. Read the landed names from 011 and 001 before writing and record them in `scratch/011-001-api.md`. Consume `TranscriberSearchHighlight`, `TranscriberMatchCount`, `searchHighlight`, `TranscriberTimeLink`, `TranscriberActionItemRow`, `TranscriberActionBar` and `DESIGN.md` and never duplicate them. The shared `TranscriberActionBar` footer height is agreed with the integrator at 38 points, matching `design-system/organisms/action-bar.swift:39`, and recorded in `scratch/011-001-api.md` so sibling 001's 37 point rows align to 38 when both land. A missing shared token or component is recorded for 011, 001 or this child, never filled with a private raw value. Shared-file changes go through the integrator. | Parent 5.2, amendment A7 |
| X-003 | Menus. Every dropdown, picker, menu, submenu and popover on a changed surface goes through the app's `TranscriberActionPanel` or `TranscriberMenuTrigger`. Never a native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, `.pickerStyle(.menu)`, `.contextMenu` or a menu `.popover`. This includes block type, Turn into, Color, More types, Move to, slash inserter, Action item for, Insert from transcript, overflow, owner and due pickers, link entry and the meetings sort menu. | Parent CC-5 |
| X-004 | Tokens only. No raw colour, radius, spacing, type or motion literal in main-window sources. New values are theme roles or `NotesEditorMetrics` entries, with manifest, role map and `tokens.json` export. `DesignSystemConventionTests` and `design-system-baseline.tsv` stay at or below baseline. | Parent CC-6 |
| X-005 | Design system first. Every child uses and updates the design system: tokens in `app/design-system/tokens`, `components.json`, a component page per new or changed component, the README five-heading entries with linked references, `design-system.html` anchors and specimens, and the sections of `app/design-system/DESIGN.md` it touches. Components follow the atom, molecule and organism tiers with one shared component per pattern and no page-local copies. This child adds `TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberBlockHandle`, `TranscriberPageActions` and `NotesEditorMetrics`, updates `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar` and `TranscriberTimeLink` where usage changes, and reuses `TranscriberCard`, `TranscriberPaneHeader`, `TranscriberListRow`, `TranscriberAvatarStack`, `TranscriberPersonCard`, `TranscriberSegmentedControl`, `TranscriberActionBar` and `TranscriberNotice`. | Operator, 2026-12-19, and DESIGN-NOTES line 8 and 9 |
| X-006 | Dark only and local only. The editor uses the one Dark appearance. Autosave, Ask and suggestions stay on this Mac under the app's existing model configuration. No cloud, account, sharing or sync flow is added. | Parent CC-7 |
| X-007 | Invented fixtures only. No real names, email addresses or private meeting content in tracked files. Use the invented fixture people and meetings from the boards and renders. The operator reference images in `notes-editor-refs/` stay untracked and are never copied into the packet or fixtures. | Parent CC-8 |
| X-008 | Prose hygiene. No em dashes and no semicolons in prose, docs, notes and copy. | Parent CC-9 |
| X-009 | Comment hygiene. Code comments explain the durable why only and never name a packet, task, requirement or acceptance id. | Parent CC-10 |
| X-010 | Undo and redo across blocks. One undo stack in the single TextKit 2 editor covers typing, mark toggles, block conversions, checkbox toggles, owner, due and timestamp edits, add, remove, duplicate, delete, slash inserts, drag and drop moves including cross-owner moves, Accept suggestion, summary preview Accept and link insertion. Each user action is one undo step even when it changes two blocks or two owner groups. Toolbar Undo and Redo reflect availability and drive the same manager as `⌘Z` and `⇧⌘Z`, with selection restored. | Brief, DESIGN-NOTES line 13 |
| X-011 | IME composition. Marked text for Japanese, Chinese and Korean input survives block styling, caret tracking, toolbar commands, slash detection and autosave. No attribute rewrite, serialization that drops marked text or persisted write happens while composition is active. Pending style or autosave work runs once composition commits. | Parent CC-11, brief |
| X-012 | VoiceOver for blocks, handles and drag. Each block exposes its semantic role and content (heading level, paragraph, list item, task with checked state, quote, callout, code, toggle, divider). The plus and grip controls are focusable with labels naming the block, the block menu and selection bubble are fully keyboard and VoiceOver operable, chips announce label, current value and choices, the suggestion card announces skill, proposal and actions, and drag has the keyboard `Move to` alternative with a spoken move announcement. No action is drag-only. Operator VoiceOver rows stay deferred in `scratch/manual.md`. | Parent CC-11, brief |
| X-013 | Reduce Motion. Motion honours `accessibilityReduceMotion`. With Reduce Motion on, handle and bubble reveals, panel fades, the drag preview tilt and spring, drop indicator movement, block reorder animation, suggestion card transition and auto-scroll snap instead of animating, and every function stays the same. | Parent CC-11, brief |
| X-014 | Lossless Markdown round trip and corpus test. Reading and serializing an unchanged note returns byte-identical Markdown for every fixture note (`SampleLibrary.longNotes`, `fullMarkdownNotes`, `notes`, empty notes and legacy editor output), every template output (`MeetingTemplatesPageLogic.starterSkeleton()`, `MeetingTemplatesPageLogic.skeletonFromPromptHeadings(_:)` over `SampleLibrary.headedTemplatePrompt`, and the structured and prompt-only previews), the raw transcript fallback notes, Windows CRLF line endings, trailing newline variants, setext headings, tables, nested and loose lists, code fences with backticks and tildes, raw HTML, images, escaped pipes, hard breaks, `***` and `___` rules and mixed bullet markers. Unmodeled constructs keep their exact source slice. A modeled edit changes only its own block slice and stays idempotent. The proposed `<span data-color="amber">` and `<a id="b7"></a>` extensions round-trip. A corpus test suite proves all of it. | Brief, DESIGN-NOTES lines 10 to 12, 15 |
| X-015 | Editor engine decision and spike first. The chosen engine is one TextKit 2 text view (`NSTextView` with `NSTextLayoutManager` and `NSTextContentStorage`) representing all blocks for continuous selection, input composition, accessibility and one undo stack. The rejected alternative is a stack of per-block text views, which simplifies drag but needs selection and undo coordinated across editors. The riskiest part is preserving Markdown, source links and selection through cross-block edits and undo. A timeboxed spike task runs first to prove block styling, inline chip hit-testing, continuous selection, marked-text IME, cross-block undo grouping, serialization and performance on `fullMarkdownNotes`, recording its result in `scratch/engine-spike.md`. If the spike disproves the engine, the evidence is recorded and the engine choice is revisited before building. | Design notes lines 13 and 15, brief |
| X-016 | Code style and Mistral review. Code follows `sk-code` and the local Skilled Transcriber style with module headers, MARK sections, naming, no dead code and inline comments explaining the durable why. The tasks end with a Mistral review of component architecture, a Mistral review of code style and a Mistral review of comments. The checklist has one row for each review and every finding is fixed or cited before close. | Operator, 2026-12-19, and brief |
| X-017 | Acceptance and proof. Re-render the nine boards at authored sizes (Editor, Drag, Block, Slash, Select, Review and Tasks at 1440 by 900, Narrow at 740 by 900, Actions at 840 by 540), record a side-by-side check against each approved board PNG with render paths and result in `scratch/side-by-side.md`, print the fork build `ok` line and `build exit=0`, pass two full gate runs with zero failures and equal test counts at or above the recorded build baseline (never below 3182 tests), pass every automated leg of `scripts/done-check.sh` with only operator manual and VoiceOver rows open, print `RESULT: PASSED` from `validate.sh <folder> --strict --no-recursive` and cover all 25 mockup and 20 cross-cutting requirements. | Parent 5.4, brief |
| X-018 | Product docs and checkers. Update the design-system manifest, README, HTML catalogue, `DESIGN.md`, tokens, role map, feature catalog, manual testing playbook, changelog, architecture and source READMEs this change touches, and keep the catalog anchor, playbook scenario, convention and README image checkers at or under their planning baselines. Commit locally on the lane branch with a body and the child Spec trailer, never `--no-verify`, never attribution lines, never push and never install. | Parent CC-12, brief |
| X-019 | Common actions are always visible and clickable. Command-K stays as the power path, and no common action is reachable only through a shortcut menu. Return stays reserved for typing. | Parent CC-14, operator amendment A7 |
| X-020 | Board ledger: this child's nine rows in the machine-readable board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to its nine approved source boards in `proposals/astra-2026-12-19/notes-editor` (Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions). Each row records its unique source id and source hash, exact viewport (1440x900 for Editor, Drag, Block, Slash, Select, Review and Tasks, 740x900 for Narrow and 840x540 for Actions), proposed region for comparisons, fixture and state, production route, owner, test, actual render and render hash, code SHA, side-by-side decision and fixes. The ledger requires set equality with the approved source folder and real interactive flows. A child closes only on two passing child gate runs plus its automated done-checks and complete ledger rows. A collage, screenshot viewer, repeated render or deferred board cannot close a child. Review is Dark at board size, narrow and wide, with empty, loading and error states, keyboard, accessibility and reduced motion. | Parent CC-13, parent 5.4 item 7 and 5.6 |

### 4.3 Search highlight call sites and 012 scope

The parent section 5.1 ledger holds the full scan and the owning children. This child adds no private tint helper. The notes search target that `MeetingSearchTarget.locate` and `applySearchTarget` route to Notes enters the editable notes surface this packet builds, so 012 renders its match ranges through 011's shared highlight.

| Call site | Today | Required change in 012 | Owner |
|-----------|-------|------------------------|-------|
| `meeting-notes-view.swift:11, 63, 91, 105, 106, 112, 113, 114` | `highlightedRange` tints the whole block with `surfaceSelected` and scrolls it into view | Render the shared highlight on matching note text inside the block editor, keep citation range, playback row tint and selection plate separate, and use `TranscriberMatchCount` where a count shows | 001 installs, 012 adopts on the editable notes surface |
| `meeting-detail-view.swift:251, 365, 897, 916, 925, 1044, 1048, 1052` and `3469, 3488, 3496, 3532, 3555, 3558, 3716, 3717, 3737, 3743, 3822` | Transcript find bar and bubble find tint | Owned by 001. 012 keeps transcript find behavior and its 011 consumption intact while changing the tab action row and footer | 001 |
| `design-system/tokens/theme.swift:299, 302, 303` | Old `searchMatchOpacity` and `searchMatch` pair | 011 replaces them with one `searchHighlight` role. 012 consumes `searchHighlight` and adds no second highlight role | 011 |
| `design-system/molecules/list-row.swift`, `search-bar.swift`, `field-style.swift`, `transcriber-inline-table.swift`, `activity-list-layout.swift` | Shared highlight row slots, match count style, resting text hooks and activity count | Owned by 011. 012 does not duplicate or alter them | 011 |

Test surfaces that move or change with 012: `meeting-notes-inline-markdown-tests.swift`, `meeting-notes-checkbox-tests.swift`, `meeting-notes-markdown-block-tests.swift`, `markdown-editor-zoom-tests.swift` and the notes cases in `screenshot-reference-render-tests.swift`. New shared-highlight consumption assertions live in `notes-block-editor-tests.swift`.

### 4.4 Design system deliverables

| Deliverable | Tier | Swift type | Action | Reference direction |
|-------------|------|------------|--------|---------------------|
| Notes toolbar | 2 | `TranscriberNotesToolbar` with `NotesToolbarModel` | New organism Root with model, slots and tests, compact overflow at 624 points | Untitled UI Button Group and Radix Toolbar, named in DESIGN-NOTES line 9 |
| Selection bubble | 2 | `TranscriberSelectionBubble` with `SelectionBubbleModel` | New organism Root with model, slots and tests | Untitled UI Button Group and Radix Popover, named in DESIGN-NOTES line 9 |
| Block handle | 1 | `TranscriberBlockHandle` | New molecule for `+` and grip controls with drag source and keyboard actions | React Aria drag and drop, named in DESIGN-NOTES line 9 |
| Page actions | 1 | `TranscriberPageActions` | New molecule for the always-visible page action row on the meeting tabs, transcript tab and All meetings header | Untitled UI button groups and the board 9 action row |
| Action item row | 1 | `TranscriberActionItemRow` | Update with the editable block variant, fixed 120 point owner chip, 90 point due chip, timestamp chip and owner and due menus through `TranscriberActionPanel` | Board 7 Tasks and board 1 Editor, extending 001 |
| Action bar | 1 (organisms folder) | `TranscriberActionBar` | Update for the saved status treatment and footer key caps on board 9 while keeping the 38 point height and existing slots | Board 9 Actions, existing Action bar page |
| Action panel | 2 | `TranscriberActionPanel` | Update with block action search, Turn into, Color, More types subpages and the two-column slash inserter groups and submenus | Board 3 Block and board 4 Slash, existing Action panel page |
| Time link | 1 | `TranscriberTimeLink` | Keep the shared source-time control and add the player seek role used by notes timestamp chips and links | Board 1 Editor and board 7 Tasks, extending 001 |
| Notes editor metrics | token | `NotesEditorMetrics` | New design-system metrics file holding the board geometry listed in the handoff and plan | Documented in `DESIGN.md` and component pages |

New components get a `components.json` entry with tier, Swift type, file, axes, slots, model where tier 2, README anchor, HTML anchor and component folder page under `app/design-system/components/<name>/README.md` following 011 amendment A1. The HTML anchors are `notes-toolbar`, `selection-bubble`, `block-handle` and `page-actions`. Existing entries for Action panel, Action item row, Action bar, Time link, Card, Pane header, List row, Avatar stack, Person card, Segmented control and Notice get their page, README, specimen and `DESIGN.md` sections updated where behaviour, slots or usage change. `DESIGN.md` records the notes editor engine decision, Markdown mapping, block menu and slash inserter usage, search highlight separation, motion including Reduce Motion, and the notes editor component sections. Any new theme role goes in `TranscriberPalette` and `TranscriberTheme`, the role map and `tokens.json`. The Action bar stays tier 1 in the manifest and lives in the organisms folder as `app/native/sources/native-app/design-system/organisms/action-bar.swift`.

### 4.5 Source coverage counts

| Source | Count | Requirement IDs |
|--------|-------|-----------------|
| Board 1 Editor | 5 | R-001 to R-005 |
| Board 2 Drag | 3 | R-006 to R-008 |
| Board 3 Block | 3 | R-009 to R-011 |
| Board 4 Slash | 2 | R-012 to R-013 |
| Board 5 Select | 3 | R-014 to R-016 |
| Board 6 Review | 2 | R-017 to R-018 |
| Board 7 Tasks | 2 | R-019 to R-020 |
| Board 8 Narrow | 2 | R-021 to R-022 |
| Board 9 Actions | 3 | R-023 to R-025 |
| Mockup total | 25 | R-001 to R-025 |
| High findings | 0 | None, this child has proposal boards only |
| Medium findings | 0 | None, this child has proposal boards only |
| Low findings | 0 | None, this child has proposal boards only |
| Cross-cutting | 20 | X-001 to X-020 |

Every approved board is covered. There are no audit findings for this child because its source folder is `proposals/astra-2026-12-19/notes-editor`.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The nine approved boards are built at their authored sizes (1440 by 900 for Editor, Drag, Block, Slash, Select, Review and Tasks, 740 by 900 for Narrow, 840 by 540 for Actions) and re-rendered with a recorded side-by-side check against each board PNG and no unexplained visual difference.
- **SC-002**: Notes are always editable with no edit mode, local autosave shows `Saved on this Mac`, the old `Edit notes` action and notes edit mode are gone, and source selection between AI notes and My notes still saves to the right source.
- **SC-003**: The persistent toolbar, hover and focus handles, drag preview and drop indicator, cross-owner task drop in one undo step, keyboard `Move to`, block action menu, Turn into subpages, slash inserter, selection bubble and Ask suggestion card with Accept and Discard work through the shared components and `TranscriberActionPanel`.
- **SC-004**: Action items render as blocks with owner, due and timestamp chips, edit chips in place through `TranscriberActionPanel`, derive owner groups and progress from tasks, support flat and grouped presentations and add rows, and timestamp links seek the saved recording player.
- **SC-005**: The TextKit 2 single-view engine decision and its riskiest part are recorded after the spike first, line, undo and redo across blocks, IME composition, VoiceOver for blocks, handles and drag, and Reduce Motion are covered by tests and checklist items.
- **SC-006**: Markdown round trip is lossless for every fixture note, template output, line ending case and unmodeled construct in `NotesMarkdownCorpusTests`, and the proposed color and block anchor extensions round-trip.
- **SC-007**: The visible page action row and the transcript tab and All meetings action bar patterns follow board 9 and the shared components, and the notes search target uses 011's `TranscriberSearchHighlight` and `TranscriberMatchCount` with selection, citation and playback states separate and no private tint helper.
- **SC-008**: Design-system manifest, README five-heading entries, HTML catalogue, component pages, `DESIGN.md` sections, tokens export and role map describe every new and changed component and token, and the four product checkers hold their baselines.
- **SC-009**: Build prints its ok line, two gate runs pass with zero failures and equal counts at or above the recorded baseline (never below 3182 tests), `scripts/done-check.sh` passes every automated leg with only operator rows open, `validate.sh` with `--strict --no-recursive` prints `RESULT: PASSED`, and the three Mistral reviews are recorded with findings closed.
- **SC-010**: This child's nine rows in `../board-ledger.json` are complete and set equal to the nine approved notes-editor boards with source ids and hashes, viewports, render paths and hashes, code SHA and side-by-side decisions, and common actions stay always visible and clickable with Command-K as the power path, no common action reachable only through a shortcut menu and Return reserved for typing.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The TextKit 2 single-view engine is the largest build risk because mixed block styling, inline chips, hit testing and attachment interactions must coexist with continuous selection, IME and one undo stack across blocks | High | Run the spike task first, keep the pure Markdown document and interaction models outside the view layer, fall back to a recorded engine re-decision only on spike evidence, and keep tests independent of view internals |
| Risk | The lossless Markdown round trip could rewrite existing notes when the model edits a block | High | Keep exact source slices for unmodeled constructs, test every fixture note and template output byte-for-byte, restrict modeled edits to the edited slice and keep idempotence checks in `NotesMarkdownCorpusTests` |
| Risk | Cross-owner drag, Move to, chip edits and Accept suggestion change more than one block, so undo could split into multiple steps | Medium | Register every compound operation with the editor's single undo manager as one grouped change, test undo and redo for each, and restore selection after undo |
| Risk | 012 builds after 001 and both touch `meeting-detail-view.swift` and `meetings-view.swift` | Medium | Read 001's landed commit and 011's landed names before writing, keep shared-file deltas with the integrator, record the landed API and the integrator-agreed 38 point `TranscriberActionBar` height in `scratch/011-001-api.md`, and align 001's 37 point rows to 38 when both land |
| Risk | Board 9 changes the transcript tab and All meetings action bars that 001 and 008 also describe | Medium | Land the shared `TranscriberPageActions` and `TranscriberActionBar` updates once, apply the board 9 pattern through the integrator, and keep existing 001 and 008 commands reachable behind the same pattern |
| Risk | The operator references in `notes-editor-refs/` show real names and private notes | High | Never copy them into tracked files, packet docs, fixtures or screenshots. Use the invented fixture people and meetings from the boards only |
| Risk | New components and metrics raise the raw literal ratchet or manifest parity findings | Medium | Put every value in `NotesEditorMetrics` or a theme role, update `components.json`, README, HTML and `tokens.json` in the same commit and run `DesignSystemConventionTests`, `DesignSystemManifestTests`, `DesignSystemCatalogTests` and `DesignTokenExportTests` |
| Risk | The build lane starts from a later head with more tests and changed docs anchors | Low | Record the real baseline at the build head in `scratch/baseline.md` and keep the gate floor at or above 3182 tests and the checker baselines at or under this planning baseline |
| Risk | Narrow width could hide commands or clip chips and action bars | Medium | Test 740 points and the 520 point minimum, keep every toolbar command reachable through the `More formatting` panel, keep page actions visible with shortened labels and assert no horizontal scroll |
| Risk | AI suggestion content could leave this Mac through an unintended provider | Medium | Use only the app's existing Ask model configuration path and provider catalog, label the card with the resolved provider, add no network client and keep tests on injected generators |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

### 7.1 Approved boards

| Board | Source file | Size | Surface |
|-------|-------------|------|---------|
| 1 Editor | `proposals/astra-2026-12-19/notes-editor/project/Editor.dc.html` | 1440x900 | Click anywhere to edit, persistent notes toolbar above the 720 point document, saved footer, 760 point column |
| 2 Drag | `.../Drag.dc.html` | 1440x900 | Hover plus and grip handles, action item owner groups, floating drag preview, drop line with dot, `Assign to Jordan Vale` label |
| 3 Block | `.../Block.dc.html` | 1440x900 | Block selected plate, block action panel with Search actions, Turn into second panel, Color, Move to, Copy link to block, Delete, Ask and Improve |
| 4 Slash | `.../Slash.dc.html` | 1440x900 | Slash trigger in an empty block, two-column Search blocks panel with Meeting, Text, Lists and Other blocks groups |
| 5 Select | `.../Select.dc.html` | 1440x900 | Selected task text plate, 460 point selection bubble with block type, marks, Ask and the four skills |
| 6 Review | `.../Review.dc.html` | 1440x900 | 696 point Ask suggestion card with skill title, `Ask · On this Mac`, proposal text, Discard and Accept |
| 7 Tasks | `.../Tasks.dc.html` | 1440x900 | Action items by owner, owner group headers with counts, task rows with owner, due and timestamp chips, add item rows |
| 8 Narrow | `.../Narrow.dc.html` | 740x900 | 68 point rail, 624 point content, compact toolbar with `More formatting` overflow, shortened page actions, saved footer |
| 9 Actions | `.../Actions.dc.html` | 840x540 | Transcript and meetings list action bar patterns with 48 point title rows, find and search rows, result rows and 38 point footers |

### 7.2 Editor engine decision

The engine is one TextKit 2 text view for the whole notes document, built on `NSTextLayoutManager` and `NSTextContentStorage` inside an `NSScrollView`. Blocks are styled ranges in one attributed string with paragraph and block decoration attributes, custom text attachments or overlay layers for checkboxes and chips, and overlay layers for the hover handle strip, drop indicator, selection bubble and suggestion card. One text view is the only design that gives continuous selection across blocks, native IME marked text and one `UndoManager` for cross-block edits without coordinating multiple first responders. The rejected alternative, a vertical stack of per-block text views, simplifies dragging each block but forces selection, focus, IME and undo to be coordinated across editors.

The riskiest part is preserving Markdown, source links and selection through cross-block edits and undo, as `DESIGN-NOTES.md` warns. The model mitigates it by keeping a pure `NotesBlockDocument` outside the view: every block carries its exact source slice, unmodeled constructs serialize that slice unchanged, modeled edits modify only their slice, and the editor commits block operations through one registered undo group. A spike task runs before any design-system or screen work. The spike proves block styling, chip hit-testing, continuous selection, marked text composition, cross-block undo grouping, serialize round trip, accessibility attributes, Reduce Motion behavior and layout time on `fullMarkdownNotes`, and records its result in `scratch/engine-spike.md`.

### 7.3 Markdown mapping and lossless round trip

The mapping follows `DESIGN-NOTES.md` lines 10 to 12:

| Element | Markdown |
|---------|----------|
| Paragraph | Plain text and blank lines |
| Headings | `#` through `###` are modeled, existing `####` to `######`, setext and other heading forms keep their source slice |
| Bullets | `-` |
| Numbered list | `1.` and continuing numbers |
| Quote | `>` |
| Callout | `> [!NOTE]` |
| Divider | `---` |
| Code block | Triple backtick fence, tilde fences preserved from source |
| Toggle | HTML `<details>` with `<summary>` |
| Bold | `**bold**` |
| Italic | `*italic*` |
| Underline | `<u>text</u>` |
| Strikethrough | `~~strike~~` |
| Inline code | Single backticks |
| Link | `[label](url)` |
| Color extension | `<span data-color="amber">text</span>` |
| Block link extension | `<a id="b7"></a>` stable local anchor |
| Task | `- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)` and `[x]` for checked |
| Transcript insert | `> excerpt [08:24](#t=506)` |

Owner slugs derive from the person's lowercase hyphenated name, due dates store ISO `YYYY-MM-DD`, timestamps store seconds in `#t=<seconds>` and display `mm:ss`. Existing notes that carry tables, nested or loose lists, code fences, raw HTML, images, escaped pipes, hard breaks, mixed bullet markers, setext headings, `***` or `___` rules or unknown blocks are never rewritten by parsing. The proposed extensions are read and written only when the operator uses color or block links. `NotesMarkdownCorpusTests` covers fixture notes (`SampleLibrary.longNotes`, `fullMarkdownNotes`, `notes`, empty, CRLF, trailing newline variants and legacy editor output), template outputs (`MeetingTemplatesPageLogic.starterSkeleton()`, `MeetingTemplatesPageLogic.skeletonFromPromptHeadings(_:)` over `SampleLibrary.headedTemplatePrompt`, structured and prompt-only previews) and the raw transcript fallback notes.

### 7.4 Component and interaction ownership

The block editor lives in `meeting-detail-view.swift` for the Notes tab on finished, note-only, recording and processing meetings. `MeetingNotesView` stays for read-only notes uses (meetings list previews, Granola original notes and other non-editor hosts) and shares document helpers where useful. `MarkdownRichTextEditor` is deleted after its zoom tests and toolbar expectations move to the block editor and `meeting-notes-view.swift` keeps `MarkdownInlineParser` for previews.

The toolbar is `TranscriberNotesToolbar`. The selection bubble is `TranscriberSelectionBubble`. The handles are `TranscriberBlockHandle`. The page action row is `TranscriberPageActions`. Block command menus and the slash inserter are configurations of `TranscriberActionPanel` with shared models, never private copies. Action item rows use the updated `TranscriberActionItemRow`. Timestamp chips and links use the updated `TranscriberTimeLink`. The action footers use `TranscriberActionBar` at 38 points. The page uses `TranscriberCard`, `TranscriberPaneHeader`, `TranscriberListRow`, `TranscriberAvatarStack`, `TranscriberPersonCard`, `TranscriberSegmentedControl` and `TranscriberNotice` as `DESIGN-NOTES.md` line 8 directs.

Ask uses the existing Ask model configuration. Selection skills build a request from the selected text, skill prompt and only the context the skill needs, then route through an injectable generator backed by the app's existing model client. Page Ask keeps the meeting chat. Toolbar Ask targets the block or selection. Regenerated summaries preview in the same suggestion card before replacing formatted notes.

### 7.5 Search highlight, selection, citation and playback

The notes search target uses 011's `TranscriberSearchHighlight` ranges and `searchHighlight` role with `TranscriberMatchCount` wording where a count appears. The selection plate uses the neutral selection role, the citation range uses its citation role and the playback row tint uses its playback role. No state imitates another. The block editor adds no private tint helper.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator in this non-interactive planning run:

1. Editor engine: one TextKit 2 text view (`NSTextView` with `NSTextLayoutManager` and `NSTextContentStorage`) as recommended in `DESIGN-NOTES.md` lines 13 to 15, with a spike task first and `scratch/engine-spike.md` recording the result and riskiest part (preserving Markdown, source links and selection through cross-block edits and undo).
2. The status is `Planned: child planned in the design wave on 2026-12-19, build not started`. All tasks, checklist rows and acceptance criteria start open.
3. Build order: 011 foundation first, then 001 lands the meeting page, then 012 builds after 001. If 011 or 001 landed names differ from this spec, the build lane reads the landed names into `scratch/011-001-api.md` and updates references instead of duplicating them.
4. Action item presentations: the flat list (Editor, Block, Slash, Select, Review and Narrow boards) is the default document presentation. The owner-grouped presentation (Tasks and Drag boards) is entered through an `Action items` block action menu item `Group by owner` or by choosing `Action item for…` in the slash inserter, and grouping never changes stored Markdown. Group order follows meeting people order then first-seen task order.
5. Task metadata lives in the note text using `@owner(slug)`, `@due(YYYY-MM-DD)` and `[mm:ss](#t=<seconds>)`. A task without an owner appears ungrouped in flat presentation and in an `Unassigned` group when grouping is on. Editing owner chip choices lists the meeting's people and existing note owners.
6. Timestamp insert uses the current playback time when a saved recording has a playhead, the current meeting elapsed time while recording, and the current clock mark like the existing `MeetingMark` when neither exists. Timestamp chips and links seek the saved recording player to the same seconds, and with no saved playback they navigate to the matching transcript turn where one exists.
7. Ask suggestions use the app's existing Ask model configuration path. The card shows `Ask · On this Mac` for an on-device model and `Ask · <provider label>` otherwise. Accept replaces only the selected text or target block in one undo step. Discard leaves the original untouched. Regenerated summaries preview in the same card before replacing formatted notes.
8. Link creation uses an inline URL field styled with the shared field style and commits through `TranscriberActionPanel` or the bubble without a native dialog. `Copy link to block` writes the proposed `<a id="b7"></a>` anchor at the block and copies an in-app link with local feedback only.
9. New design-system types are `TranscriberNotesToolbar` with `NotesToolbarModel`, `TranscriberSelectionBubble` with `SelectionBubbleModel`, `TranscriberBlockHandle`, `TranscriberPageActions` and `NotesEditorMetrics`, with HTML anchors `notes-toolbar`, `selection-bubble`, `block-handle` and `page-actions`. The new suite names are `NotesBlockEditorTests`, `NotesMarkdownCorpusTests` and `NotesBlockEditorSpikeTests`.
10. `NotesEditorMetrics` holds the board geometry: toolbar height 40, toolbar width 760, narrow toolbar width 624, toolbar corner 8, toolbar button height 28, block row height 40, block menu width 268, Turn into panel width 224, slash panel width 486, selection bubble width 460, suggestion card width 696, suggestion card corner 12, panel corner 12, panel padding 6, menu row height 32, task row height 40, owner chip width 120, due chip width 90, chip height 22, group header height 32, group add row height 30, action header height 48, action row height 42, page action height 28, action footer height 38, agreed with the integrator in `scratch/011-001-api.md`, drag preview width 660, drop indicator height 2, handle strip width 46, prose width 720 and narrow content width 624. Any missing theme role goes into `TranscriberPalette` and `TranscriberTheme` and the token export.
11. Approved-size renders are planned as `04p-notes-editor-1440`, `04q-notes-drag-1440`, `04r-notes-block-menu-1440`, `04s-notes-slash-1440`, `04t-notes-select-1440`, `04u-notes-review-1440`, `04v-notes-tasks-1440`, `04w-notes-narrow-740` and `04x-notes-actions-840`. Standard-size meeting shots that show the changed surfaces are updated too. Side-by-side rows are named Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions in `scratch/side-by-side.md`.
12. The gate floor is 3182 tests from the 110 close, recorded again at the build head after 011 and 001 land and raised if the start count is higher. The four checkers keep this planning head baseline: catalog anchor violations at most 40, playbook 0, convention 0 and README images PASS after the index head is updated by the build.
13. Manual and VoiceOver checks that need the installed app stay deferred to the operator in `scratch/manual.md` and are the only allowed open rows in the done-check. The build lane records its logs in `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/render.log`, `scratch/check-set.log`, `scratch/engine-spike.md` and `scratch/side-by-side.md`.
14. Operator amendment A7 adds this child 012 and updates the parent 115 phase map, build order, child count and board ledger counts only. This planning run edits no other child folder and no track root summary row. Operator amendments A2 to A6 stay in packet 116. The operator reference images in `notes-editor-refs/` stay untracked and are never copied into tracked files.

Open questions for the operator:

- None blocking. Each default above is recorded as "default, pending operator" for the build lane and the operator to confirm.
<!-- /ANCHOR:questions -->

---

## RELATED DOCUMENTS

- **Parent specification**: `../spec.md` (design review wave, call-site ledger, build order, operator rules and board ledger)
- **Implementation Plan**: `plan.md`
- **Task Breakdown**: `tasks.md`
- **Verification Checklist**: `tasks.md` and `checklist.md`
- **Acceptance Criteria**: `acceptance-criteria.md`
- **Approved boards**: `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/notes-editor/DESIGN-NOTES.md`, `png/` and `project/*.dc.html`
- **Operator references**: `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/notes-editor-refs/` (design direction only, never copied)
- **Operator picks**: `/Users/michelkerkmeester/transcriber-recovery/proposals/astra-2026-12-19/operator-picks.md` update 2026-12-19 08:45
- **Operator amendments**: `/Users/michelkerkmeester/transcriber-recovery/lanes/design-briefs/amendments.md` section A7
- **Model packets**: `../001-meeting-page/` and `../../112-merged-meetings-browser/`
- **Design system**: `app/design-system/README.md`, `tokens/tokens.json`, `components.json` and `DESIGN.md` created by 011
- **Current code**: `app/native/sources/native-app/markdown-rich-text-editor.swift`, `meeting-notes-view.swift`, `markdown-inline-parser.swift` and `meeting-detail-view.swift`
- **Chart reference and onboarding research**: not applicable to this child
- **Graph Metadata**: See `graph-metadata.json`
