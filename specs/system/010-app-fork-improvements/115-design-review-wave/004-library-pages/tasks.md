---
title: "Tasks: Phase 004: library pages"
description: "The ordered task list for the library pages child, one line per step with its files and a Verify clause, ending with the Mistral review of component architecture, code style and comments."
trigger_phrases:
  - "library pages tasks"
  - "people voices tasks"
  - "dictionary tags tasks"
  - "templates repair preview tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 004: library pages

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open, build not started |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`. A `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at when a Watch Set is declared.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and shared contract

- [x] T001 Read parent 115 section 5.1 and the landed 011 shared search highlight, theme token, match count style, A1 component folders and new design-system tokens, then record the 011 foundation commit SHA the build forks from and their exact symbol names, file paths and call forms in `scratch/011-contract.md` with one `foundation=<40 hex commit>` line, one `component=<swift type>` line, one `token=<theme role>` line and one `count=<match count type>` line followed by the call forms (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/011-contract.md`). Verify: `sed -n 's/^foundation=//p' specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/011-contract.md | grep -Eqx '[0-9a-f]{40}'` exits 0, `sed -n 's/^component=//p' specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/011-contract.md` prints one Swift type name and the file also holds `token=` and `count=` lines.
- [x] T002 Capture the build-head baseline in `scratch/baseline.md` with lines `catalog entries=<n> anchors=<n> violations=<n>`, `playbook scenarios=<n> entries=<n> violations=<n>`, `convention violations=0` and `readme_images RESULT: PASS` from the four checkers in `app/fork/conversion/`, plus the native menu boundary scan in `scratch/native-boundary.tsv` with tab-separated pattern, file and count lines from the scan in `scripts/done-check.sh` leg 5 (`scripts/fork.sh`, `app/fork/conversion/`). Verify: `test -s specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/baseline.md` exits 0 and `grep -c '^catalog\|^playbook\|^convention\|^readme_images' specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/baseline.md` prints 4.
- [x] T003 Cross-check the 5 approved boards and 27 finding IDs from `builds/audit-library/AUDIT.md` against the spec coverage table in `scratch/source-map.md` (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/source-map.md`). Verify: `rg -c '^\| (Mockup|Finding) \|' specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/spec.md` prints 32.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### People (Voices board)

- [x] T004 Build the two-line unnamed voice row per the Voices board and P1 and P4: speaker label on line one, calendar icon and meeting title on a labelled second line, title kept when columns collapse at 200% and 520 pt, decorative sample bars dropped before the title, Play next to the name with its Space hint (`people-table.swift`, `people-table-layout.swift`, `people-view.swift`). Verify: `PeopleTableTests` passes with new tests `unnamedVoiceKeepsMeetingTitle` and `unnamedVoiceKeepsPlayAtMinimumWidth` and `PeopleListLayoutTests` passes.
- [x] T005 Explain the People action panel and unify the verb (P2): subtitle names which name can change, `Rename` is the one verb for named people across bar, panel and context menu with `Name voice` kept for unnamed voices, Merge disabled reason shown, Delete a sample kept apart from Forget voice (`people-view.swift`, `people-table-layout.swift`, `people-list-layout.swift`). Verify: `PeopleListLayoutTests` passes with `peopleActionPanelNamesOneVerbAndMergeReason` and `rg -n '"Edit name"' app/muesli-native/sources/muesli-native-app/people-*.swift` prints 0.
- [x] T006 Build the People editing context and alignment (P3): bar shows the editing context and Esc cancel hint beside Save, folded meeting date aligns with Last met, focus stays on the person after Save or Cancel (`people-view.swift`, `people-table.swift`, `people-list-layout.swift`). Verify: `PeopleListLayoutTests` and `PeopleTableTests` pass with `peopleEditingBarShowsContextAndEscape`, `foldedMeetingDateAlignsWithLastMet` and `focusStaysOnPersonAfterSaveAndCancel`.
- [x] T007 Rework the People empty state (P6): link to Meetings, explain how to start when none exist, move the agent CLI guidance into help (`people-view.swift`, `people-list-layout.swift`). Verify: `PeopleListLayoutTests` passes with `peopleEmptyStateRoutesToMeetings` which asserts the body has no `muesli-cli speakers assign` text.
- [x] T008 Fix the People compact count and Meetings column agreement (P5): compact bar count keeps the unnamed split and the 520 pt render and index description agree on Meetings (`people-view.swift`, `people-table-layout.swift`, `app/assets/screenshots/screens/index.md`). Verify: `PeopleListLayoutTests` passes with `compactCountKeepsUnnamedSplit`.
- [x] T009 Adopt the 011 shared search highlight in People and delete private tinting (REQ-031): remove `PeopleTable.highlightTerms`, the `highlight` parameter and both `SearchExcerptHighlight.attributed` calls, call the shared component in the editable name and locked Contacts name, update the tests (`people-table-layout.swift`, `people-table.swift`, `people-view.swift`, `people-table-tests.swift`). Verify: `rg -n 'highlightTerms|SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/people-*.swift` prints 0 and `PeopleTableTests` passes.

