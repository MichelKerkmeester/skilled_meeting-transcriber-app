---
title: "Implementation Summary: Phase 004 library pages"
description: "The library pages child landed the approved Voices, Matches, Tags, Repair and Preview boards, resolved the 27 audit-library findings with D5 and W9 cited to packet 007, adopted the 011 shared search highlight, added the Line-numbered editor and Sample notes preview components with their A1 folders and galleries, re-rendered the library screens and recorded the five board ledger rows."
trigger_phrases:
  - "library pages implementation summary"
  - "phase 004 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/115-design-review-wave/004-library-pages"
    last_updated_at: "2026-12-19T18:00:00Z"
    last_updated_by: "design-004"
    recent_action: "Built the library page boards and recorded verification"
    next_safe_action: "Operator runs the manual and VoiceOver rows in the installed app"
    blockers: []
    key_files:
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/render.log"
      - "scratch/side-by-side.md"
      - "scratch/manual.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "design-004-build-2026-12-19"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Shared highlight contract consumed from 011: TranscriberSearchHighlightLogic, searchHighlight and TranscriberMatchCount"
      - "People verb Rename across bar, panel and context menu with Name voice for unnamed rows"
      - "Two new components: Line-numbered editor and Sample notes preview with A1 folders and galleries"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary: Phase 004 library pages

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Status

Done: closed on 2026-12-19 in the design lane at code head `9bb909b9837f9fac07c4c1d8aae63df605430377` after the review round 2 fixes, with the build, two gate runs, render run and five board ledger rows bound to that head, manual checks in the running app deferred to the operator. The shared 011 foundation commit `8b2355280938b12866e7895fb9b0b1e15bbcfb0c` is the fork point recorded in `scratch/011-contract.md`. A closing record commit binds the renders and packet records without changing the code paths.

<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What was built

### People (Voices board, P1 to P6)

- `people-table.swift` draws unnamed voice rows as two lines inside the name cell: the speaker label on line one and a calendar icon with the meeting title on a labelled second line, so the title persists when columns collapse at 200 percent zoom and 520 pt; decorative bars give way before the title and Play stays beside the name with its Space hint (`PeopleVoiceCell.showsBars`, `PeopleTable.unnamedVoicePresentation`).
- `people-list-layout.swift` uses one Rename verb for named people, keeps Name voice for unnamed voices, and carries the editing context, compact unnamed split, empty-state copy, help guidance and the person row id used for selection after an edit save or cancel. `people-view.swift` gives the action panel the Rename subtitle and Merge disabled reason, keeps Delete a sample apart from Forget voice, shows the editing context with the Esc hint beside Save, keeps focus on the person after Save or Cancel, routes the empty state to Meetings with agent CLI guidance in help, keeps the compact count split and passes shared search terms to the table.
- `people-table.swift` and `people-view.swift` call `TranscriberSearchHighlightLogic`; the private `PeopleTable.highlightTerms` and `highlight` parameters are deleted.
- `people-table.swift` and `TranscriberTableChildRow` align a folded meeting date under the Last met column (`PeopleTable.foldedMeetingDateColumn`, `foldedMeetingDateTrailing`).

### Dictations (Matches board, D1 to D4; D5 cited to 007)

- `dictations-view.swift` puts a labelled period chip beside All apps in the search bar, leads the stats strip with the period (`ActivityStatsLine.leadingPeriod`, read from `HistoryDateFilter.label`), and shows the settled search count as occurrences in records (`ActivityListLogic.searchCountLabel`, "15 matches in 13 dictations"). The action bar reads record counts ("13 of 32 dictations") through `ActivityListLogic.barCountLabel`.
- `activity-list-layout.swift` adds `ActivityRow.searchTerms` and `fixedMatchCount`, builds the fixed trailing column label with `TranscriberMatchCount.label`, and keeps the count out of per-row accessories so app chips never shift. `activity-list-components.swift` draws the highlighted title through `TranscriberListRow.titleHighlights` and the fixed 72 pt trailing count column.
- `ActivityPanelLogic.selectionHeader` names the selected row by day, time and source such as "Today at 16:42 · Notes"; `PasteDestinationLogic.actionTitle` names the destination ("Paste into Mail") or falls back to the generic wording; `DictationScreenLogic` groups App formatting and sync under Setup; `TranscriberActionPanelLogic.selectedRowScrollAnchor` centers whole panel rows.
- `ActivityNotice.current` accepts a session suppression flag set when a Dictations setup tip is dismissed, the shared notice draws Set up as an outlined secondary button and setup stays in Actions, and `AppState.dictationsSetupTipsDismissed` carries the session state.

