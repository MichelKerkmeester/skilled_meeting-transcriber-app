---
title: "Checklist: library pages"
description: "The working checklist for the library pages child: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "library pages checklist"
  - "people voices checklist"
  - "templates repair preview checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: library pages

One line per thing that must be true. A line is ticked only when the command or check beside it ran and its output was read. The work lands locally on the build branch with `Spec: system/010-app-fork-improvements/115-design-review-wave/004-library-pages` in every commit body, never pushed and never installed. Every line is open because this packet is planned and the build has not started.

## Search highlight and shared rules

- [ ] CHK-001 The 011 shared search highlight and match count style are used in People, Dictionary and Dictations. Open: build not started. Verify at close: done-check leg 4.
- [ ] CHK-002 No private search tint helper remains in the 004 files, and `DictionaryListLogic.highlightTerms`, `PeopleTable.highlightTerms`, the `highlight` parameters and the `SearchExcerptHighlight.attributed` calls in `dictionary-view.swift`, `people-table.swift` and `people-view.swift` are deleted. Open: build not started. Verify at close: `rg -n 'highlightTerms|SearchExcerptHighlight'` over the 004 files prints 0.
- [ ] CHK-003 Match counts distinguish occurrences from records, keep a fixed trailing column and use one `MuesliMatchCount` style. Open: build not started. Verify at close: `ActivityRowTests` and `MuesliSearchBarTests`.
- [ ] CHK-004 Selection plate, citation highlight and playback line tint remain separate states and never imitate a search match. Open: build not started. Verify at close: `PeopleTableTests`, `DictionaryTableTests` and renders.

## People (Voices board)

- [ ] CHK-005 Unnamed voice rows show a labelled second line with a calendar icon and the meeting title, kept at 200% and 520 pt. Open: build not started. Verify at close: `PeopleTableTests.unnamedVoiceKeepsMeetingTitle`.
- [ ] CHK-006 At 200% and 520 pt decorative bars give way before the meeting title and Play stays next to the name with its Space hint. Open: build not started. Verify at close: `PeopleTableTests.unnamedVoiceKeepsPlayAtMinimumWidth` and renders `12d-people-200`, `12e-people-min`.
- [ ] CHK-007 The action panel explains which name can change, uses one verb and states why Merge is disabled, with sample deletion apart from Forget voice. Open: build not started. Verify at close: `PeopleListLayoutTests.peopleActionPanelNamesOneVerbAndMergeReason`.
- [ ] CHK-008 The editing bar shows the editing context with an Esc hint, folded meeting dates align with Last met and focus stays on the person after Save or Cancel. Open: build not started. Verify at close: `PeopleListLayoutTests.peopleEditingBarShowsContextAndEscape` and `PeopleTableTests.foldedMeetingDateAlignsWithLastMet`.
- [ ] CHK-009 The People empty state routes to Meetings, explains how to start and moves CLI guidance into help. Open: build not started. Verify at close: `PeopleListLayoutTests.peopleEmptyStateRoutesToMeetings`.
- [ ] CHK-010 The compact count keeps the unnamed split and the 520 pt render and index description agree on the Meetings column. Open: build not started. Verify at close: `PeopleListLayoutTests.compactCountKeepsUnnamedSplit` and render `12e-people-min`.
- [ ] CHK-011 People matches the approved Voices board in the side-by-side check and render `12f-people-voices`. Open: build not started. Verify at close: `scratch/side-by-side.md` Voices row.

## Dictations (Matches board)

- [ ] CHK-012 The date filter sits beside All apps as a labelled chip and the stats strip leads with the same period. Open: build not started. Verify at close: `ActivityHeaderTests.dictationsHeaderNamesThePeriod` and render `15-dictations`.
- [ ] CHK-013 Every Dictations search occurrence uses the shared highlight, the count column stays fixed and the search bar reads occurrences apart from dictations. Open: build not started. Verify at close: `ActivityRowTests.dictationMatchesHighlightEveryOccurrence` and `dictationMatchCountsDoNotShiftAppChips` and renders `15d-dictations-search-counts`, `15e-dictations-matches`.
- [ ] CHK-014 The action panel header names time and source, paste names the known destination, setup groups under Setup and the last row is whole. Open: build not started. Verify at close: `ActivityActionTests.dictationPanelNamesTimeSourceAndDestination`, `dictationSetupGroupsCommands`, `dictationPanelScrollsWholeRows`.
- [ ] CHK-015 A dismissed setup tip stays hidden for the session, Set up stays outlined and setup stays in Actions. Open: build not started. Verify at close: `ActivityHeaderTests.dismissedSetupTipStaysHiddenForSession`.
- [ ] CHK-016 Dictations matches the approved Matches board in the side-by-side check and render `15e-dictations-matches`. Open: build not started. Verify at close: `scratch/side-by-side.md` Matches row.

