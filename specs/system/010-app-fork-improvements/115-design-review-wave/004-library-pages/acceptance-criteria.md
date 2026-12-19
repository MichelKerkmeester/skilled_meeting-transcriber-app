---
title: "Acceptance Criteria: Library pages"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "library pages acceptance criteria"
  - "people voices acceptance criteria"
  - "templates repair preview acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Library pages

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/115-design-review-wave/004-library-pages` |
| **Level** | 2 |
| **Status** | Planned: child planned in the design wave on 2026-12-19, build not started |
| **Evidence** | `scripts/done-check.sh`, the tests and renders named below, `scratch/` logs, `scratch/side-by-side.md` and `../board-ledger.json` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the People Needs a name group, When an unnamed voice row draws, Then the speaker label is on line one and a labelled second line holds a calendar icon and the meeting title, which stays visible at 200% and 520 pt | `PeopleTableTests.unnamedVoiceKeepsMeetingTitle`, refreshed People renders | Unmet | - |
| AC-002 | REQ-002 | Given the People page at 200% zoom and at 520 pt, When unnamed rows draw, Then the meeting title stays on a second line, decorative sample bars give way before it and Play stays next to the name with its Space hint | `PeopleTableTests.unnamedVoiceKeepsPlayAtMinimumWidth`, renders `12d-people-200`, `12e-people-min` | Unmet | - |
| AC-003 | REQ-003 | Given a named person in the People action panel, When the panel and bar draw, Then the subtitle explains which name can change, one verb is used, Merge states why it is disabled and Delete a sample is separate from Forget voice | `PeopleListLayoutTests.peopleActionPanelNamesOneVerbAndMergeReason`, done-check grep for `"Edit name"` prints 0 | Unmet | - |
| AC-004 | REQ-004 | Given a People name being edited or a person folded open, When the bar and rows draw, Then the bar shows the editing context and Esc hint, the meeting date aligns with Last met and focus stays on the person after Save or Cancel | `PeopleListLayoutTests.peopleEditingBarShowsContextAndEscape`, `PeopleTableTests.foldedMeetingDateAlignsWithLastMet`, `focusStaysOnPersonAfterSaveAndCancel`, render `12c-people-editing` | Unmet | - |
| AC-005 | REQ-005 | Given the People empty state, When it draws, Then Meetings is offered as a route, the copy explains how to begin and the agent CLI guidance is in help only | `PeopleListLayoutTests.peopleEmptyStateRoutesToMeetings`, render `13-people-empty` | Unmet | - |
| AC-006 | REQ-006 | Given the compact People bar and the 520 pt render, When the count draws, Then the unnamed split is kept and the Meetings column agrees with the index description | `PeopleListLayoutTests.compactCountKeepsUnnamedSplit`, render `12e-people-min`, `app/assets/screenshots/screens/index.md` | Unmet | - |
| AC-007 | REQ-007 | Given the Dictations header, When it draws, Then the date filter sits beside All apps as a labelled chip, the stats strip starts with the period and time, text, destination and count stay aligned | `ActivityHeaderTests.dictationsHeaderNamesThePeriod`, render `15-dictations` | Unmet | - |
| AC-008 | REQ-008 | Given a Dictations selection, When the action panel opens, Then the header names time and source, paste names the known destination, setup groups under Setup and the last row is whole | `ActivityActionTests.dictationPanelNamesTimeSourceAndDestination`, `dictationSetupGroupsCommands`, `dictationPanelScrollsWholeRows`, render `15b-dictations-action-panel` | Unmet | - |
| AC-009 | REQ-009 | Given a Dictations search, When results draw, Then every occurrence uses the shared highlight, the count sits in a fixed trailing column, the bar reads occurrences apart from dictations and one match count style is used | `ActivityRowTests.dictationMatchesHighlightEveryOccurrence`, `dictationMatchCountsDoNotShiftAppChips`, renders `15d-dictations-search-counts`, `15e-dictations-matches` | Unmet | - |
| AC-010 | REQ-010 | Given a dismissed Dictations setup tip, When the screen redraws in the session, Then no second tip takes the slot, Set up stays outlined and setup stays in Actions | `ActivityHeaderTests.dismissedSetupTipStaysHiddenForSession` | Unmet | - |
| AC-011 | REQ-011 | Given the compact rail at 200% zoom, When the selected Dictionary target is off screen, Then the Library and Capture groups scroll it complete into view and Settings stays reachable | `ResponsiveSidebarTests.compactRailRevealsCompleteSelectedTargetAtZoom`, renders `17f-dictionary-200`, `17h-dictionary-tags` | Unmet | - |
| AC-012 | REQ-012 | Given the Dictionary table, When the create row and Match explanations draw, Then the percentage aligns with word rows and one term Match explains the threshold across column, create row, help and Actions | `DictionaryTableTests.createRowPercentAlignsWithWordRows`, `DictionaryBrowserTests.matchTermIsUsedAcrossActionsAndHelp`, render `17-dictionary` | Unmet | - |
| AC-013 | REQ-013 | Given the Dictionary action panel, When tags are edited from the keyboard, Then one Tags submenu holds checkable tags and New tag and the selected row scrolls whole into view | `DictionaryBrowserTests.singleTagsSubmenuAndNewTag`, `dictionaryPanelScrollsSelectedRowWhole`, render `17c-dictionary-action-panel` | Unmet | - |
| AC-014 | REQ-014 | Given Dictionary bulk selection, When marks appear, Then the reserved check gutter keeps columns still, focused and checked states read apart and threshold and tag actions name the count | `DictionaryTableTests.checkGutterReservesColumns`, `DictionaryBrowserTests.bulkActionsNameTheCount`, render `17d-dictionary-bulk` | Unmet | - |
| AC-015 | REQ-015 | Given the Dictionary at 200% zoom, When tags overflow or the Tags column gives way, Then the sort chip shortens first, tags collapse to a count button, the keyboard panel lists full names with checkmarks and Add tag and Actions reaches the same panel | `DictionaryTableTests.tagsCollapseToCountButton`, `DictionaryBrowserTests.tagPanelListsFullNamesFromActions`, renders `17f-dictionary-200`, `17h-dictionary-tags` | Unmet | - |
| AC-016 | REQ-016 | Given a Dictionary cell being edited, When the field and bar draw, Then the arrow gutter clears the focused outline and the bar shows the editing context with an Esc hint beside Save | `DictionaryBrowserTests.arrowGutterClearsFocusedField`, render `17b-dictionary-editing` | Unmet | - |
| AC-017 | REQ-017 | Given a newly added Dictionary word, When a filter hides it, Then the saved entry is revealed and the active filter is explained with a clear path | `DictionaryBrowserTests.savedWordIsRevealedAndFilterExplained`, render `17e-dictionary-search` | Unmet | - |
| AC-018 | REQ-018 | Given the Dictionary at 520 pt with long and translated labels, When the bar draws, Then Add word gives way first and the remaining hints and actions fit with reserve | `DictionaryBrowserTests.narrowBarDropsAddWordFirst`, render `17g-dictionary-min` | Unmet | - |
| AC-019 | REQ-019 | Given a Templates layout with an unknown placeholder, When validation fails, Then the notice names the token with Remove line, the exact line is marked, Save is disabled, the footer offers Go to error with Return and the bar reads 1 layout error while the draft is preserved | `MeetingTemplatesPageTests.validationNamesUnknownPlaceholder`, `validationMarksOffendingLine`, `footerOffersGoToErrorWhileInvalid`, `removeLinePreservesDraft`, renders `57b-templates-validation-error`, `57h-templates-repair` | Unmet | - |
| AC-020 | REQ-020 | Given the Templates list and a short instructions field, When they draw, Then secondary metadata sits below the name, short instructions take less height and the layout rule is stated once | `MeetingTemplatesPageTests.listRowMetadataSitsBelowName`, `shortInstructionsTakeLessHeight`, renders `57-templates-structured`, `57b-templates-validation-error`, `57d-templates-empty` | Unmet | - |
| AC-021 | REQ-021 | Given a Templates draft, When Preview opens from the header switch and returns, Then it renders the sample notes in reading type, keeps the sample switch, the no-model notice and the model input disclosure and preserves the draft and editor position | `MeetingTemplatesPageTests.previewOpensFromHeaderAndPreservesDraft`, `previewRendersReadingNotes`, `modelInputStaysBehindDisclosure`, renders `57c-templates-preview`, `57i-templates-preview` | Unmet | - |
| AC-022 | REQ-022 | Given the narrow single-column Templates layout, When Back and Edit or Preview are used, Then the compact header keeps both, the bar stays pinned, Back restores list focus and unsaved changes are guarded | `MeetingTemplatesPageTests.narrowHeaderKeepsBackAndPreview`, `backRestoresListFocus`, `backGuardsUnsavedChanges`, render `57e-templates-narrow` | Unmet | - |
| AC-023 | REQ-023 | Given an instruction-only template, When the layout decision shows, Then it sits next to Instructions, names the fillable sections before conversion and keeps Keep instructions only | `MeetingTemplatesPageTests.instructionsOnlyNamesFillableSectionsBeforeConversion`, render `57g-templates-instructions-only` | Unmet | - |
| AC-024 | REQ-024 | Given the Auto starter and starters in general, When they draw, Then Auto explains fallback once, one read-only cue remains with Duplicate to edit primary and New template and Import keep their priority | `MeetingTemplatesPageTests.autoFallbackExplainedOnce`, render `57d-templates-empty` | Unmet | - |
| AC-025 | REQ-025 | Given a starter detail, When it draws, Then Instructions read as reading text, the code well holds only the literal layout, Duplicate to edit is primary and Set as default secondary | `MeetingTemplatesPageTests.starterUsesReadingText`, render `57f-templates-starter` | Unmet | - |
| AC-026 | REQ-026 | Given the Voices board and the built People page, When placed side by side, Then the unnamed group, two-line rows, named columns, compact rail and footer counts and hints match | `scratch/side-by-side.md` Voices row, render `12f-people-voices` and refreshed People renders | Unmet | - |
| AC-027 | REQ-027 | Given the Matches board and the built Dictations page, When placed side by side, Then search counts, adjacent filters, period stats, highlighted rows, action panel and footer match | `scratch/side-by-side.md` Matches row, render `15e-dictations-matches` and refreshed Dictations renders | Unmet | - |
| AC-028 | REQ-028 | Given the Tags board and the built Dictionary page at 200% zoom, When placed side by side, Then the complete rail target, compact sort chip, create row, highlighted cells, tags panel and footer match | `scratch/side-by-side.md` Tags row, renders `17f-dictionary-200` and `17h-dictionary-tags` | Unmet | - |
| AC-029 | REQ-029 | Given the Repair board and the built Templates page in a validation error, When placed side by side, Then the list metadata, header switch, instructions, layout chips, error notice, line editor and footer match | `scratch/side-by-side.md` Repair row, renders `57b-templates-validation-error` and `57h-templates-repair` | Unmet | - |
| AC-030 | REQ-030 | Given the Preview board and the built Templates page in Preview, When placed side by side, Then the header switch, Default badge, sample switch, notice, reading notes card, disclosure and footer match | `scratch/side-by-side.md` Preview row, renders `57c-templates-preview` and `57i-templates-preview` | Unmet | - |
| AC-031 | REQ-031 | Given every search surface in 004, When it shows a match, Then it calls the one 011 shared highlight and match count style with one colour, weight, background, case and diacritic rule and no private tint helper remains in People, Dictionary or Dictations | done-check leg 4, `rg -n 'highlightTerms|SearchExcerptHighlight'` over 004 files prints 0, `DesignSystemComponentsTests`, `MuesliSearchBarTests` | Unmet | - |
| AC-032 | REQ-032 | Given the design system, When the manifest, A1 component folders, relative symlinks, dedicated gallery PNGs, README, HTML catalogue, DESIGN.md and token export are checked, Then every new or changed 004 component has one folder `app/design-system/components/<name>/` holding its five-heading `README.md`, relative symlinks with Git mode 120000 to its implementing Swift files and dedicated gallery PNG, a dedicated gallery render indexed in the component index and contact sheet, and a manifest `page` at `components/<name>/README.md` with extensionless `gallery`, and the manifest, convention, export, components and catalog tests pass with 0 findings | `DesignSystemManifestTests`, `DesignSystemConventionTests`, `DesignTokenExportTests`, `DesignSystemComponentsTests`, `DesignSystemCatalogTests`, done-check leg 6 | Unmet | - |
| AC-033 | REQ-033 | Given the 004 diff and tracked docs, When scanned, Then every menu uses MuesliActionPanel, tokens only are used, the app stays Dark and local, no real name or email is tracked, no em dash or semicolon is in prose and comments name no packet or task id | done-check legs 5 and 7, `DesignSystemConventionTests` | Unmet | - |
| AC-034 | REQ-034 | Given the source audit, When coverage is checked, Then all 5 boards and 27 findings are covered by a requirement or a citation to `../007-sidebar-empty-and-experimental` for D5 and W9 | `spec.md` section 4.3, `scratch/source-map.md`, `scratch/side-by-side.md` | Unmet | - |
| AC-035 | REQ-034 | Given the final tree, When the render harness and `check_set.py` run with plain `python3`, Then the 26 library renders and five board renders are indexed, the set passes and side-by-side results exist for all five boards | `scratch/render.log`, `scratch/check-set.log`, `scratch/side-by-side.md`, done-check leg 8 | Unmet | - |
| AC-036 | REQ-034 | Given the final tree, When built and gated twice, Then the build prints its ok line, both gates pass with zero failures and equal counts at or above the baseline and at least 3125 and the done-check fails only on Manual and VoiceOver rows | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check legs 1 to 3 and 10 | Unmet | - |
| AC-037 | REQ-034 | Given the final packet, When validated strictly without recursion, Then exactly one `RESULT: PASSED` is printed | `validate.sh specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages --strict --no-recursive` | Unmet | - |
| AC-038 | REQ-035 | Given the final build, When the Mistral review runs through `cli-mistral-vibe`, Then `scratch/mistral-review.md` records component architecture, code style and comments with no open P0 or P1 | `scratch/mistral-review.md`, tasks T037 to T039, checklist CHK-160 to CHK-162 | Unmet | - |
| AC-039 | REQ-036 | Given the final tree, When the docs and checkers run, Then feature catalog, playbook, changelog, README, architecture and design-system docs are updated and the four checkers keep `scratch/baseline.md` | done-check leg 7, `scratch/baseline.md` | Unmet | - |
| AC-040 | REQ-037 | Given the packet records, When the build closes, Then the packet docs stay consistent, `implementation-summary.md` names the changed files and the done-check reports no automated FAIL | `scripts/done-check.sh`, `implementation-summary.md` written at build | Unmet | - |
| AC-041 | REQ-037 | Given the installed app, When the operator runs the Manual and VoiceOver rows, Then the rows in `scratch/manual.md` pass and are ticked by the operator only | `scratch/manual.md` rows | Unmet | - |
| AC-042 | REQ-038 | Given the board ledger, When the child closes, Then the five rows for 004 in `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` are complete and set equal to the five approved source boards Voices, Matches, Tags, Repair and Preview, each with `child` `004-library-pages`, board name, unique source id and source hash, exact viewport, region, fixture, state, route, owner, test, render path and render hash, code SHA bound to the rendered code, Pass side-by-side decision and fixes covering REQ-001 to REQ-037 | done-check leg 9, `scratch/side-by-side.md`, `../board-ledger.json` | Unmet | - |
| AC-043 | REQ-033 | Given the People, Dictations, Dictionary and Templates screens, When their action bars draw and keys run, Then common actions stay always visible and clickable beside `Actions` with its Command-K hint and its shared `MuesliActionPanel` command list, no common action is reachable only through a shortcut menu and Return stays reserved for typing (CC-14) | done-check leg 5 action bar checks, `PeopleListLayoutTests`, `ActivityActionTests`, `DictionaryBrowserTests`, `MeetingTemplatesPageTests` | Unmet | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

No. The packet is planned and not built, so the criteria are unmet until the build lane lands the changes and proves every automated row. AC-041 is the operator's Manual and VoiceOver pass in the installed app and is never ticked by the worker.
<!-- /ANCHOR:closure -->