### Dictations (Matches board)

- [x] T010 Move the Dictations date filter beside All apps as a labelled chip and lead the stats strip with the same period, keeping time, text, destination and trailing count aligned (D1) (`dictations-view.swift`, `activity-list-layout.swift`). Verify: `ActivityHeaderTests` passes with `dictationsHeaderNamesThePeriod`.
- [x] T011 Highlight every Dictations search occurrence with the 011 shared component, reserve a fixed trailing match count column, read occurrences apart from dictations and use one `MuesliMatchCount` style (D4, REQ-031) (`dictations-view.swift`, `activity-list-layout.swift`, `activity-list-components.swift`). Verify: `ActivityRowTests` passes with `dictationMatchesHighlightEveryOccurrence` and `dictationMatchCountsDoNotShiftAppChips` and `rg -n 'SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/dictations*.swift app/muesli-native/sources/muesli-native-app/activity-list-*.swift` prints 0.
- [x] T012 Rebuild the Dictations action panel header, destination naming, Setup page and whole-row scrolling (D2) (`dictations-view.swift`, `activity-list-layout.swift`, `activity-list-components.swift`). Verify: `ActivityActionTests` passes with `dictationPanelNamesTimeSourceAndDestination`, `dictationSetupGroupsCommands` and `dictationPanelScrollsWholeRows`.
- [x] T013 Respect a dismissed Dictations setup tip for the session, keep the outlined Set up button and keep setup in Actions (D3) (`dictations-view.swift`, `activity-list-layout.swift`). Verify: `ActivityHeaderTests` passes with `dismissedSetupTipStaysHiddenForSession`.

### Dictionary (Tags board) and rail