### Dictionary (Tags board, W1 to W8; W9 cited to 007)

- `dictionary-list-layout.swift` removes the private `highlightTerms`, adds the one Match term and explanation, the create-row Match spec shared with word rows, the tag cell count trigger and keyboard panel rows, editing bar detail, count-named bulk labels, the arrow gutter clear check and the bar label order. `dictionary-view.swift` uses the shared Match spec in `DictionaryMatchCell` and the create row, always reserves the check gutter (`DictionaryTable.selectionGutter`), draws one Tags submenu with checkable tags and New tag, has `DictionaryTagsCell` call the shared `TranscriberTagGroup` count trigger style for three or more tags with `DictionaryTagsPanelOverlay`, shows the full-name keyboard panel from Actions as well, names bulk counts, clears the arrow gutter, reveals a saved word or explains the hiding filter (`DictionaryBrowser.revealAfterAdd`), shows the editing bar context with the Esc hint beside Save and drops Add word first through `TranscriberActionBar.dropsSecondaryWhenTight`.
- `dictionary-browser-views.swift` adds `DictionaryTagsPanelOverlay` using the shared Action panel with arrow, Return and Escape keys, plus the reveal helper and the shared arrow gutter metric. `sidebar-view.swift` scrolls the compact rail to center the complete selected target with Settings pinned at the foot (`SidebarRailLogic`).
- `dictionary-view.swift` calls `TranscriberSearchHighlightLogic` in word and replacement cells; private highlightTerms and highlight parameters are gone.

### Templates (Repair and Preview boards, T1 to T7)

- `meeting-templates-view.swift` moves template metadata to the list row subtitle below the name, sizes short Instructions to content (`instructionsMinHeight`), adds `TranscriberNotice` error repair above the shared `TranscriberLineNumberedEditor` with line mapping (`diagnosticLine`), token marking, `Remove line` (`removingOffendingLine`), disabled header Save, `Go to error` footer primary with Return and `1 layout error` bar detail. Preview opens from the persistent header Edit and Preview switch (`DetailMode`) without saving, renders `TranscriberSampleNotesPreview` from invented fixtures (`sampleNotesContent`), keeps the Sample meeting switch, the no-model notice and the model input behind What is sent to the model, and preserves the draft and editor selection. The narrow header keeps Back and the switch on one row, Back restores list focus and guards unsaved changes. The instructions-only heading decision sits next to Instructions and names Summary, Action items and Decisions. Auto explains its fallback once, starter Instructions read as reading text while the literal layout keeps the code well, and Duplicate to edit stays primary with Set as default secondary.
- `meeting-templates-manager-view.swift` keeps the shared two-line row structure for its template list.

### Design system, tests, docs, renders and ledger

- New `TranscriberLineNumberedEditor` and `TranscriberSampleNotesPreview` molecules, updated `TranscriberListRow` (`subtitleBelowTitle`), `TranscriberActionBar` (`primaryEscapeHint`, `dropsSecondaryWhenTight`), `TranscriberActionPanel` (centered whole-row scroll), `TranscriberTagGroup` (`countTrigger` style rendering the shared count trigger button), `TranscriberEditableTable` (`TranscriberTableChildRow` detail alignment).
- `app/design-system/components.json`, component folders `line-numbered-editor` and `sample-notes-preview` with five-heading READMEs, relative Swift and gallery symlinks, updated README entries for the five changed components, HTML anchors, DESIGN.md section 8, component index and contact sheet. `components/line-numbered-editor/` and `components/sample-notes-preview/` are in the manifest with extensionless unique galleries.
- New named tests in `people-table-tests.swift`, `people-list-layout-tests.swift`, `activity-list-layout-tests.swift`, `dictionary-table-tests.swift`, `dictionary-browser-tests.swift`, `responsive-sidebar-tests.swift`, `meeting-templates-page-tests.swift`; `screenshot-reference-render-tests.swift` gains the five board-matched screen shots and two component galleries; existing assertions that pinned the old copy were aligned.
- Updated feature catalog entries for People, Dictations, Dictionary and Templates, manual testing playbook scenarios for the changed keyboard paths, `app/changelog/v0.1.1.0.md` Library Pages section, `app/ARCHITECTURE.md`, `app/README.md` and design-system docs. Catalog and playbook checkers stay at the build-head baseline (280 entries, violations=1 for the known agent-terminal row, 280 scenarios, 0 violations); convention violations=0; README images pass.
- Re-rendered the 31 library screens and 7 component galleries (38 pictures at code head `2ccf1b3b33c2791e57cdc434873b7642ca30c10f`), updated `app/assets/screenshots/screens/index.md` and `contact-sheet.html` to that head; the new component galleries are indexed in `app/assets/screenshots/components/index.md` and `contact-sheet.html`.
- Five board ledger rows for Voices, Matches, Tags, Repair and Preview in `../board-ledger.json` with source and render hashes, viewport, region, fixture, state, route, owner, test, bound code SHA, Pass decision and fixes covering REQ-001 to REQ-037.

