---
title: "Implementation Plan: Phase 012: notes block editor"
description: "How the always-editable notes block editor lands after 001 and on the 011 foundation: the TextKit 2 single-view spike first, the pure notes document and interaction models, the lossless Markdown corpus tests, the Notes toolbar, selection bubble, block handle and page actions components, the board interactions, the Ask suggestion and summary preview, the transcript and meetings action bars, design-system and product docs, nine authored-size renders, two gates, the done-check and three Mistral reviews."
trigger_phrases:
  - "notes block editor plan"
  - "always editable notes plan"
  - "notes toolbar plan"
  - "markdown round trip plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 012: notes block editor

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing, Markdown |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Design system** | `app/design-system` manifest, tokens, component folders, README index, HTML catalogue and `DESIGN.md` created by 011 |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice through `/Users/michelkerkmeester/transcriber-recovery/q061-work/bin/gate.sh` with the shared cache |
| **Branch** | `design-012b` planning clone, build lane starts after `001-meeting-page` lands |
| **Base head** | `5bc5a658` for planning |
| **Sources** | `proposals/astra-2026-12-19/notes-editor/` with `DESIGN-NOTES.md`, `png/` and `project/*.dc.html`, plus `notes-editor-refs/` for design direction only |
| **Tests** | `NotesBlockEditorSpikeTests`, `NotesBlockEditorTests`, `NotesMarkdownCorpusTests` and the updated existing notes and design-system suites |

### Overview

Build one always-editable notes block editor inside the meeting page, replacing the mode-based `MarkdownRichTextEditor` with a TextKit 2 single-view editor and a pure Markdown block model. Start with the spike that proves the engine and record the decision and its riskiest part. Then add `NotesEditorMetrics`, the shared `TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberBlockHandle` and `TranscriberPageActions` components, and extend `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar` and `TranscriberTimeLink`. Build the block document and interaction models with a lossless Markdown corpus test over fixture notes and template outputs. Wire the meeting Notes surface to the editor with local autosave and no edit mode, add hover and focus handles, drag and cross-owner task moves, keyboard `Move to`, the block action menu and Turn into subpages, the slash inserter, the selection bubble and formatting marks, the Ask suggestion card and regenerate preview, action item chips and owner groups, and timestamp seek. Apply the visible page action row and the transcript and All meetings action bar patterns from board 9 through the integrator. Update the design system, product docs, renders and packet records, then close on two gates, the done-check, validation and the three Mistral reviews.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- 011 has landed `TranscriberSearchHighlight`, `TranscriberMatchCount`, `searchHighlight`, chart roles and `app/design-system/DESIGN.md`, and 001 has landed the meeting page, `TranscriberTimeLink`, `TranscriberActionItemRow`, `TranscriberActionBar` and the notes surface this packet extends. Both landed APIs are recorded in `scratch/011-001-api.md`.
- The nine approved boards, `DESIGN-NOTES.md`, the nine `project/*.dc.html` sources and the operator references are read, the six reference images are used for direction only and never copied into tracked files.
- The build head baseline is recorded in `scratch/baseline.md`: gate test count (floor 3182), checker outputs (catalog violations at most 40, playbook 0, convention 0, README images status) and the screenshot counts.
- The TextKit 2 engine decision, its alternatives and its riskiest part are recorded in `spec.md` section 7.2 and `scratch/engine-spike.md` from the spike task before feature work starts.

### Definition of Done

