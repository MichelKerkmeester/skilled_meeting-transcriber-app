---
title: "Implementation Summary: Phase 012 notes block editor"
description: "The always-editable notes block editor built at code commit 9ab1bc02: one TextKit 2 view with rendered blocks and inline marks, the persistent notes toolbar and narrow More formatting overflow, hover and focus block handles, drag preview and drop line with cross-owner task moves, keyboard Move to, the block action menu, Turn into and Color subpanels, the two-column slash inserter, the selection bubble, the Ask suggestion card with Accept and Discard, action item blocks with owner, due and timestamp chips and owner groups, timestamp seek, the visible page action row, transcript and All meetings action bar patterns, the lossless Markdown round trip and corpus test, shared search highlight consumption, refreshed renders, checkers, build, gates, board ledger rows and validation."
trigger_phrases:
  - "notes block editor implementation summary"
  - "phase 012 notes block editor implementation summary"
importance_tier: "important"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor"
    last_updated_at: "2026-12-20T00:56:32Z"
    last_updated_by: "bd-012"
    recent_action: "Built and closed the always-editable notes block editor with green gates, renders and validation"
    next_safe_action: "Operator manual and VoiceOver checks after an install"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/side-by-side.md"
      - "scratch/checkers.log"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "bd-012-notes-block-editor-2026-12-20"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "The notes editor is one TextKit 2 text view over NSTextContentStorage and NSTextLayoutManager"
      - "The old mode-based markdown-rich-text-editor.swift and Edit notes action are retired"
      - "The legacy block editor spike landed 27 of 27 corpus round trips"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 012 notes block editor

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-20 in the design lane at code commit 9ab1bc023369fe46c0cbc956e038ad5e3791aed9, merged with spike-012 and 001-meeting-page. Build exit 0 with the fork ok line, both gate runs passed 3305 tests in 301 suites with zero failures, strict validation printed `RESULT: PASSED`, `scripts/done-check.sh` legs 1 to 9 pass, and the only open rows are the operator manual and VoiceOver checks in `scratch/manual.md`.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The always-editable notes block editor was built in place on branch `bd-012` after merging `spike-012` and `bd-001`. The work read the nine approved notes-editor boards and `DESIGN-NOTES.md`, adopted the TextKit 2 spike engine, built the shared design-system components and editor surfaces, proved the Markdown round trip and interactions in `NotesBlockEditorTests`, `NotesMarkdownCorpusTests` and `NotesBlockEditorSpikeTests`, updated the design system, product docs, playbook and feature catalog, re-rendered the whole screenshot set including the nine authored-size boards and four component galleries, built the signed staging app, ran the full gate twice and recorded the nine board ledger rows. Nothing was pushed and nothing was installed.

<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:what-built -->
## What was built

### Notes editor engine and Markdown model

- `app/muesli-native/sources/muesli-native-app/notes-block-editor.swift:105` defines `NotesBlockEditorController` over one `NSTextView` with `NSTextLayoutManager` and `NSTextContentStorage` at `:147` to `:157`, block and inline styling at `:310` and `:391`, shared search highlights at `:455`, block frame measurement at `:1134`, one-step block edits at `:911` and `:933`, IME deferral at `:825`, and accessibility at `:1117` to `:1129`.
- `notes-block-editor.swift:1620` defines `NotesBlockEditor` with the toolbar, overlay decorations, drag and grouped task views. `:1195` defines `NotesBlockEditorSession` for panels, drag state, autosave status, suggestions and slash actions.
- `notes-block-document.swift:792` defines the pure `NotesBlockDocument`, with `NotesBlock` at `:588`, `NotesTaskMetadata` at `:410`, `NotesOwnerGroup` at `:778`, `NotesTaskProgress` at `:757` and `NotesTextColor` at `:1444`. Unmodeled constructs keep their exact source slices.
- `notes-block-interactions.swift:9` defines `NotesBlockInteractions` for moves, cross-owner drops, Move to, task toggles, chip edits, duplicate, delete, block anchors, block conversions, colors, marks and links. `:249` defines `NotesBlockMotion` with Reduce Motion branches.
- `notes-ai-suggestions.swift:14` defines `NotesWritingSkill`, `:57` `NotesSuggestionProvider`, `:101` `NotesSuggestionModel` and `:262` `NotesSuggestionCard`, using the existing Ask model path with injectable generators.