## Dictionary (Tags board) and rail

- [ ] CHK-017 At 200% zoom the compact rail scrolls its groups to reveal the complete selected Dictionary target and keeps Settings reachable. Open: build not started. Verify at close: `ResponsiveSidebarTests.compactRailRevealsCompleteSelectedTargetAtZoom`.
- [ ] CHK-018 The create row percentage aligns with word rows and one term Match explains the threshold across column, create row, help and Actions. Open: build not started. Verify at close: `DictionaryTableTests.createRowPercentAlignsWithWordRows` and `DictionaryBrowserTests.matchTermIsUsedAcrossActionsAndHelp`.
- [ ] CHK-019 The Dictionary action panel has one Tags submenu and scrolls the selected row whole into view on keyboard movement. Open: build not started. Verify at close: `DictionaryBrowserTests.singleTagsSubmenuAndNewTag` and `dictionaryPanelScrollsSelectedRowWhole`.
- [ ] CHK-020 Bulk selection reserves the check gutter, focused and checked states read apart and threshold and tag actions name the count. Open: build not started. Verify at close: `DictionaryTableTests.checkGutterReservesColumns` and `DictionaryBrowserTests.bulkActionsNameTheCount`.
- [ ] CHK-021 At 200% the sort chip shortens first, tags collapse to a count button and the keyboard tags panel lists every full name with checkmarks and Add tag, reachable from Actions when the column gives way. Open: build not started. Verify at close: `DictionaryTableTests.tagsCollapseToCountButton` and `DictionaryBrowserTests.tagPanelListsFullNamesFromActions`.
- [ ] CHK-022 The replacement arrow gutter clears the focused outline and the editing bar shows context with an Esc hint. Open: build not started. Verify at close: `DictionaryBrowserTests.arrowGutterClearsFocusedField`.
- [ ] CHK-023 After creating a word the saved entry is revealed and an active filter is explained with a clear path. Open: build not started. Verify at close: `DictionaryBrowserTests.savedWordIsRevealedAndFilterExplained`.
- [ ] CHK-024 At 520 pt the Dictionary bar drops Add word first and long and translated labels fit. Open: build not started. Verify at close: `DictionaryBrowserTests.narrowBarDropsAddWordFirst`.
- [ ] CHK-025 Dictionary matches the approved Tags board in the side-by-side check and renders `17f-dictionary-200` and `17h-dictionary-tags`. Open: build not started. Verify at close: `scratch/side-by-side.md` Tags row.

## Templates (Repair and Preview boards)

- [ ] CHK-026 An invalid layout names the unknown placeholder with Remove line, marks the exact line, disables Save, offers Go to error with Return and reads 1 layout error while preserving the draft. Open: build not started. Verify at close: `MeetingTemplatesPageTests.validationNamesUnknownPlaceholder`, `validationMarksOffendingLine`, `footerOffersGoToErrorWhileInvalid`, `removeLinePreservesDraft`.
- [ ] CHK-027 List secondary metadata sits below the name, short instructions take less height and the layout rule is stated once. Open: build not started. Verify at close: `MeetingTemplatesPageTests.listRowMetadataSitsBelowName` and `shortInstructionsTakeLessHeight`.
- [ ] CHK-028 Preview opens from the header switch without saving, renders reading-type sample notes, keeps the sample switch, no-model notice and model input disclosure and preserves the draft and editor position. Open: build not started. Verify at close: `MeetingTemplatesPageTests.previewOpensFromHeaderAndPreservesDraft`, `previewRendersReadingNotes`, `modelInputStaysBehindDisclosure`.
- [ ] CHK-029 The narrow layout keeps Back and the Edit and Preview switch on one row, pins the bar, restores list focus on Back and guards unsaved changes. Open: build not started. Verify at close: `MeetingTemplatesPageTests.narrowHeaderKeepsBackAndPreview`, `backRestoresListFocus`, `backGuardsUnsavedChanges`.
- [ ] CHK-030 The instructions-only decision sits next to Instructions, names the fillable sections before conversion and keeps Keep instructions only. Open: build not started. Verify at close: `MeetingTemplatesPageTests.instructionsOnlyNamesFillableSectionsBeforeConversion`.
- [ ] CHK-031 Auto explains fallback once and one read-only cue keeps Duplicate to edit primary while New template and Import keep their priority. Open: build not started. Verify at close: `MeetingTemplatesPageTests.autoFallbackExplainedOnce`.
- [ ] CHK-032 Starter Instructions read as reading text, the code well holds only literal layout, Duplicate to edit is primary and Set as default secondary. Open: build not started. Verify at close: `MeetingTemplatesPageTests.starterUsesReadingText`.
- [ ] CHK-033 Templates matches the approved Repair and Preview boards in the side-by-side check and renders `57h-templates-repair` and `57i-templates-preview`. Open: build not started. Verify at close: `scratch/side-by-side.md` Repair and Preview rows.