- [ ] The nine approved boards are built at authored sizes and the 25 mockup requirements R-001 to R-025 and 20 cross-cutting requirements X-001 to X-020 are met and proven.
- [ ] The nine board ledger rows for Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions are complete in `../board-ledger.json`, set equal to the nine approved source boards, with source id and source hash, viewport, render path and render hash, code SHA and side-by-side decision.
- [ ] Common actions stay always visible and clickable, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing.
- [ ] Notes are always editable with no edit mode, local autosave shows `Saved on this Mac`, and the old `Edit notes` path and `markdown-rich-text-editor.swift` are gone.
- [ ] The TextKit 2 single-view spike passed and its risks, especially Markdown, source links and selection through cross-block edits and undo, are covered by tests.
- [ ] `NotesMarkdownCorpusTests` proves a byte-identical round trip for every fixture note, template output, raw fallback, line ending and unmodeled construct, and proves edits change only their slice.
- [ ] `TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberBlockHandle`, `TranscriberPageActions` and `NotesEditorMetrics` are in the design system with tests, component pages, README, HTML and `DESIGN.md` sections, and `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar` and `TranscriberTimeLink` updates are registered.
- [ ] Drag and drop including cross-owner task moves, keyboard `Move to`, block action menu, Turn into, More types, slash inserter, selection bubble, Ask suggestion Accept and Discard, regenerate preview, chips, owner groups and timestamp seek work through shared components and `TranscriberActionPanel`.
- [ ] Undo and redo across blocks, IME composition, VoiceOver for blocks, handles and drag, and Reduce Motion are implemented and tested.
- [ ] The notes search target uses 011's shared highlight and count style, selection plate, citation and playback states stay separate, and 012 adds no private tint helper.
- [ ] The nine authored-size renders exist, are indexed, pass `check_set.py` with plain `python3`, and `scratch/side-by-side.md` records each board comparison with paths and result.
- [ ] Build prints its ok line and `build exit=0` under a bound head, two gate runs pass with zero failures and equal counts at or above the recorded baseline (never below 3182 tests), and the new suites are in `TEST_FILTERS`.
- [ ] `scripts/done-check.sh` passes every automated leg with only operator manual and VoiceOver rows open, `validate.sh` with `--strict --no-recursive` prints `RESULT: PASSED`, and the three Mistral reviews are recorded with findings closed.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One always-editable TextKit 2 text view represents the whole notes document for continuous selection, input composition, accessibility and one undo stack. All Markdown semantics live in a pure model outside the view so reading and writing are lossless and testable without AppKit. Shared interaction and presentation live in tiered design-system components and pure models. Model calls for suggestions go through one injectable Ask adapter built on the app's existing model configuration. Screens read semantic theme roles and `NotesEditorMetrics` only.

### Key Components

- **Engine and coordinator.** `NotesBlockEditor` in `notes-block-editor.swift` hosts an `NSScrollView` with one `NSTextView` backed by TextKit 2 (`NSTextLayoutManager` and `NSTextContentStorage`). The coordinator owns block styling, caret and selection observation, marked-text awareness, undo registration, accessibility attributes, overlay geometry for handles, drop indicator, selection bubble and suggestion card, and commit callbacks to the document and autosave path. It never serializes Markdown while composition is active and defers pending style or zoom work until composition ends.
- **Pure document model.** `NotesBlockDocument`, `NotesBlock` and `NotesTaskMetadata` in `notes-block-document.swift` parse stored Markdown into blocks with exact source slices. Modeled blocks cover paragraphs, headings 1 to 3, bulleted, numbered and task lists, quotes, callouts, dividers, code fences, toggles, inline marks, links, color spans and block anchors. Every other construct (setext headings, tables, nested and loose lists, tilde fences, raw HTML, images, escaped pipes, hard breaks, mixed markers and unknown blocks) keeps its exact source slice and serializes unchanged. Task metadata stores `@owner(slug)`, `@due(YYYY-MM-DD)` and `[mm:ss](#t=<seconds>)`, derives owner groups, order and progress, and maps slugs and dates to display labels. Serializing an unedited document returns the original bytes.
- **Pure interaction model.** `NotesBlockInteractions` in `notes-block-interactions.swift` computes block moves, cross-owner drop results, keyboard Move to targets, duplicate, delete, block link anchors, color and Turn into conversions, slash insert intents, chip edits, formatting toggle ranges and link wrapping. Every compound operation returns one edit that the editor registers as one undo group, including a cross-owner task move that changes owner and position together while keeping due date and source link.
- **Ask suggestion model.** `NotesSuggestionModel` and the Ask adapter in `notes-ai-suggestions.swift` build skill requests (Improve writing, Proofread, Shorten, block Improve, Ask about block), resolve the existing Ask model configuration, label the provider (`Ask · On this Mac` for an on-device model and `Ask · <provider>` otherwise), and drive Accept, Discard, pending, error and regenerate summary preview states. Accept replaces only the selected text or target block in one undo step. Discard keeps the original.
- **Notes toolbar.** `TranscriberNotesToolbar` and `NotesToolbarModel` in `design-system/organisms/notes-toolbar.swift` render the persistent 40 point toolbar: Undo, Redo, block-type dropdown through `TranscriberActionPanel`, inline marks, block commands, Improve and Ask, with the selected states, disabled states, keyboard traversal and the compact `More formatting` overflow at 624 points.
- **Selection bubble.** `TranscriberSelectionBubble` and `SelectionBubbleModel` in `design-system/organisms/selection-bubble.swift` render the 460 point floating bubble with block type, inline marks, Ask and the second row of skills, anchored above the selection, keyboard and VoiceOver reachable, and reduced-motion aware.
- **Block handle.** `TranscriberBlockHandle` in `design-system/molecules/block-handle.swift` renders the `+` and grip controls revealed on hover or focus, provides the drag source, opens the block action menu and exposes keyboard equivalents. The drop indicator, floating preview and `Assign to <Owner>` label are rendered on the editor overlay driven by the interaction model.
- **Action panel extensions.** `TranscriberActionPanel` gains the shared models needed for the block action menu (Search actions, Turn into, Color, More types, Duplicate, Move to, Copy link to block, Delete, Ask about this block, Improve) and the two-column slash inserter (Search blocks, Meeting, Text, Lists and Other blocks groups, submenus for Action item for and Insert from transcript). Every menu, picker, submenu and overflow in this packet uses `TranscriberActionPanel` or `TranscriberMenuTrigger`.
- **Action item row and timestamp link.** `TranscriberActionItemRow` gains the editable block variant with the 120 point owner chip, 90 point due chip and timestamp chip, with owner and due menus through `TranscriberActionPanel` and tests for the exact Markdown metadata. `TranscriberTimeLink` keeps the shared time control and adds the player seek role used by notes timestamp chips and links.
- **Page actions and action bar.** `TranscriberPageActions` in `design-system/molecules/page-actions.swift` renders the 48 point title row with always-visible labelled actions. `TranscriberActionBar` carries the saved status treatment and 38 point footer pattern in `design-system/organisms/action-bar.swift`, the height agreed with the integrator in `scratch/011-001-api.md` so sibling 001's 37 point rows align to 38 when both land. The meeting page applies the page action row beside the Notes and Transcript tabs, the transcript tab action bar, and the All meetings list action bar through the integrator with 008.
- **Search highlight consumption.** The notes search target renders through 011's `TranscriberSearchHighlight` with `TranscriberMatchCount` wording. Selection plate, citation range and playback row tint keep their own roles. No private tint helper exists in 012 files.
- **Metrics and tokens.** `NotesEditorMetrics` in `design-system/tokens/notes-editor-metrics.swift` holds every board geometry value named in spec section 8 default 10. Any missing semantic theme role joins `TranscriberPalette` and `TranscriberTheme` and is exported to `tokens.json` and `styles/mapping.md`.