### Design system components

- `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-notes-editor-metrics.swift:9` defines `NotesEditorMetrics` with all board geometry.
- `design-system/organisms/muesli-notes-toolbar.swift:156` defines `NotesToolbarModel` and `:232` `MuesliNotesToolbar` with the full and compact `More formatting` rows.
- `design-system/organisms/muesli-selection-bubble.swift:67` defines `SelectionBubbleModel` and `:82` `MuesliSelectionBubble` with block type, marks, Ask and the four skills.
- `design-system/molecules/muesli-block-handle.swift:27` defines `MuesliBlockHandle` with insert and grip controls.
- `design-system/molecules/muesli-page-actions.swift:43` defines `MuesliPageActions`.
- `design-system/organisms/muesli-action-panel.swift` was extended with two-column `columnSections`, `MuesliBlockActionMenu` at `:864` and `MuesliSlashInserterModel` for the block action menu, Turn into and Color subpages, More types and the slash inserter.
- `design-system/molecules/muesli-action-item-row.swift:12` and `:59` add editable chip styles, fixed owner, due and timestamp chips, checked styling and the due label helper. `design-system/organisms/muesli-action-bar.swift` adds the saved status and key cap treatment at 38 points. `design-system/atoms/muesli-time-link.swift` adds the player seek role.

### Meeting page, transcript and meetings list wiring

- `meeting-detail-view.swift:2156` and `:2309` host `NotesBlockEditor` for finished, note-only, live and processing notes. `:955`, `:967` and `:991` handle local autosave debounce, readback and flush. `:2475` shows `Saved on this Mac` in the notes footer.
- `meeting-detail-view.swift:2022` shows `MuesliPageActions` beside the tabs, `:2452` and `:2466` build the transcript and All meetings footers with `MuesliActionBar`, `:2086` adds `addTranscriptExcerptToNotes`, `:2167` and `:2204` seek notes timestamps, and `:3140` `MeetingTranscriptView` uses `MuesliSearchHighlightLogic` and `MuesliMatchCount.findPosition` at `:3283` and `:3400`.
- `meetings-view.swift:2323` adds the All meetings `MuesliPageActions` header row.
- `meeting-detail-chrome.swift` and `shortcuts-table-layout.swift` retire the notes edit action and keep `Edit transcript`. `markdown-rich-text-editor.swift` and `markdown-editor-zoom-tests.swift` are deleted. `meeting-notes-view.swift` remains for read-only previews.
- `meeting-page-models.swift:556` defines `MeetingActionBarPattern` for the transcript and meetings list action bars.

### Tests, renders and evidence

- `app/muesli-native/tests/muesli-tests/notes-block-editor-tests.swift` declares `@Suite("Notes block editor")` with 36 named tests from `clickAnywhereStartsEditing` to `markedTextSurvivesBlockStyling`. `notes-markdown-corpus-tests.swift` declares `@Suite("Notes Markdown corpus")`. `notes-block-editor-spike-tests.swift` declares `@Suite("Notes block editor spike")`. `scripts/fork.sh` registers all three suites.
- `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` registers the nine approved-size shots `04p` to `04x`, the four new component galleries and the fixture variants.
- `scratch/build.log` records build exit 0 under head 9ab1bc02. `scratch/gate1.log` and `scratch/gate2.log` both pass 3305 tests in 301 suites. `scratch/render.log` records 293 pictures and render exit 0. `scratch/checkers.log` records catalog violations 1, playbook 0, convention 0 and README images PASS. `scratch/side-by-side.md` records Pass for all nine boards. `../board-ledger.json` carries the nine complete 012 rows bound to code commit 9ab1bc02.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification

- Build: `MUESLI_FORK_CACHE=$HOME/Library/Caches/muesli-fork-bd-011 bash scripts/fork.sh build` printed the fork ok line for signature, bundle id, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and `build exit=0` under `head=9ab1bc023369fe46c0cbc956e038ad5e3791aed9`.
- Gates: `gate1.log` and `gate2.log` both passed 3305 tests in 301 suites with zero failures, `Suite "Notes block editor" passed`, `Suite "Notes Markdown corpus" passed`, `Suite "Notes block editor spike" passed` and `gate exit=0`, each bound to the code head.
- Renders: `render.log` records `SCREENSHOT-RENDER wrote 293 pictures` with `render exit=0`, the nine approved-size shots and four new component galleries are indexed in `screens/index.md`, `components/index.md` and both contact sheets, and `check_set.py` printed `RESULT: PASS` on 293 pictures.
- Checkers: catalog violations 1, playbook 0, convention 0, README images `RESULT: PASS`.
- Packet: strict validation printed `RESULT: PASSED` and `scripts/done-check.sh` legs 1 to 9 pass with only the operator manual and VoiceOver rows open.
- Board check: `scratch/side-by-side.md` records Pass for Editor, Drag, Block, Slash, Select, Review, Tasks, Narrow and Actions, and `../board-ledger.json` holds the nine complete 012 rows bound to source hashes, render hashes and code commit 9ab1bc02.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- Chose one TextKit 2 text view for the whole document with the pure `NotesBlockDocument` outside the view, after the spike proved 27 of 27 corpus round trips. The rejected per-block stack would coordinate selection, input composition and undo across editors.
- Kept exact source slices for unmodeled Markdown constructs so tables, nested lists, raw HTML, images, unknown blocks and line endings round trip byte for byte.
- Consumed 011's `MuesliSearchHighlightLogic`, `searchHighlight` role and `MuesliMatchCount` on the notes and transcript surfaces with no private tint helper, keeping the selection plate, citation range and playback tint separate.
- Kept every dropdown, picker, block action, Turn into, Color, More types, Move to, slash inserter, owner and due menu on `MuesliActionPanel` or `MuesliMenuTrigger`, with no native menu added.
- Used `MuesliPageActions` and 38 point `MuesliActionBar` footers across the notes, transcript and All meetings surfaces, with the compact toolbar keeping every command reachable through `More formatting`.
- Extended the overlay scroller and tab layout priorities to remove clipping of the last paragraph glyph and truncation of the Notes and Transcript tab labels at narrow width.
- Realigned the rich-text-editor catalog anchor to the `NotesBlockEditor` declaration after the controller gained the overlay scroller settings.

<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:gaps -->
## Recorded gaps

- The notes block editor uses SoftWrap and inline decoration for task checkboxes, decision numbers, chips and time links inside one text view rather than separate AppKit subviews per block. This is the engine decision and matches the approved board geometry.
- Operator manual and VoiceOver rows in `scratch/manual.md` remain open until an install when nothing is recording. No push and no install were performed in this lane.
- The catalog checker keeps one pre-existing violation for the retired `sidebar-view.swift` anchor in `app-shell/agent-terminal.md`, unchanged from the baseline.

<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- Manual and VoiceOver checks need the installed app when nothing is recording and remain the operator's rows in `scratch/manual.md`.
- The text view draws rendered decorations and overlays in one shared coordinate space, so a future stray AppKit subview inside the scroll view would need its own width update through the controller.
- The catalog checker keeps one pre-existing violation for the retired `sidebar-view.swift` anchor in `app-shell/agent-terminal.md`, unchanged from the baseline.

<!-- /ANCHOR:limitations -->