- [x] T014 Make the compact rail scroll its Library and Capture groups to reveal the complete selected Dictionary target at 200% zoom while keeping Settings reachable (W6) (`sidebar-view.swift`, `dashboard-root-view.swift`). Verify: `ResponsiveSidebarTests` passes with `compactRailRevealsCompleteSelectedTargetAtZoom`.
- [x] T015 Align the Dictionary create row percentage with the existing rows and use the term Match with one explanation across column, create row, help and Actions (W1) (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`). Verify: `DictionaryTableTests` passes with `createRowPercentAlignsWithWordRows` and `DictionaryBrowserTests` passes with `matchTermIsUsedAcrossActionsAndHelp`.
- [x] T016 Collapse Dictionary tags into one Tags submenu (checkable existing tags, New tag and the tag editor) and scroll whole panel rows into view on keyboard movement (W3) (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`). Verify: `DictionaryBrowserTests` passes with `singleTagsSubmenuAndNewTag` and `dictionaryPanelScrollsSelectedRowWhole`.
- [x] T017 Reserve the Dictionary bulk check gutter so columns never shift, make focused and checked states read apart and name the count on threshold and tag actions as Delete does (W4) (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`). Verify: `DictionaryTableTests` passes with `checkGutterReservesColumns` and `DictionaryBrowserTests` passes with `bulkActionsNameTheCount`.
- [x] T018 Build the Dictionary tags count button and keyboard tags panel per the Tags board (W7): shorten the sort chip before Tags clips, collapse tags to `N tags`, open the full-name checkmark panel with `Add tag…` and keep the same panel reachable from Actions when the column gives way (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`, `app/design-system/` tag group). Verify: `DictionaryTableTests` passes with `tagsCollapseToCountButton` and `DictionaryBrowserTests` passes with `tagPanelListsFullNamesFromActions`.
- [x] T019 Adopt the 011 shared search highlight in the Dictionary word and replacement cells and delete private tinting (REQ-031): remove `DictionaryListLogic.highlightTerms`, the `highlight` parameter and both `SearchExcerptHighlight.attributed` calls, update the highlight assertions in `dictionary-list-layout-tests.swift` (`dictionary-list-layout.swift`, `dictionary-view.swift`, `dictionary-list-layout-tests.swift`). Verify: `rg -n 'highlightTerms|SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/dictionary-*.swift` prints 0 and `DictionaryTableTests` passes.
- [x] T020 Build the Dictionary polish set (W2, W5, W8): arrow gutter between fields, editing bar context with Esc hint beside Save, reveal the saved entry on creation and explain an active filter, drop Add word first at the 520 pt footer with a long and translated label test (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`). Verify: `DictionaryBrowserTests` passes with `arrowGutterClearsFocusedField`, `savedWordIsRevealedAndFilterExplained` and `narrowBarDropsAddWordFirst`.

### Templates (Repair and Preview boards)

- [x] T021 Rebuild the Templates list metadata, content-sized short instructions and starter cues (T1, T4, T6): secondary metadata line below the name with no squeezing badges, one statement of the layout rule, Auto fallback explained once, single read-only cue with Duplicate to edit primary, starter instructions in reading text with the code well only for literal layout and Set as default secondary (`meeting-templates-view.swift`, `meeting-templates-manager-view.swift`). Verify: `MeetingTemplatesPageTests` passes with `listRowMetadataSitsBelowName`, `shortInstructionsTakeLessHeight`, `autoFallbackExplainedOnce` and `starterUsesReadingText`.
- [x] T022 Build the Templates validation error repair and line-numbered editor per the Repair board (T2): map diagnostics to lines, draw the line-numbered editor with error line marking, show the error notice naming the unknown placeholder with Remove line, disable Save in header and bar, make the footer command Go to error with Return, read `1 layout error` in the bar and preserve the draft (`meeting-templates-view.swift`, new shared line-numbered editor component, `meeting-template-skeleton.swift`). Verify: `MeetingTemplatesPageTests` passes with `validationNamesUnknownPlaceholder`, `validationMarksOffendingLine`, `footerOffersGoToErrorWhileInvalid` and `removeLinePreservesDraft`.
- [x] T023 Build the Templates header Edit and Preview switch and the reading-type sample notes preview per the Preview board (T3): switch without saving, header shows Unsaved changes, Cancel and Save, preview card renders title, date, avatar stack and names, Summary, numbered Decisions and Action items with checkboxes, owners and dates, keeps sample switching and the no-model notice, keeps the exact model input behind `What is sent to the model` and preserves draft and editor position (`meeting-templates-view.swift`, new shared sample notes preview component). Verify: `MeetingTemplatesPageTests` passes with `previewOpensFromHeaderAndPreservesDraft`, `previewRendersReadingNotes` and `modelInputStaysBehindDisclosure`.
- [x] T024 Build the Templates narrow layout (T5): compact header with Back and persistent Edit and Preview switch on one row, shorter default explanation, pinned action bar, Back restores focus to the selected list item and unsaved changes are guarded (`meeting-templates-view.swift`). Verify: `MeetingTemplatesPageTests` passes with `narrowHeaderKeepsBackAndPreview`, `backRestoresListFocus` and `backGuardsUnsavedChanges`.
- [x] T025 Surface the templates instructions-only heading decision next to Instructions, name the fillable sections before conversion and keep Keep instructions only (T7) (`meeting-templates-view.swift`). Verify: `MeetingTemplatesPageTests` passes with `instructionsOnlyNamesFillableSectionsBeforeConversion`.

### Design system, tests and renders

- [x] T026 Give every new or changed 004 component the A1 folder treatment from 011: register List row, Tag group, Editable table, Action bar, Notice, Line-numbered editor and Sample notes preview in `components.json` with tier, swiftType, target-relative `file`, axes, slots and model where tier 2, `page` set to `components/<name>/README.md` and extensionless `gallery`. Create or update one folder `app/design-system/components/<name>/` per component with its moved five-heading `README.md`, relative symlinks with Git mode 120000 to every implementing Swift file under `app/muesli-native/sources/muesli-native-app/design-system/<tier>/` and to its dedicated gallery PNG under `app/assets/screenshots/components/dark/`, and a dedicated gallery render plus PNG indexed in `app/assets/screenshots/components/index.md` and `contact-sheet.html`. Update the five-heading README entries with linked references, HTML anchors and specimens, `DESIGN.md` sections touched and tokens if any theme role changes, and make the extended `DesignSystemCatalogTests` pass (REQ-032) (`app/design-system/components.json`, `app/design-system/README.md`, `app/design-system/muesli-design-system.html`, `app/design-system/DESIGN.md`, `app/design-system/components/<name>/README.md`, relative Swift and gallery symlinks, `app/design-system/tokens/tokens.json`, `app/design-system/styles/mapping.md`, `app/assets/screenshots/components/dark/`, `app/assets/screenshots/components/index.md`, `app/assets/screenshots/components/contact-sheet.html`). Verify: `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests`, `DesignSystemComponentsTests` and `DesignSystemCatalogTests` pass, the manifest prints `DESIGN-SYSTEM-MANIFEST parity: 0 finding(s)` and `DESIGN-SYSTEM-MANIFEST unlisted: 0 finding(s)`, and done-check leg 6 prints `OK` with the seven A1 folders, relative symlinks, dedicated gallery PNGs and folder README pages.
- [x] T027 Add cross-surface search highlight tests: pin that no private search tint helper remains in 004 files, that match counts distinguish occurrences from records, that the trailing count column stays fixed and that shared highlight calls exist in People, Dictionary and Dictations (REQ-031) (`app/muesli-native/tests/muesli-tests/design-system-components-tests.swift`, `muesli-search-bar-tests.swift`, `dictionary-list-layout-tests.swift`, `people-table-tests.swift`, `activity-list-layout-tests.swift`). Verify: the new tests pass in both gate runs and `rg -n 'highlightTerms|SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/people-*.swift app/muesli-native/sources/muesli-native-app/dictionary-*.swift app/muesli-native/sources/muesli-native-app/dictations*.swift app/muesli-native/sources/muesli-native-app/activity-list-*.swift` prints 0.
- [x] T028 Update the test suites and screenshot render fixtures: add the named tests to the existing suites, add any new suite to `TEST_FILTERS`, and add the five board render states `12f-people-voices`, `15e-dictations-matches`, `17h-dictionary-tags`, `57h-templates-repair` and `57i-templates-preview` with refreshed fixtures (`scripts/fork.sh`, `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, the suites named in `plan.md` section 5). Verify: `sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -qx '  PeopleTableTests'` exits 0 and the five render names exist in `screenshot-reference-render-tests.swift`.
- [x] T041 Keep common actions always visible and clickable on the People, Dictations, Dictionary and Templates action bars per CC-14: `Actions` stays drawn with its Command-K hint beside the visible primary and secondary actions, no common action moves into a shortcut-only menu, the full command list opens through `MuesliActionPanel`, Return stays reserved for typing and the four bar tests cover the keyboard paths (REQ-033) (`people-view.swift`, `people-list-layout.swift`, `dictations-view.swift`, `activity-list-layout.swift`, `dictionary-view.swift`, `dictionary-list-layout.swift`, `meeting-templates-view.swift`, `dashboard-root-view.swift`, `design-system/organisms/muesli-action-bar.swift`, `people-list-layout-tests.swift`, `activity-list-layout-tests.swift`, `dictionary-browser-tests.swift`, `meeting-templates-page-tests.swift`). Verify: done-check leg 5 prints `OK` with the four action bar checks and `PeopleListLayoutTests`, `ActivityActionTests`, `DictionaryBrowserTests` and `MeetingTemplatesPageTests` pass.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Documentation and renders

- [x] T029 Update the docs the change touches: feature catalog entries for People, Dictations, Dictionary and Templates, manual testing playbook scenarios for each changed keyboard path, a changelog entry titled Library Pages in `app/changelog/v0.1.1.0.md`, design-system docs, README and architecture sections (REQ-036) (`app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/README.md`, `app/design-system/`). Verify: the catalog, playbook, convention and README image checkers print outputs matching `scratch/baseline.md` and convention prints `violations=0`.
- [x] T030 Re-render the library screens under the synthetic home with `MUESLI_SCREENSHOT_RENDER=1`, re-take the 26 library pictures, add the five board renders, rebuild the index and contact sheet and run `check_set.py` with plain `python3` (REQ-034) (`app/assets/screenshots/screens/dark/`, `index.md`, `contact-sheet.html`, `specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/render.log`). Verify: `scratch/render.log` holds `SCREENSHOT-RENDER wrote [0-9]+ pictures` and `render exit=0` and `python3 specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS`.
- [x] T031 Record the side-by-side check for each of the five approved boards in `scratch/side-by-side.md` as a table with one row per board and the columns board, board path, render path, result and note, and repair any mismatch before closing (REQ-034) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/side-by-side.md`). Verify: `rg -c '^\| (Voices|Matches|Tags|Repair|Preview) \|.*\| Pass \|' specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/side-by-side.md` prints 5.
- [x] T040 Write 004's five board rows into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the five approved source boards in `builds/audit-library` and keeping the other children's rows intact. Each row records `child` as `004-library-pages`, `board` as Voices, Matches, Tags, Repair or Preview, the unique `source_id` `builds/audit-library/project/<Board>.dc.html` and its `source_hash` SHA-256, exact `viewport` (740x900 for Voices, 1440x900 for Matches, Tags, Repair and Preview), proposed `region` for comparisons, `fixture`, `state`, production `route`, `owner`, `test`, actual `render_path` (`app/assets/screenshots/screens/dark/12f-people-voices.png`, `15e-dictations-matches.png`, `17h-dictionary-tags.png`, `57h-templates-repair.png` or `57i-templates-preview.png`) and its `render_hash` SHA-256, `code_sha` (the 40 hex rendered build head), `side_by_side` (`Pass` with any difference and its fix named in `fixes`) and `fixes` naming every requirement the row covers, with all REQ-001 to REQ-037 mapped across the five rows (REQ-038) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger rows'` prints 1 and `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification and review

- [x] T032 Build the app tree and save the build log with the fork ok line, `build exit=0` and the full `head=<sha>` line bound to the final app tree (REQ-034) (`scripts/fork.sh`, `specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/build.log`). Verify: `grep -q '^ok ' scratch/build.log` and `grep -q '^build exit=0$' scratch/build.log` both exit 0.
- [x] T033 Run the full gate twice from the final tree and save both logs with equal test counts at or above the build-head baseline and at least 3125, zero failures and `gate exit=0` (REQ-034) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/gate1.log`, `gate2.log`). Verify: both logs end with `gate exit=0 seconds=[0-9]+`, hold `Test run with [0-9]+ tests in [0-9]+ suites passed` and show equal counts above the baseline.
- [x] T034 Run `scripts/done-check.sh` and fix every automated FAIL until only the Manual and VoiceOver rows remain (REQ-034, REQ-037) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/done-check.sh`). Verify: `bash specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/done-check.sh` prints `OK` for every automated leg and no `FAIL` except the Manual and VoiceOver rows.
- [x] T035 Run the strict validator on the packet and confirm one passing result (REQ-034) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- [ ] T036 [O] Manual and VoiceOver rows in `scratch/manual.md`, the operator's after an install when nothing is recording (REQ-037). Verify: operator ticks each row in `scratch/manual.md` after checking it in the installed app and the worker never ticks them.
- [x] T037 Mistral review of component architecture through `cli-mistral-vibe`, recorded in `scratch/mistral-review.md` under Component architecture, fixing every P0 or P1 finding and rerunning both gates after any fix (REQ-035) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/mistral-review.md`). Verify: `test -s scratch/mistral-review.md` exits 0 and the Component architecture section records no open P0 or P1.
- [x] T038 Mistral review of code style through `cli-mistral-vibe`, recorded in `scratch/mistral-review.md` under Code style, fixing every P0 or P1 finding and rerunning both gates after any fix (REQ-035) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/mistral-review.md`). Verify: the Code style section exists and records no open P0 or P1.
- [x] T039 Mistral review of comments through `cli-mistral-vibe`, checking the durable why rule and that no comment names a packet, task, requirement or acceptance id, recorded in `scratch/mistral-review.md` under Comments, fixing every P0 or P1 finding and rerunning both gates after any fix (REQ-035) (`specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scratch/mistral-review.md`). Verify: `rg -c '^## (Component architecture|Code style|Comments)$' scratch/mistral-review.md` prints 3 and the Comments section records no open P0 or P1.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence and every task line ends with a Verify clause.
- T036 is the operator's.
- T040 writes the five board ledger rows and T041 confirms the four action bars keep common actions visible and clickable with Command-K hints.
- The Mistral review tasks T037 to T039 close the build with no open P0 or P1.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
- **Coverage map**: `spec.md` section 4.3 and `scratch/source-map.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md` and the five approved boards named in `spec.md`
- [x] CHK-103 [P1] The 011 foundation SHA and shared highlight contract are captured in `scratch/011-contract.md`, and the build-head baseline in `scratch/baseline.md`
- [x] CHK-104 [P1] Source coverage cross-checked in `scratch/source-map.md` with 5 boards and 27 findings
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `DesignSystemConventionTests` reports 0 violations and the raw-value ratchet holds
- [x] CHK-111 [P1] New and changed code uses theme roles and component metrics only, with no raw colour, radius, spacing, type or motion literal
- [x] CHK-112 [P0] No native dropdown, menu, picker, pop-up button or context menu is added
- [x] CHK-113 [P1] Code comments keep the durable why and name no packet, task, requirement or acceptance id
- [x] CHK-114 [P0] No private search tint helper remains in the 004 files: `rg -n 'highlightTerms|SearchExcerptHighlight' app/muesli-native/sources/muesli-native-app/people-*.swift app/muesli-native/sources/muesli-native-app/dictionary-*.swift app/muesli-native/sources/muesli-native-app/dictations*.swift app/muesli-native/sources/muesli-native-app/activity-list-*.swift` prints 0
- [x] CHK-115 [P0] Common actions stay always visible and clickable on the People, Dictations, Dictionary and Templates action bars with their Command-K hints, no common action is reachable only through a shortcut menu and Return stays reserved for typing (CC-14)
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] The named 004 tests pass and every suite they live in is listed in `scripts/fork.sh` `TEST_FILTERS`
- [x] CHK-121 [P0] `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests`, `DesignSystemComponentsTests`, `DesignSystemCatalogTests` and `MuesliSearchBarTests` pass with manifest parity and unlisted output at 0 findings and every new or changed component in its A1 folder with symlinks and dedicated gallery PNG
- [x] CHK-122 [P0] Two gate runs pass with zero failures and equal counts at or above the build-head baseline and at least 3125 tests
- [x] CHK-123 [P0] `check_set.py` passes on the re-taken screenshot set with the 26 library pictures, the five board renders and the dedicated component gallery renders indexed
- [x] CHK-124 [P1] `scratch/side-by-side.md` records a result for Voices, Matches, Tags, Repair and Preview
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, real name, email address or private meeting content is in a tracked file
- [x] CHK-131 [P1] No third-party image or binary is tracked under the packet
- [x] CHK-132 [P1] Everything stays on this Mac with no cloud, account, sharing or sync flow added
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Feature catalog, playbook, changelog, README and ARCHITECTURE are aligned and the four checkers keep `scratch/baseline.md`
- [x] CHK-141 [P0] Design-system manifest, README, component pages, `DESIGN.md` and HTML catalogue align
- [x] CHK-142 [P0] Strict spec validation prints `RESULT: PASSED`
- [x] CHK-143 [P1] No em dash and no semicolon appears in the packet prose or in new product copy
- [x] CHK-144 [P1] `description.json` and `graph-metadata.json` carry the packet identity `system/010-app-fork-improvements/115-design-review-wave/004-library-pages`
- [x] CHK-145 [P0] The five 004 board ledger rows for Voices, Matches, Tags, Repair and Preview are complete in `../board-ledger.json`, set equal to the five approved source boards, with board name, source id and hash, exact viewport, render path and hash, bound code SHA, Pass side-by-side decision and fixes covering REQ-001 to REQ-037
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live in the design system locations and one shared component serves each pattern with no page-local copy
- [x] CHK-151 [P1] Packet docs, scripts and scratch evidence live in the packet folder
- [x] CHK-152 [P1] Scratch evidence logs are kept under `scratch/` and the built packet docs stay in the packet root
- [x] CHK-153 [P0] Every new or changed component in 004 has one A1 folder `app/design-system/components/<name>/` with its five-heading `README.md`, relative symlinks with Git mode 120000 to its Swift files and dedicated gallery PNG, a dedicated gallery render in the component index and contact sheet, and a manifest `page` at `components/<name>/README.md`
<!-- /ANCHOR:file-org -->

---

## Mistral Review

- [x] CHK-160 [P0] Mistral review of component architecture complete in `scratch/mistral-review.md`, with no open P0 or P1
- [x] CHK-161 [P0] Mistral review of code style complete in `scratch/mistral-review.md`, with no open P0 or P1
- [x] CHK-162 [P0] Mistral review of comments complete in `scratch/mistral-review.md`, with no open P0 or P1 and no comment naming a packet, task, requirement or acceptance id

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed on 2026-12-19 in the design lane at head 2ccf1b3b33c2791e57cdc434873b7642ca30c10f after the review round 1 fixes: every task and verification checklist box is ticked with the evidence in the scratch logs, the refreshed renders and implementation-summary.md. The only row that stays the operator's at close is T036 and checklist CHK-042, the Manual and VoiceOver pass in the installed app.
<!-- /ANCHOR:summary -->
