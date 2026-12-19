---
title: "Implementation Plan: Phase 004: library pages"
description: "How the five approved library boards and the 27 audit-library findings land: People unnamed voices and editing states, Dictations search matches and action panel, Dictionary tags and zoom, Templates repair and preview, the shared search highlight adoption from 011, design-system updates, docs, renders and the two gate runs."
trigger_phrases:
  - "library pages plan"
  - "people voices plan"
  - "dictation search matches plan"
  - "dictionary tags plan"
  - "templates repair preview plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 004: library pages

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/muesli-native`, targets `MuesliCore` and `MuesliNativeApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by the gate wrapper at the build head |
| **Design source** | `builds/audit-library/` with `AUDIT.md`, `DESIGN-NOTES.md`, `png/` and `project/` |
| **Shared foundation** | Phase 011 shared search highlight, theme token, match count style and design-system components |
| **Planning clone** | `/Users/michelkerkmeester/muesli-recovery/lanes/design-004/src`, branch `design-004` |

### Overview

This child builds the four library pages from the 011 foundation commit in parallel with children 001 to 010 after 011 lands the shared search highlight and design-system foundation. People (`people-table-layout.swift`, `people-table.swift`, `people-view.swift`, `people-list-layout.swift`) gets the two-line unnamed voice row, single rename verb, editing context bar, Meetings empty-state route and compact count. Dictations (`dictations-view.swift`, `activity-list-layout.swift`, `activity-list-components.swift`) gets the period filter and stats line, shared search highlights with a fixed match column, the action panel header, destination naming and nested Setup page and session-scoped tip dismissal. Dictionary (`dictionary-view.swift`, `dictionary-list-layout.swift`, `dictionary-browser-views.swift`, `sidebar-view.swift`) gets the zoom rail scroll, aligned create row, single Tags submenu, reserved bulk check gutter, count-based tags panel and small polish. Templates (`meeting-templates-view.swift`, `meeting-templates-manager-view.swift`) gets list metadata below the name, content-sized instructions, the validation notice and line-numbered error editor, header Edit and Preview switch, reading-type sample notes preview, narrow header and instructions-only decision. The build updates the design system, docs, 26 re-taken renders and five new board renders, then runs the build, two gates, the done-check and the Mistral review.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- 011 has landed its shared search highlight, theme token, match count style and new tokens, and `scratch/011-contract.md` records their exact names, files and call forms.
- The build-head baseline gate count and the four doc checker outputs are recorded in `scratch/baseline.md`.
- The five approved boards and 27 finding IDs are mapped to the requirement table in `spec.md` section 4.3 and cross-checked in `scratch/source-map.md`.

### Definition of Done

- Build log with the fork `ok` line, `build exit=0` and a bound `head=<sha>`, two gate runs with zero failures and equal test counts at or above the baseline and at least 3125.
- The 26 library renders are re-taken and the five board renders `12f-people-voices`, `15e-dictations-matches`, `17h-dictionary-tags`, `57h-templates-repair` and `57i-templates-preview` are indexed, with `check_set.py` passing on plain `python3`.
- `scratch/side-by-side.md` records the render path, board and result for Voices, Matches, Tags, Repair and Preview.
- `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests` and `DesignSystemComponentsTests` pass with manifest parity and unlisted output at 0 findings.
- The doc checkers keep the baselines in `scratch/baseline.md`.
- `scripts/done-check.sh` passes every automated leg and fails only on Manual and VoiceOver rows in `scratch/manual.md`.
- `scratch/mistral-review.md` records the component architecture, code style and comment reviews with no open P0 or P1.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

View plus pure layout logic, shared design-system components, thin mutation through the existing controllers and stores. No new storage or service is introduced.

### Key Components