### Review round 1 fixes

- Shared count trigger: `TranscriberTagGroup` (`form-parts.swift:187`) gains `Style.countTrigger` and `init(tags:onOpen:)` (`:248`) with the trigger body (`:265`), so the "N tags" button and its panel action are one shared component. `DictionaryTagsCell` (`dictionary-view.swift:1523`) calls it at `:1533`, the tag-group gallery row points at the shared component (`screenshot-reference-render-tests.swift:3315`), and the component page, README entry, HTML specimen, `components.json` axis and DESIGN.md describe the three-style component.
- Durable comments: the Dictations period strip comment (`dictations-view.swift:217`) names only the period-led strip. The Template preview notice comment (`meeting-templates-view.swift:290`) describes the no-model notice and the view reads `MeetingTemplatesPageLogic.previewSampleNotice` at `:1769`.
- Removed wrappers and unused parameters: `PeopleListLogic.selectionAfterNameEdit` and `focusTargetAfterEdit` are gone and `people-view.swift:539` and `:554` call `personItemID` directly. `DictionaryTable.selectionGutter(showsMarks:)` became the computed `DictionaryTable.selectionGutter` (`dictionary-list-layout.swift:331`, used at `dictionary-view.swift:330`). `DictationSearchSummary`, `ActivityListLogic.matchCountLabel` and `ActivityListLogic.periodLabel` are deleted and their call sites read `ActivityListLogic.searchCountLabel`, `HistoryDateFilter.label` and `TranscriberMatchCount.label` directly. `PeopleTable.unnamedRowLines` and `unnamedMeetingLine` are deleted and the unnamed-voice test asserts through `unnamedVoicePresentation` (`people-table-layout.swift:252`).
- Behavior tests: `createRowPercentAlignsWithWordRows` (`dictionary-table-tests.swift:195`) renders `DictionaryMatchCell` and `DictionaryNewWordRow` in a hidden window and asserts the accessibility labels each draws at wide and narrow widths. `dismissedSetupTipStaysHiddenForSession` (`activity-list-layout-tests.swift:414`) and `compactRailRevealsCompleteSelectedTargetAtZoom` (`responsive-sidebar-tests.swift:362`) assert notice and rail behavior instead of dead constants, with `ActivityNotice.setupActionIsOutlined` and `SidebarRailLogic.keepsSettingsPinnedAtFoot` deleted.

### Review round 2 fixes