### Data Flow

Stored notes Markdown (formatted notes or manual notes) enters `NotesBlockDocument.parse`. The editor draws the blocks in one TextKit 2 text view. Typing and block actions update the document and draft, register one undo step, publish Markdown through the existing local save path (`cacheMeetingManualNotes` and `updateMeetingManualNotes`, or `updateMeetingNotes` for generated notes) with a debounce, and update the saved status after readback. A note search target or citation range becomes explicit ranges for the shared highlight. Selection, drag, slash and block menu gestures flow into `NotesBlockInteractions`, which returns one edit and one undo entry. Selection skills and block Improve flow into `NotesSuggestionModel`, which calls the injected Ask generator and returns a proposal for the Review card. Accept applies one undoable edit to the selected range or block. Regenerate summary captures the existing snapshot, previews in the same card and replaces formatted notes only on Accept. The action bar footers read the same saved status and invoke the existing copy, Ask window and actions panel commands.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. **Setup, engine spike and design-system foundation**: read the nine boards and notes, record the 011 and 001 landed API and the build baseline, run the TextKit 2 single-view spike first and record `scratch/engine-spike.md`, add `NotesEditorMetrics`, `TranscriberBlockHandle`, `TranscriberNotesToolbar`, `TranscriberSelectionBubble`, `TranscriberPageActions`, the `TranscriberActionPanel`, `TranscriberActionItemRow`, `TranscriberActionBar` and `TranscriberTimeLink` updates, and the pure document and interaction models with the corpus test.
2. **Implementation**: build the TextKit 2 block editor, always-editable notes with local autosave and no edit mode, the persistent toolbar and narrow overflow, hover plus and grip handles, drag preview, drop indicator and one-step cross-owner moves, keyboard Move to, the block action menu and Turn into subpages, the slash inserter and insert commands, the selection bubble, formatting marks and link entry, Ask suggestions with Accept and Discard and regenerate preview, action item chips, owner groups, progress and add rows, timestamp seek, the notes search target through the shared highlight, the page action row, the transcript tab action bar and the All meetings action bar pattern through the integrator, narrow layout, undo and redo, IME, VoiceOver and Reduce Motion, then delete the mode-based editor and update existing tests and `TEST_FILTERS`.
3. **Design system, docs and renders**: update `components.json`, component folder pages, README entries, HTML anchors and specimens, `DESIGN.md`, tokens export and role map, feature catalog, playbook, changelog, architecture and source READMEs, then add the nine authored-size render shots, run the render and `check_set.py`, write the side-by-side record and this child's nine rows in the parent board ledger, and keep the four product checkers at baseline.
4. **Verification and Mistral review**: build, run the gate twice, run `scripts/done-check.sh`, validate with `--strict --no-recursive`, leave the operator manual and VoiceOver rows open, and finish with the three Mistral reviews of component architecture, code style and comments.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Spike | TextKit 2 single view block styling, continuous selection, marked text, one undo stack across a block move, serialization round trip, accessibility attributes and layout time on `fullMarkdownNotes` | `NotesBlockEditorSpikeTests` in `notes-block-editor-spike-tests.swift` |
| Unit, model | Markdown parse and serialize, source slices, task metadata and slugs, owner groups and progress, flat and grouped tasks, drag and drop results, cross-owner one-step undo, block transforms, slash intents, mark toggles, link wrapping, block anchors, color spans, Ask provider label, Accept and Discard, regenerate preview | `NotesMarkdownCorpusTests` and `NotesBlockEditorTests` |
| UI and accessibility | Always-editable caret, toolbar states and overflow, handles, drop indicator, selection bubble, suggestion card, chip menus, page action row, transcript and meetings action bars, narrow 740 and 520 widths, VoiceOver labels and roles, Reduce Motion snap, IME preservation, undo and redo across blocks | `NotesBlockEditorTests` with pure models and hosting checks |
| Design system | Manifest parity and unlisted findings, catalog folder pages and symlinks, token export, raw-literal convention ratchet, new component models | `DesignSystemManifestTests`, `DesignSystemCatalogTests`, `DesignTokenExportTests`, `DesignSystemConventionTests`, `DesignSystemComponentsTests` |
| Search highlight | Shared highlight ranges on notes text, count style where shown, selection plate, citation and playback separation, no private tint helper in 012 files | `NotesBlockEditorTests` and the 011 suites |
| Visual | Nine authored-size renders (`04p-notes-editor-1440`, `04q-notes-drag-1440`, `04r-notes-block-menu-1440`, `04s-notes-slash-1440`, `04t-notes-select-1440`, `04u-notes-review-1440`, `04v-notes-tasks-1440`, `04w-notes-narrow-740`, `04x-notes-actions-840`), updated standard shots, `check_set.py` and `scratch/side-by-side.md` against the nine board PNGs | `ScreenshotReferenceRenderTests` with `TRANSCRIBER_SCREENSHOT_RENDER=1` and a synthetic `CFFIXED_USER_HOME` |
| Build and gate | Fork build with the ok line then two full filtered gate runs at equal counts and zero failures at or above the recorded baseline (never below 3182 tests) | `scripts/fork.sh build` and `/Users/michelkerkmeester/transcriber-recovery/q061-work/bin/gate.sh` |
| Docs | Catalog anchors, playbook scenarios, convention checker and README image checker at or under the planning baseline, plus strict packet validation | The four checkers under `app/fork/conversion/` and `validate.sh --strict --no-recursive` |
| Manual | Installed app checks for VoiceOver, IME and drag and drop | Operator only, recorded in `scratch/manual.md`, never ticked by this worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 011-component-library-and-search-highlight | Internal, build order | Yellow until built | The notes search target, match count style and `DESIGN.md` destination wait for 011's landed names |
| 001-meeting-page | Internal, build order | Yellow until built | This child builds after 001 and modifies the meeting notes pane, tab action row, footer and notes search target it lands |
| 008-meetings-area | Internal, shared file | Yellow until built | The All meetings action bar pattern lands in `meetings-view.swift` through the integrator with 008 |
| 112 shared components and design-system manifest tests | Internal, landed | Green at planning head | This child consumes their APIs and updates docs and manifest entries where usage changes |
| Existing Ask model configuration and catalog | Internal, landed | Green | Selection skills reuse it through an injected generator and add no provider |
| Template outputs (`MeetingTemplatesPageLogic.starterSkeleton()` and `skeletonFromPromptHeadings(_:)`) and fixture notes (`SampleLibrary`) | Internal, landed | Green | The corpus test reads them directly |
| Screenshot harness and `check_set.py` with Pillow in user site | Local, present | Green | Nine authored-size renders and the set check depend on it |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the approved block editor is rejected, the TextKit 2 engine proves unusable in the spike, or a regression appears that cannot be fixed inside the packet.
- **Procedure**: this work is local to the build lane and never pushed or installed. Revert the packet's code and docs commits on the lane branch with `git revert`. Restore `markdown-rich-text-editor.swift` and the old tests from the revert, restore `meeting-detail-view.swift` and `meetings-view.swift` through the integrator, and keep no data migration because the only stored values remain the existing Markdown notes text and the existing meeting records. Owner, due and timestamp metadata live inside the notes text this packet reads and writes without changing the database schema. No user data or recording is deleted.
<!-- /ANCHOR:rollback -->