- **People model and view.** `people-table-layout.swift` owns `PeopleTable` pure helpers: the unnamed row copy, compact count, action copy, editing context, alignment and match terms. `people-table.swift` draws the two-line unnamed row and the name cells. `people-view.swift` composes the page, the bar and the action panel. `people-list-layout.swift` owns the primary verb, count words and empty state copy.
- **Dictations model and view.** `dictations-view.swift` owns the header, search state and action sections. `activity-list-layout.swift` owns the row words, notice and paste policy shared with the activity feed, so 004 keeps its changes narrow to dictation rows and does not rewrite the feed. `activity-list-components.swift` draws the row and details.
- **Dictionary model and view.** `dictionary-list-layout.swift` owns columns, thresholds, selection logic and tag helpers. `dictionary-view.swift` draws the table, create row, action panel, bulk bar and tag editor. `dictionary-browser-views.swift` holds the picker and browser helpers. The compact rail scroll for W6 sits in `sidebar-view.swift` with its wiring in `dashboard-root-view.swift`, kept narrow so child 007 can build the 600 pt rail later.
- **Templates model and view.** `meeting-templates-view.swift` owns `MeetingTemplatesPageLogic` and `TemplatesPage`. A new shared `Line-numbered editor` component draws the layout editor with gutter, line numbers and error line marking, mapping `MeetingTemplateSkeletonDiagnostic.range` to a line. A new shared `Sample notes preview` component draws the reading-type sample card. Draft state stays in the existing `Draft` model and is preserved across Edit and Preview switches.
- **Shared search highlight.** The component, theme token and `MuesliMatchCount` style come from 011. 004 only passes terms and counts into them, deleting `DictionaryListLogic.highlightTerms`, `PeopleTable.highlightTerms`, the `highlight` parameters and the `SearchExcerptHighlight.attributed` calls in the 004 files.
- **Design system.** Updated entries for List row, Tag group, Editable table, Action bar and Notice, new entries for Line-numbered editor and Sample notes preview, their component pages, README entries, HTML specimens and DESIGN.md sections.
- **Tests and renders.** New named tests live in the existing People, activity, Dictionary, sidebar, Templates and design-system suites, plus `ScreenshotReferenceRenderTests` for the refreshed and new states.

### Data Flow

A page reads its store through its view model or controller as today. Pure logic helpers turn rows and queries into row values, counts and layout widths. Highlight terms come from the 011 shared highlight rule and flow into the shared component. For Templates, validation diagnostics come from `MeetingTemplateSkeletonValidator.validate`, map to line numbers in the line-numbered editor, and drive the error notice, disabled Save, `Go to error` footer command and `Remove line` repair without clearing the draft. A build lands as one or more commits on the build branch with `Spec: system/010-app-fork-improvements/115-design-review-wave/004-library-pages` in each commit body, then the build and two gate logs are bound to the final app tree.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation, Documentation and Verification task state, including the Mistral review tasks at the end.

1. **Setup.** Read the 011 shared highlight contract and design-system names, capture the build-head baseline and source map, and confirm the 5 boards and 27 findings in `scratch/`.
2. **Implementation.** Build People, Dictations, Dictionary and Templates surface by surface, adopt the shared search highlight, delete the private tinting, register the new and changed design-system components, update tests and add the named tests.
3. **Documentation and renders.** Update the feature catalog, playbook, changelog, README, architecture and design-system docs, re-take the 26 library renders, add the five board renders and record the side-by-side board check.
4. **Verification and review.** Capture the build log, run both full gates, run the done-check, validate the packet strictly, leave the Manual and VoiceOver rows to the operator and close with the Mistral review of component architecture, code style and comments.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | People unnamed row label, compact count, editing bar, action copy, empty route | `PeopleTableTests`, `PeopleListLayoutTests`, `PeopleViewModelTests` |
| Unit | Dictations period header, match highlighting and counts, action panel header and destination, tip dismissal | `ActivityRowTests`, `ActivityActionTests`, `ActivityKeyTests`, `ActivityHeaderTests` |
| Unit | Dictionary create row alignment, Match wording, single Tags submenu, check gutter, count labels, tags count panel, reveal on create, narrow bar | `DictionaryTableTests`, `DictionaryBrowserTests`, `DictionaryListLayoutTests`, `MuesliInlineTableTests` |
| Unit | Dictionary rail zoom targeting | `ResponsiveSidebarTests` |
| Unit | Templates metadata line, instruction height, validation line mapping and repair, Go to error, preview mode and draft preserve, narrow header and focus, heading decision, Auto and starter copy | `MeetingTemplatesPageTests`, `MeetingTemplatesGuidedStackTests`, `MeetingTemplatePlaceholderTests` |
| Unit | Design system manifest, tokens, new components and shared highlight usage | `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests`, `DesignSystemComponentsTests`, `MuesliSearchBarTests` |
| Integration | Both full gate runs with the existing `TEST_FILTERS` suites at equal counts | `scripts/fork.sh` gate wrapper |
| Render | Refreshed 26 library pictures and five board renders, `check_set.py` and the side-by-side record | `ScreenshotReferenceRenderTests`, `scripts/check_set.py`, `scratch/side-by-side.md` |