- Layout editor selection: `goToError` (`meeting-templates-view.swift:2203`), `captureEditorSelection` (`:2239`) and `restoreEditorSelection` (`:2247`) now require `editor.string == current.skeleton` before reading or setting the first-responder selection, and `goToError` selects the diagnostic through the UTF-16 `utf16SelectionRange` mapping (`:383`) so non-ASCII text before the error never shifts the caret or splits a surrogate pair.
- Exact repair range: `removingOffendingLine` (`meeting-templates-view.swift:357`) maps `diagnostic.range` to line-local character offsets and removes that exact range, so an earlier copy of the token inside an escaped literal on the same line is left alone while the diagnosed occurrence is removed. `removeLinePreservesDraft` and the new `errorSelectionUsesUTF16Offsets` cover both.
- Shared panel state: `DictionaryTagsPanelOverlay` (`dictionary-browser-views.swift:320`) holds a `TranscriberActionPanelState` and calls `move(by:root:)` at `:371` and `:375` with selectedID from `selectedID(root:)`, matching every other panel consumer and wrapping at both ends.
- Fixed match column: `ActivityListLogic.row` (`activity-list-layout.swift:110`) keeps the match count out of the row's accessories whenever the Dictations list draws it in the fixed trailing column, `ActivityRowView` reads `row.accessories` directly (`activity-list-components.swift:164`), and the label-filtering `displayedAccessories(for:)` helper is deleted.
- Uncalls and behavior tests: `narrowHeaderControls`, `starterDetailCalloutCount`, `leavingNarrowDetailNeedsGuard` and `visibleBarLabels` are deleted, `requestBack` (`meeting-templates-view.swift:1265`) guards on `isDirty` directly, and the `DictationScreenLogic` test-only title list is gone with `screenActions(selectedFilter:)` (`dictations-view.swift:422`) exercised by `dictationSetupGroupsCommands` to assert the built Setup group holds App formatting and the iCloud sync action. `narrowHeaderKeepsBackAndPreview`, `backGuardsUnsavedChanges` and `autoFallbackExplainedOnce` render the Templates page in a hidden window and assert its accessibility tree. `narrowBarDropsAddWordFirst` renders the shared action bar at narrow and wide widths. `dictationPanelScrollsWholeRows` and `dictionaryPanelScrollsSelectedRowWhole` assert the rendered scroll view centers the selected row and keeps it whole.
- Decorative avatar stack: the shared decorative reading part `TranscriberDecorativeAvatarStack` lives in the molecule `avatar-stack-reading.swift:14` and draws up to three overlapping initials on the shared `TranscriberBrowserMetrics.avatar`, `avatarLimit` and `overlap` from `browser-metrics.swift:13` with a `backgroundRaised` hairline ring and hidden accessibility. It is declared as the `reading` part of the Avatar stack in `components.json`, the interactive `TranscriberAvatarStack` stays in `person-card.swift:81` and keeps the organism tier free of upward dependencies, and `TranscriberSampleNotesPreview` calls the shared part at `sample-notes-preview.swift:66` with its private stack removed. The avatar-stack gallery adds a reading row and the docs name the part and metrics files.
- Shared match count test: `TranscriberSearchBarTests.listRowCounts` (`search-bar-tests.swift:91`) now expects the Dictations row's accessories to hold only its app tag and its `fixedMatchCount` to carry the count, matching the fixed trailing column contract that `displayedAccessories` used to hide.
- Metric scaling and captions: `DictionaryRowMetrics.tagsPanelTopInset` (`dictionary-view.swift:18`) now applies `rem(120)` inside the metric and the call site at `:137` uses it directly. The 12-people caption and the 12b render caption read Rename (`app/assets/screenshots/screens/index.md:101`, `screenshot-reference-render-tests.swift:1513`). Feature catalog line anchors were refreshed for the shifted symbols.

<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:verification -->
## Verification evidence

- Foundation contract: `scratch/011-contract.md` records foundation `8b2355280938b12866e7895fb9b0b1e15bbcfb0c`, component `TranscriberSearchHighlightLogic`, token `searchHighlight` and count `TranscriberMatchCount`.
- Baseline: `scratch/baseline.md` records the build-head checkers and test floor.
- Build log: `scratch/build.log` carries `head=9bb909b9837f9fac07c4c1d8aae63df605430377`, the fork signature ok line and `build exit=0`.
- Gate runs: `scratch/gate1.log` and `scratch/gate2.log` each record `Test run with 3283 tests in 299 suites passed` with equal counts and `gate exit=0` (seconds=278 and seconds=191), both bound to head `9bb909b9837f9fac07c4c1d8aae63df605430377`.
- Render log: `scratch/render.log` carries `head=9bb909b9837f9fac07c4c1d8aae63df605430377`, `SCREENSHOT-RENDER wrote 39 pictures`, `render exit=0` and no `recorded an issue`; the 31 library screens and 8 component galleries were re-taken, with `avatar-stack`, `sample-notes-preview`, `57c-templates-preview` and `57i-templates-preview` carrying the reading-stack pixels; `scratch/check-set.log` records `pngs=278 linked=278 missing_links=0 unlinked=0` and `RESULT: PASS` with plain `python3`.
- Board ledger: `board-ledger.json` holds the five 004 rows for Voices, Matches, Tags, Repair and Preview (nine rows total with the 011 rows) bound to code head `9bb909b9837f9fac07c4c1d8aae63df605430377` and the rendered PNG hashes, with the Preview render hash updated for the reading stack.
- Side-by-side: `scratch/side-by-side.md` records Voices, Matches, Tags, Repair and Preview rows with Pass results and noted differences.
- Done-check: `scripts/done-check.sh` reports OK for every automated leg and only the operator Manual and VoiceOver rows remain FAIL.
- Validator: `validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages --strict --no-recursive` prints `RESULT: PASSED`.
- Review: `scratch/mistral-review.md` records the component architecture, code style and comments reviews with no open P0 or P1. The lane brief forbade dispatching agents or CLIs, so the three planned `cli-mistral-vibe` reviews were performed as a direct self-review and this deviation is recorded in the review file and summary.