## Design system, docs and verification

- [ ] CHK-034 List row, Tag group, Editable table, Action bar, Notice, Line-numbered editor and Sample notes preview each have an A1 component folder `app/design-system/components/<name>/README.md` with its five headings, relative symlinks with Git mode 120000 to its Swift files and dedicated gallery PNG, a dedicated gallery render indexed in the component index and contact sheet, and a manifest entry in `components.json` whose `page` points at the folder README and whose `gallery` is extensionless. README entries, HTML anchors and specimens and the DESIGN.md sections touched are updated. Open: build not started. Verify at close: `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemCatalogTests` and done-check leg 6.
- [ ] CHK-035 `DesignSystemConventionTests` reports 0 violations and the raw-value ratchet holds, `DesignTokenExportTests` passes, tokens stay in `tokens.json` and `DesignSystemCatalogTests` enforces the A1 folders, relative symlinks, gallery decodes and folder README pages. Open: build not started. Verify at close: both gate runs.
- [ ] CHK-036 No new native dropdown, menu, picker, pop-up button or context menu is added, all menus use `MuesliActionPanel` and the app stays Dark and local. Open: build not started. Verify at close: done-check leg 5.
- [ ] CHK-037 Feature catalog, playbook, changelog, README, ARCHITECTURE and design-system docs are updated and the four checkers keep `scratch/baseline.md`. Open: build not started. Verify at close: done-check leg 7.
- [ ] CHK-038 No real name, email address, private meeting content, third-party image or binary is tracked under the packet. Open: build not started. Verify at close: done-check leg 7.
- [ ] CHK-039 The 26 library renders are re-taken and the five board renders are indexed and `check_set.py` passes with plain `python3`. Open: build not started. Verify at close: done-check leg 8.
- [ ] CHK-040 The build prints its ok line and two gate runs pass with zero failures and equal counts at or above the build-head baseline and at least 3125 tests. Open: build not started. Verify at close: done-check legs 2 and 3.
- [ ] CHK-041 `scripts/done-check.sh` fails only on the Manual and VoiceOver rows and the strict validator prints `RESULT: PASSED`. Open: build not started. Verify at close: done-check output and `validate.sh --strict --no-recursive`.
- [ ] CHK-042 [O] Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
- [ ] CHK-043 Mistral review of component architecture complete in `scratch/mistral-review.md` with no open P0 or P1. Open: build not started. Verify at close: task T037 and `scratch/mistral-review.md`.
- [ ] CHK-044 Mistral review of code style complete in `scratch/mistral-review.md` with no open P0 or P1. Open: build not started. Verify at close: task T038 and `scratch/mistral-review.md`.
- [ ] CHK-045 Mistral review of comments complete in `scratch/mistral-review.md` with no open P0 or P1 and no comment naming a packet, task, requirement or acceptance id. Open: build not started. Verify at close: task T039 and `scratch/mistral-review.md`.
- [ ] CHK-046 The five 004 board ledger rows for Voices, Matches, Tags, Repair and Preview are complete in `../board-ledger.json`, set equal to the five approved source boards, with board name, source id and hash, exact viewport, render path and hash, bound code SHA, Pass side-by-side decision and fixes covering REQ-001 to REQ-037. Open: build not started. Verify at close: done-check leg 9 and task T040.
- [ ] CHK-047 Common actions stay always visible and clickable on the People, Dictations, Dictionary and Templates action bars with their Command-K hints, no common action is reachable only through a shortcut menu and Return stays reserved for typing (CC-14). Open: build not started. Verify at close: done-check leg 5 action bar checks and task T041.