Named test expectations the build adds or updates: `unnamedVoiceKeepsMeetingTitle`, `unnamedVoiceKeepsPlayAtMinimumWidth`, `peopleEditingBarShowsContextAndEscape`, `foldedMeetingDateAlignsWithLastMet`, `focusStaysOnPersonAfterSaveAndCancel`, `peopleEmptyStateRoutesToMeetings`, `compactCountKeepsUnnamedSplit`, `peopleActionPanelNamesOneVerbAndMergeReason`, `dictationsHeaderNamesThePeriod`, `dictationMatchesHighlightEveryOccurrence`, `dictationMatchCountsDoNotShiftAppChips`, `dictationPanelNamesTimeSourceAndDestination`, `dictationSetupGroupsCommands`, `dictationPanelScrollsWholeRows`, `dismissedSetupTipStaysHiddenForSession`, `compactRailRevealsCompleteSelectedTargetAtZoom`, `createRowPercentAlignsWithWordRows`, `matchTermIsUsedAcrossActionsAndHelp`, `singleTagsSubmenuAndNewTag`, `dictionaryPanelScrollsSelectedRowWhole`, `checkGutterReservesColumns`, `bulkActionsNameTheCount`, `tagsCollapseToCountButton`, `tagPanelListsFullNamesFromActions`, `arrowGutterClearsFocusedField`, `savedWordIsRevealedAndFilterExplained`, `narrowBarDropsAddWordFirst`, `validationNamesUnknownPlaceholder`, `validationMarksOffendingLine`, `footerOffersGoToErrorWhileInvalid`, `removeLinePreservesDraft`, `listRowMetadataSitsBelowName`, `shortInstructionsTakeLessHeight`, `previewOpensFromHeaderAndPreservesDraft`, `previewRendersReadingNotes`, `modelInputStaysBehindDisclosure`, `narrowHeaderKeepsBackAndPreview`, `backRestoresListFocus`, `backGuardsUnsavedChanges`, `instructionsOnlyNamesFillableSectionsBeforeConversion`, `autoFallbackExplainedOnce`, `starterUsesReadingText`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 011 shared search highlight, token, match count style and new design-system tokens | Internal phase | Planned before 004 | 004 cannot adopt the shared names and cannot delete private tinting without guessing |
| 010 content-aware table layout and tag group primitives | Internal packet | Landed | W4 and W7 extend these primitives rather than adding page copies |
| Existing People, Dictations, Dictionary and Templates stores and controllers | Internal | Present | The page logic and store contracts stay unchanged |
| Screenshot harness `ScreenshotReferenceRenderTests` and `check_set.py` | Internal tooling | Present | Renders and the side-by-side check cannot run |
| `cli-mistral-vibe` review executor | Internal tool | Present, read the `cli-mistral-vibe` SKILL before dispatch | The final review tasks cannot run |
| Child 007 later on empty People and the compact rail | Internal phase | Planned after 004 | 004 lands the narrow audit-library behavior first and 007 extends it |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a gate fails on an unfixable regression, a render shows the approved board cannot be matched without changing scope, or the operator rejects a default taken in `spec.md` section 8.
- **Procedure**: nothing is pushed or installed. Revert the 004 build commits on the build branch with `git revert`, restore the refreshed screenshot set from the commit before the build, and keep the planned packet docs as the record of what was attempted. The migration-free storage changes and pure view logic leave no data behind.
<!-- /ANCHOR:rollback -->