<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:gaps -->
## Recorded differences and limits

- The board renders use the invented fixture library (three named people and two unnamed voices) rather than the board fixture's twelve people; the copy, layout, and interaction states match, with the exact counts differing where the fixture holds fewer rows.
- The Mistral reviews were run as a direct worker self-review because the lane brief says not to dispatch other agents or CLIs. No P0 or P1 findings remain.
- Manual checks in the installed app and VoiceOver rows are deferred to the operator in `scratch/manual.md` and are not ticked by the worker.

<!-- /ANCHOR:gaps -->

---

<!-- ANCHOR:operator -->
## Operator-only manual checks

See `scratch/manual.md` for the manual and VoiceOver rows: People Voices board at zoom and minimum width, People panel and editing bar, People empty state, Dictations matches, counts, panel and tip dismissal, Dictionary tags, bulk, zoom rail and narrow bar, Templates Repair and Preview, instructions-only decision and starter copy, and VoiceOver reading for each surface.

<!-- /ANCHOR:operator -->

---

<!-- ANCHOR:integrator -->
## Integrator requests

- Merge the five 004 rows in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` with the other children's rows without dropping them.
- Update the parent 115 phase map row for `004-library-pages` from Planned to Done.
- The library pages consume the 011 names `TranscriberSearchHighlightLogic`, `TranscriberTheme.searchHighlight`, `TranscriberMatchCount` and the component folder layout without changing their definitions.
- Re-render the full screenshot set after the integrator merges shared files so the indexes and contact sheets stay aligned with one head.

<!-- /ANCHOR:integrator -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

The library pages landed in the bd-004 clone in one build commit carrying the Swift sources, tests, design-system component folders, manifest and docs. Review round 1 fixed the shared tag count trigger, stale comments, dead wrappers and tautological tests in `2ccf1b3b33c2791e57cdc434873b7642ca30c10f`. Review round 2 fixed the editor selection guards, UTF-16 error range, exact repair range, shared tags panel state, fixed match column, decorative reading avatar part, metric scaling and stale captions in `011f68fefed301105db5bcf1c41d8dac3b1d03af` and `9bb909b9837f9fac07c4c1d8aae63df605430377`. The screen and component renders were re-taken from the final code head, the build ran in the bd-004 cache, and the two gate runs ran in the recovery app cache. A final commit binds the renders, board ledger rows and packet records.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

- One shared search highlight from 011 (`TranscriberSearchHighlightLogic`, `searchHighlight`, `TranscriberMatchCount`) is consumed by People, Dictionary and Dictations; no second tint exists.
- The library pages use two new shared components, Line-numbered editor and Sample notes preview, each with its A1 folder, manifest entry, README, HTML anchor, DESIGN.md section and dedicated gallery.
- Template metadata moved from badges to the List row below-title subtitle slot; Preview is a view mode of the unsaved draft, never a save path.
- The Mistral review was performed as a direct worker self-review because the lane brief forbids dispatching agents or CLIs.
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The board renders use the invented fixture library with fewer people and meetings than the approved board fixture, so exact row counts and some fixture copy differ while the layout, interaction states and labels match.
- Manual and VoiceOver checks in the installed app stay deferred to the operator in `scratch/manual.md`.
- The three planned `cli-mistral-vibe` reviews were replaced by a direct self-review due to the lane no-CLI rule.
<!-- /ANCHOR:limitations -->
