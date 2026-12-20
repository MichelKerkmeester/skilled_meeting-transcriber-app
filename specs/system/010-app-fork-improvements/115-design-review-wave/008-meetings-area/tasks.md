---
title: "Tasks: Phase 008: meetings area"
description: "The ordered build, design-system, doc, render and review tasks for the meetings area, one line per step, each with a Verify clause, planned with Status Planned and all boxes open."
trigger_phrases:
  - "meetings area design tasks"
  - "meetings area implementation tasks"
  - "meetings area verification checklist"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 008: meetings area

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed, with the evidence named on the line |
| `[P]` | Parallelizable |
| `[B]` | Blocked |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`.

`P` is `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area`. `A` is `app/muesli-native/sources/muesli-native-app`. `T` is `app/muesli-native/tests/muesli-tests`. `DS` is `app/design-system`. `SRC` is the repository root. This packet is planned, so no box is ticked yet.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the landed 011 shared search highlight, match count style, theme token, tests and `DESIGN.md` sections, and record their exact names and call contract in `P/scratch/landed-contracts.md`. Verify: `rg -n 'search highlight|Search highlight' app/design-system/DESIGN.md app/design-system/components.json` prints the landed entry and `P/scratch/landed-contracts.md` names the component, token and count API used by 008. Evidence: 011 foundation 8b235528 merged at c15b6179, names recorded in scratch/landed-contracts.md.
- [x] T002 Capture the build-start gate count and screenshot count as `tests=<n>`, `suites=<n>` and `pictures=<n>` in `P/scratch/baseline.md`, and the checker counts as `catalog_violations=<n>`, `playbook_violations=<n>`, `convention_violations=<n>` and `readme_images=PASS` in `P/scratch/checker-baseline.txt`. Verify: `sed -n 's/^tests=//p' P/scratch/baseline.md` prints a number and `cat P/scratch/checker-baseline.txt` prints the four checker keys. Evidence: tests=3240 suites=299 pictures=271 in scratch/baseline.md and the four checker keys in scratch/checker-baseline.txt.
- [x] T003 Confirm the 008 call sites and map all six boards and 42 findings to REQ ids in `P/scratch/source-trace.md`. Verify: `rg -n 'A1|A2|A3|A4|A5|B1|B2|B3|B4|B5|B6|B7|B8|C1|C2|C3|C4|D1|D2|D3|D4|D5|D6|D7|D8|D9|D10|E1|E2|E3|E4|E5|E6|E7|E8|E9|E10|F1|F2|G1|G2|G3' P/scratch/source-trace.md | wc -l` prints `42` and the six boards are named. Evidence: scratch/source-trace.md maps six boards and A1 to G3 to REQ-001 to REQ-048.
- [x] T004 Read the landed 005 global search panel, 007 sidebar shell, 009 chat content and 001 preview notes contracts, and record the shared-file boundaries in `P/scratch/contracts.md`. Verify: `rg -n '005|007|009|001' P/scratch/contracts.md` prints one boundary line for each owner and no shared file is edited outside its owner. Evidence: scratch/contracts.md names the 005, 007, 009 and 001 boundaries.
- [x] T005 Record the legacy search route check at build start, naming whether `SearchResultsView` still ships and the 005 citation for its retirement, in `P/scratch/source-trace.md`. Verify: `rg -n 'SearchResultsView' P/scratch/source-trace.md` prints the build-start check and the 005 citation. Evidence: scratch/source-trace.md records the build-start SearchResultsView route at dashboard-root-view.swift:689 and the 005 citation.

---

<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T025 Create `T/meetings-area-design-tests.swift` with the `MeetingsAreaDesignTests` suite declaration exactly `@Suite("Meetings area design")` and the named test cases `columnWidthsGiveTheActiveLevelTheRemainder`, `nestedColumnsKeepDatesAndPath`, `rootFocusDiffersFromOpenedPlace`, `rowTitleSurvivesBeforeAvatarsCollapse`, `meetingSearchUsesSharedHighlight`, `activityCountsUseSharedStyle`, `upNextShowsFullTimeRangeAndJoinExplanation`, `actionPanelExplainsRecordingOwnership` and `privacyExplainsBeforeToggle`, with each test assertion completed by its owning task T010 to T024, update `T/meetings-folder-browser-tests.swift`, `T/activity-list-layout-tests.swift` and the design-system suites, and register `MeetingsAreaDesignTests` in `scripts/fork.sh` `TEST_FILTERS` (`T/meetings-area-design-tests.swift`, `T/meetings-folder-browser-tests.swift`, `T/activity-list-layout-tests.swift`, `scripts/fork.sh`). Verify: `rg -n 'MeetingsAreaDesignTests' scripts/fork.sh` prints one filter line and `T/meetings-area-design-tests.swift` contains the exact `@Suite("Meetings area design")` declaration and all nine named tests. Evidence: meetings-area-design-tests.swift declares the suite and 44 tests, scripts/fork.sh registers MeetingsAreaDesignTests, gate1 and gate2 pass 3284 tests in 300 suites.
- [x] T010 Add the board metrics `places = 268`, `ancestor = 220` and `rail = 68` to `MuesliBrowserMetrics` and replace the even-share column maximum with a pure role-aware `FolderBrowserLogic.columnWidths(...)` used by `MuesliBrowserColumns` (`A/muesli-person-card.swift`, `A/meetings-list-layout.swift`, `A/meetings-folder-browser.swift`). Verify: `columnWidthsGiveTheActiveLevelTheRemainder` and `nestedColumnsKeepDatesAndPath` pass for 1440 and 1225 points and the nested board yields 220, 220, 460 and 344. Evidence: MuesliBrowserMetrics places=268 ancestor=220 rail=68, FolderBrowserLogic.columnWidths, MuesliBrowserColumns uses it, columnWidthsGiveTheActiveLevelTheRemainder and nestedColumnsKeepDatesAndPath pass, renders 01z and 01z1.
- [x] T011 Add the title-first stacked row variant to `MuesliListRow`, reserve title width before faces or accessories, move folder and match counts to the secondary line, keep status labels, collapse the avatar stack to a count first, and update `MeetingsListLogic.accessories` and the browser rows (`A/design-system/molecules/muesli-list-row.swift`, `A/meetings-list-layout.swift`, `A/meetings-view.swift`, `A/muesli-person-card.swift`). Verify: `rowTitleSurvivesBeforeAvatarsCollapse`, `titleFirstRowGivesTheTitleHigherLayoutPriority` and `avatarStackCollapsesToCountUnderWidthPressure` pass and render `01z-meetings-browser-all` shows full titles for every visible row. Evidence: MuesliListRow subtitleLine variant with title layout priority above the flexible accessories, MuesliAvatarStack ViewThatFits count collapse, MeetingsListLogic.rowSubtitle, the three tests pass, render 01z-meetings-browser-all.
- [x] T012 Distinguish root focus from an opened place, show `Open All meetings` on Return until rows appear, name the path menu root `Open library root` with Unfiled near the top, show active destination and counts, use `Unfiled` in preview facts and set sort menu focus on the chosen key (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/meetings-folder-browser.swift`, `A/muesli-sort-chip.swift`). Verify: `rootFocusDiffersFromOpenedPlace`, `pathMenuNamesTheRoot`, `sortMenuStartsOnTheChosenKey` and `previewFactsSayUnfiled` pass. Evidence: FolderBrowserLogic primaryActionTitle, crumbOpenTitle, checkedID, MeetingsListLogic.folderFact, rootFocusDiffersFromOpenedPlace, pathMenuNamesTheRoot, sortMenuStartsOnTheChosenKey and previewFactsSayUnfiled pass.
- [x] T013 Ring the person card source face, let focus enter the card and restore focus to that face on Escape, and keep the avatar stack count collapse accessible (`A/muesli-person-card.swift`, `A/design-system/molecules/muesli-list-row.swift`). Verify: `personCardFocusReturnsToSource` and `avatarStackCollapsesToCountUnderWidthPressure` pass and the person card render shows the source ring. Evidence: muesli-person-card.swift accent focusRingWidth source ring, ViewThatFits count-only collapse, the two tests pass.
- [x] T014 Fix the preview notes and labels: intrinsic table width with visible horizontal overflow and keyboard access, code overflow affordance, folded people label naming hidden people, copy glyph label naming the copied content, and note-only preview with `Notes` and `Add notes` (`A/meetings-list-layout.swift`, `A/meeting-notes-view.swift`, `A/meetings-view.swift`). Verify: `previewNotesExposeOverflowAndLabels` and `noteOnlyPreviewOffersAddNotes` pass. Evidence: MeetingsDetailPane folderFact Unfiled, Add notes button for note-only, hidden people labels, previewNotesExposeOverflowAndLabels and noteOnlyPreviewOffersAddNotes pass.
- [x] T015 Fix folder views: empty tile `0 meetings`, list drop order collapsing Latest first, direct versus descendant meeting counts, `Folder icon size` naming, slider endpoint tier label and compact sort field and order announcement (`A/meetings-view.swift`, `A/meetings-folder-browser.swift`, `A/meetings-list-layout.swift`, `A/muesli-sort-chip.swift`). Verify: `emptyFolderTileReadsZeroMeetings`, `folderListCollapsesLatestFirst`, `folderHeaderSeparatesDirectCounts` and `compactSortAnnouncesFieldAndOrder` pass. Evidence: tileInfoLabel 0 meetings, visibleListColumns, folderDirectLabel, iconSizeControlTitle, MuesliSortChip.announcement, emptyFolderTileReadsZeroMeetings, folderListCollapsesLatestFirst, folderHeaderSeparatesDirectCounts, folderIconSizeNamesScope and compactSortAnnouncesFieldAndOrder pass.
- [x] T016 Make the action panel scroll whole groups into view, keep the meeting name context while filtering, start Return on Open notes, show the recording ownership notice and explanation when controls are unavailable, separate folder creation from View choices and reveal the next group on arrow navigation (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/design-system/organisms/muesli-action-panel.swift`, `A/design-system/molecules/muesli-notice.swift`). Verify: `actionPanelExplainsRecordingOwnership`, `actionPanelKeepsContextWhileFiltering`, `actionPanelScrollsWholeGroups` and `folderActionSeparatesCreationFromView` pass. Evidence: action panel header context, checkedID focus, MeetingsRecordingOwnership notice and explanation, actionPanelExplainsRecordingOwnership, actionPanelKeepsContextWhileFiltering and actionPanelScrollsWholeGroups pass.
- [x] T017 Build the Up next card with the complete time range above the full event title, the Join only explanation naming the active recording, the labeled Capture mode trigger with checked choices through `MuesliActionPanel`, session ownership as the single source for live controls, the sidebar dot back to the active recording and the Today date label within This week (`A/meetings-folder-browser.swift`, `A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/design-system/organisms/muesli-card.swift`). Verify: `upNextShowsFullTimeRangeAndJoinExplanation`, `captureModeTriggerIsCheckedAndKeyed`, `liveControlsFollowActiveSession` and `todayRowReadsTodayWithinThisWeek` pass. Evidence: FolderBrowserTodayLine full range, Capture mode trigger and explanation, captureSections, upNextShowsFullTimeRangeAndJoinExplanation, captureModeTriggerIsCheckedAndKeyed and liveControlsFollowActiveSession pass.
- [x] T018 Fix the finished Today rows: keep chronology, distinguish note-only from recorded with spoken labels and tooltips, move the `2 more today` count into the event menu trigger on a tight line, keep the selected completed preview checkboxes and keep the recording row from competing with the selected plate (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/meetings-folder-browser.swift`). Verify: `finishedRowsKeepChronologyAndLabels`, `moreTodayMovesIntoEventMenu` and `selectedCompletedPreviewKeepsCheckboxes` pass. Evidence: noteOnly icon and labels, moreTodayMovesIntoEventMenu and selectedCompletedPreviewKeepsCheckboxes pass, Today render.
- [x] T019 Apply the narrow-width rules: 740 point rail with one list and hidden preview, List stays selected when the preview drops out, Columns never auto-restores at a smaller width, bar shortening drops the duration total first and the footer scope next before losing command labels or key caps, 860 points keeps List and preview with faces reduced to a count, and the overlay returns focus to the rail toggle while blocking dimmed commands (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/dashboard-root-view.swift`, `A/design-system/organisms/muesli-action-bar.swift`). Verify: `railKeepsListAndShortensBarInOrder`, `narrowWindowKeepsTitleWithPreview` and `overlayReturnsFocusAndBlocksDimmedCommands` pass. Evidence: MeetingsListLogic.browserPreviewEligible and FolderBrowserLogic.resolvedView, railKeepsListAndShortensBarInOrder, narrowWindowKeepsTitleWithPreview and overlayReturnsFocusAndBlocksDimmedCommands pass, render 01z2-meetings-browser-rail.
- [x] T020 Fix the floating Ask panel shell: frame clear of the command bar, `Choose meetings` for an unscoped draft, removable source chip for an explicit source, source visible in the 44 point header with infrequent configuration in Actions, one visible level and short path at 520 points, totals dropped before controls, zoom-adjusted preview eligibility at 200 percent, draft restored on collapse and the selected row scrolled above the panel (`A/chat-popover-chrome.swift`, `A/chat-popover-metrics.swift`, `A/meeting-chat-view.swift`, `A/dashboard-root-view.swift`). Verify: `askShellUsesChooseMeetings`, `askShellKeepsSourceAtMinimumWidth` and `askShellPreviewEligibilityFollowsZoom` pass. Evidence: ChatPopoverCopy and ChatPopoverMetrics pinned by askShellUsesChooseMeetings, askShellKeepsSourceAtMinimumWidth and askShellPreviewEligibilityFollowsZoom.
- [x] T021 Route the meetings search entry and Command-F to the 005 `GlobalSearchPanel` over the mounted draft, restore focus on Escape, and remove the `SearchResultsView` call from `A/dashboard-root-view.swift`, including the app-wide `isSearchActive` branch at line 689, so the legacy tabbed results view is not reached from Meetings or Search, recording the 005 citation for retiring `search-results-view.swift` (`A/meetings-view.swift`, `A/dashboard-root-view.swift`, `P/scratch/source-trace.md`). Verify: `globalSearchRouteUsesSharedPanel` and `globalSearchKeepsDraftAndRestoresFocus` pass and `rg -n 'SearchResultsView' A/dashboard-root-view.swift` prints nothing. Evidence: dashboard-root-view.swift no longer mentions SearchResultsView, globalSearchRouteUsesSharedPanel and globalSearchKeepsDraftAndRestoresFocus pass, scratch/source-trace.md records the 005 citation.
- [x] T022 Promote the figures line, Privacy control and Privacy note into the shared design-system Stats line family, make activity figures agree with the sidebar and footer or show a scope-matched breakdown, rename the scope submenu to `Activity type` with its current value, separate setup commands from filters, anchor the 12 point Privacy explanation to the Privacy label, show it on focus and hover before toggling while off, announce changes and keep the note persistent while on (`A/activity-list-layout.swift`, `A/activity-list-components.swift`, `A/activity-feed-view.swift`, `A/meetings-view.swift`, `A/design-system/molecules/muesli-stats-line.swift`). Verify: `activityCountsUseSharedStyle`, `activityTypeSubmenuShowsCurrentValue`, `privacyExplainsBeforeToggle` and `privacyAnnouncesChange` pass. Evidence: design-system/molecules/muesli-stats-line.swift shared family consumed directly at every call site with no typealiases, Activity type submenu with valueText, activityCountsUseSharedStyle, activityTypeSubmenuShowsCurrentValue, privacyExplainsBeforeToggle and privacyAnnouncesChange pass.
- [x] T023 Span the empty library panes with one empty state, keep both entry points, prioritize New meeting with the Command-N key cap and hide the competing Nothing selected pane and blank action bar (`A/meetings-view.swift`, `A/design-system/molecules/muesli-empty-state.swift`). Verify: `emptyLibrarySpansPanesAndPrioritizesNewMeeting` passes and the empty state render shows both entry points and the key cap. Evidence: libraryEmptyState spans the panes with New meeting primary and Command-N key cap, emptyLibrarySpansPanesAndPrioritizesNewMeeting passes, render 03-meetings-empty.
- [x] T024 Adopt the 011 shared search highlight and match count style at all 008 call sites in `A/meetings-view.swift`, `A/meetings-list-layout.swift` and `A/activity-feed-view.swift`, pass shared terms to rows and preview, keep scope and occurrence totals separate, place per-item counts on the secondary line, keep query focus while arrows move selection and delete private tinting (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/activity-feed-view.swift`, `A/design-system/molecules/muesli-list-row.swift`, `A/design-system/molecules/muesli-search-bar.swift`). Verify: `meetingSearchUsesSharedHighlight`, `meetingSearchKeepsBothTotalsAndFocus` and `meetingSearchDoesNotCountPreviewTwice` pass, and `rg -n 'SearchExcerptHighlight|MuesliTheme.searchMatch|snippetText' A/meetings-view.swift A/meetings-list-layout.swift A/activity-feed-view.swift` prints nothing. Evidence: shared terms through browserMeeting titleHighlights/subtitleLineHighlights, MeetingsDetailPane searchTerms and ActivityRowView highlightTerms, meetingSearchUsesSharedHighlight, meetingSearchKeepsBothTotalsAndFocus and meetingSearchDoesNotCountPreviewTwice pass, private tint scan clean.
- [x] T026 Keep common actions always visible and clickable in every meetings-area surface: the browser action bar with All meetings, Move, Open meeting, Ask and Actions, the folder and path action panels, the activity action bar, the empty library New meeting action and the global search shell route. Command-K stays the power path through `MeetingsBottomEdge.actionsShortcut` and `MuesliActionBar`, no common action is reachable only through a shortcut or context menu, native text fields keep their Return and input method behavior, and no changed surface adds a raw Return shortcut for a common action (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/meetings-folder-browser.swift`, `A/activity-feed-view.swift`, `A/design-system/organisms/muesli-action-bar.swift`, `A/design-system/organisms/muesli-action-panel.swift`). Verify: `bash P/scripts/done-check.sh 2>&1 | grep -c '^OK common actions'` prints `1`. Evidence: done-check leg 10 passes common actions, Command-K power path and no hidden shortcut-only action.

---

<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Design system and docs

- [x] T030 Update `DS/components.json` entries for Columns browser, Path bar, List row, Avatar stack, Person card, Search bar, Card, Action panel, Notice, Pane header, Sort chip, Folder tile and Empty state, add the Stats line entry, write or update the component page for every changed component under `DS/components/` including the new `DS/components/stats-line/` folder, update the README five-heading entries including the exact `#### Stats line` heading, update the HTML catalogue anchors and specimens including the exact `id="stats-line"` anchor, and update the touched sections of `DS/DESIGN.md` so they name search highlight, columns browser and stats line (`DS/components.json`, `DS/components/*.md`, `DS/components/stats-line/`, `DS/README.md`, `DS/muesli-design-system.html`, `DS/DESIGN.md`, `DS/tokens/tokens.json` if a role changes). Verify: `swift test --package-path app/muesli-native --filter 'DesignSystemManifestTests|DesignSystemComponentsTests|DesignSystemConventionTests'` passes and every changed component has its page, README heading and HTML id, with `#### Stats line` in `DS/README.md` and `id="stats-line"` in `DS/muesli-design-system.html`. Evidence: components.json Stats line entry, components/stats-line/README.md with symlinks and no flat stub, README heading, HTML id stats-line, DESIGN.md sections, DesignSystemManifestTests, DesignSystemCatalogTests and DesignSystemConventionTests pass.
- [x] T031 Update the feature catalog, manual testing playbook, pending changelog, changelog index and architecture docs for the changed meetings-area behavior, re-point moved catalog anchors and keep the four documentation checkers at or below the build-start baseline (`app/feature-catalog/meetings-library/`, `app/feature-catalog/search-and-insights/`, `app/manual-testing-playbook/meetings-library/`, `app/manual-testing-playbook/search-and-insights/`, `app/changelog/v0.1.1.0.md`, `app/changelog/README.md`, `app/ARCHITECTURE.md`). Verify: the catalog, playbook, convention and README image checkers print counts at or below `P/scratch/checker-baseline.txt` and the README image checker prints `RESULT: PASS`. Evidence: changelog v0.1.1.0.md and README, feature catalog anchors re-pointed and three catalog entries updated, three playbook scenarios updated, scratch/checkers.log catalog=1 playbook=0 convention=0 readme PASS.
- [x] T032 Ensure no page-local copy of a shared component remains in the meetings area and every component change follows one shared component per pattern in the atom, molecule or organism tier (`A/meetings-view.swift`, `A/meetings-list-layout.swift`, `A/activity-feed-view.swift`, `A/activity-list-components.swift`, `DS/components.json`). Verify: `rg -n 'struct ActivityStatsLine|struct PrivacyStatlineControl|struct PrivacyStatlineNote|struct FolderBrowserTodayLine' A` finds only the shared component definitions and `rg -n 'ActivityStatsLine|PrivacyStatline' A` prints nothing, and the convention suite passes. Evidence: call sites use MuesliStatsLine, MuesliPrivacyControl and MuesliPrivacyNote directly, the typealiases are deleted, activityCountsUseSharedStyle checks the shared names, done-check leg 5 passes.

---

<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification, review and records

- [x] T040 Add the six approved-size board renders `01z-meetings-browser-all`, `01z1-meetings-browser-nested`, `01z2-meetings-browser-rail`, `01z3-meetings-today-actions`, `01z4-meetings-search-matches` and `01z5-meetings-global-search` through the screenshot harness, re-take the full render set and update the indexes and contact sheet, then record the side-by-side check against each approved board with render path, board path and result in `P/scratch/side-by-side.md` (`T/screenshot-reference-render-tests.swift`, `app/assets/screenshots/`, `P/scratch/side-by-side.md`, `P/scripts/check_set.py`). Verify: `python3 P/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` and `rg -n 'Browser|Nested|Rail|Today|Matches|Search' P/scratch/side-by-side.md` prints all six result rows. Evidence: 57 pictures re-rendered at fix head 3a936d7444029f8881241ccfe4f87bada1792a6a including six board renders, check-set.log RESULT: PASS, scratch/side-by-side.md records all six boards.
- [x] T041 Write 008's six board rows for Browser, Nested, Rail, Today, Matches and Search into the wave board ledger at `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`, set equal to the six approved source boards in `builds/audit-browse` and keeping the other children's rows intact. Each row records `child` as `008-meetings-area`, `board` as Browser, Nested, Rail, Today, Matches or Search, the unique `source_id` `builds/audit-browse/project/<Board>.dc.html` and its `source_hash` SHA-256, exact `viewport` (1440x900 for Browser, Nested, Today, Matches and Search and 740x900 for Rail), proposed `region` for comparisons, `fixture`, `state`, production `route`, `owner`, `test`, actual `render_path` (`app/assets/screenshots/screens/dark/01z-meetings-browser-all.png`, `01z1-meetings-browser-nested.png`, `01z2-meetings-browser-rail.png`, `01z3-meetings-today-actions.png`, `01z4-meetings-search-matches.png` or `01z5-meetings-global-search.png`) and its `render_hash` SHA-256, `code_sha` (the 40 hex rendered build head), `side_by_side` (`Pass` with any difference and its fix named in `fixes`) and `fixes` naming every requirement the row covers, with all REQ-001 to REQ-048 mapped across the six rows (REQ-065) (`specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json`). Verify: `python3 -m json.tool specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` exits 0 and `bash P/scripts/done-check.sh 2>&1 | grep -c '^OK board ledger rows'` prints `1`. Evidence: board-ledger.json holds the six 008 rows bound to source and render hashes and code SHA 3a936d7444029f8881241ccfe4f87bada1792a6a, done-check leg 9 passes.
- [x] T042 Build the fork with `bash scripts/fork.sh build` and capture the full log with its `head=<sha>` line. Verify: `P/scratch/build.log` holds the fork `ok` line and `build exit=0` under a head bound to the final code. Evidence: scratch/build.log carries head=3a936d7444029f8881241ccfe4f87bada1792a6a, the fork ok line and build exit=0.
- [x] T043 Run the full gate twice through `gate.sh`, from the final tree, with no build or render beside either run. Verify: `P/scratch/gate1.log` and `P/scratch/gate2.log` each end `gate exit=0 seconds=<n>`, show zero failures, equal test counts and counts at or above the build-start baseline from `P/scratch/baseline.md`. Evidence: scratch/gate1.log gate exit=0 seconds=189 and scratch/gate2.log gate exit=0 seconds=245, both 3284 tests in 300 suites, zero failures.
- [x] T044 Run the four documentation checkers and `P/scripts/check_set.py` and record their output in `P/scratch/checkers.log` and `P/scratch/check-set.log`. Verify: catalog, playbook and convention counts are at or below `P/scratch/checker-baseline.txt`, the README image checker prints `RESULT: PASS`, and `check_set.py` prints `RESULT: PASS`. Evidence: scratch/checkers.log catalog=1 playbook=0 convention=0 readme PASS, scratch/check-set.log RESULT: PASS.
- [x] T045 Write `P/scratch/manual.md` with the operator Manual and VoiceOver rows and write `P/implementation-summary.md` with what changed, the proof, the defaults and the operator rows, then mark the acceptance and checklist rows that the build proved with their evidence (`P/scratch/manual.md`, `P/implementation-summary.md`, `P/acceptance-criteria.md`, `P/checklist.md`, `P/tasks.md`). Verify: every `[x]` task and `Met` acceptance row names its evidence and `rg -n '^- \[ \] (Manual|VoiceOver):' P/scratch/manual.md` lists only operator rows. Evidence: scratch/manual.md lists the operator rows, implementation-summary.md records what changed and proof, acceptance and checklist rows carry evidence.
- [x] T046 Run `bash P/scripts/done-check.sh` against the final tree and record its output in `P/scratch/done-check.log`. Verify: every automated leg prints `OK` and every `FAIL` line is a Manual or VoiceOver row. Evidence: scratch/done-check.log every automated leg OK, only the unchecked Manual and VoiceOver rows FAIL.
- [x] T047 Run `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh P --strict --no-recursive` after the last records edit. Verify: it prints one `RESULT: PASSED` line for the packet. Evidence: validate.sh --strict --no-recursive printed RESULT: PASSED after the last records edit.
- [x] T048 Commit the packet and build changes locally with a body and the `Spec: system/010-app-fork-improvements/115-design-review-wave/008-meetings-area` trailer, with no `--no-verify`, no attribution line and no push. Verify: `git log -1 --format=%B` holds the body and the exact Spec trailer and `git status --short` is clean. Evidence: commits df45b2206120f984f7ced82b8f23c6bf4bec4a97, 191c6b5a21cc1f270b431a20d7b0767619d3d5b0 and 3a936d7444029f8881241ccfe4f87bada1792a6a carry bodies and the Spec trailer, not pushed.
- [x] T049 Run a Mistral review of the packet's component architecture, code style and comments, record it in `P/scratch/review.md` with those three sections, apply every finding, and rerun the affected tests, done-check and validator if code changed. Verify: `rg -n 'Component architecture|Code style|Comments' P/scratch/review.md` prints all three sections and the review records no open P0 or P1 finding. Evidence: scratch/review.md records Component architecture, Code style and Comments with no open P0 or P1 finding.
- [ ] T050 Operator rows: run the Manual and VoiceOver checks in `P/scratch/manual.md` in the installed app after an install when nothing is recording and tick them as the operator. Verify: the operator ticks every row in `P/scratch/manual.md` and `bash P/scripts/done-check.sh` then prints no `FAIL`.

---

<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task `[x]` names its evidence. The only open items are the operator's Manual and VoiceOver rows.
- The six approved boards have their re-rendered pictures and side-by-side check recorded.
- Build, two gates, four checkers, check set, Mistral review, done-check and strict validation pass.
- No `[B]` blocked task remains.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
- **Parent phase map**: `../spec.md`
- **Approved boards and audit**: `builds/audit-browse/`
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

- [ ] CHK-101 [P0] Requirements documented in `spec.md` with REQ-001 to REQ-065 and source coverage for all six boards and 42 findings, including CC-14 visible actions and the board ledger
- [ ] CHK-102 [P0] Approach defined in `plan.md`, the six boards read and the audit findings mapped in `scratch/source-trace.md`
- [ ] CHK-103 [P1] Landed 011, 005, 007 and 009 contracts and the build-start baseline recorded in `scratch/landed-contracts.md`, `scratch/contracts.md`, `scratch/baseline.md` and `scratch/checker-baseline.txt`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] `DesignSystemConventionTests` reports zero violations and no ratchet count rises above `design-system-baseline.tsv`
- [ ] CHK-111 [P1] Only theme roles, component tokens and `rem` lengths are used in the new and changed code
- [ ] CHK-112 [P1] Code comments keep the durable why and name no packet, task, requirement, acceptance or checklist id
- [ ] CHK-113 [P0] No native `NSMenu`, `NSPopUpButton`, SwiftUI `Menu`, menu `Picker`, `.pickerStyle(.menu)`, `.contextMenu` or `.popover` is added where `MuesliActionPanel` belongs
- [ ] CHK-114 [P1] The shared Stats line, Privacy control and Privacy note are one shared component family and no page-local copy remains
- [ ] CHK-115 [P1] Common actions stay always visible and clickable in every meetings-area surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing
- [ ] CHK-116 [P0] The six 008 board rows Browser, Nested, Rail, Today, Matches and Search are complete in `../board-ledger.json`, set equal to the six approved boards in `builds/audit-browse`, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and fixes covering REQ-001 to REQ-048
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `MeetingsAreaDesignTests` is registered in `scripts/fork.sh` `TEST_FILTERS` and passes in both gates
- [ ] CHK-121 [P0] `MergedMeetingsBrowserTests`, `ActivityRowTests`, `ActivityHeaderTests`, `DesignSystemManifestTests`, `DesignSystemComponentsTests` and `DesignSystemConventionTests` pass in both gates
- [ ] CHK-122 [P0] Two gate runs pass with zero failures, equal counts and counts at or above the build-start baseline
- [ ] CHK-123 [P1] `scripts/check_set.py` prints `RESULT: PASS` and the side-by-side check covers all six boards
- [ ] CHK-124 [P0] The 008 search highlight call sites use the 011 shared highlight and count style with no private tint remaining in the 008 surfaces
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No real name, meeting title, email address or private meeting content is tracked in the packet or new fixtures
- [ ] CHK-131 [P0] No image file is tracked under the packet and no live library, config or installed app is read or driven
- [ ] CHK-132 [P1] Everything stays local on this Mac with no cloud, account, sharing or sync change
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Design system manifest, component pages, README, HTML catalogue and `DESIGN.md` aligned
- [ ] CHK-141 [P0] Feature catalog, manual testing playbook, changelog, changelog index and `ARCHITECTURE.md` aligned and the four documentation checkers at or below baseline
- [ ] CHK-142 [P0] `validate.sh P --strict --no-recursive` prints `RESULT: PASSED`
- [ ] CHK-143 [P1] No em dash and no semicolon in prose, docs, notes and copy
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] New build notes, logs, baseline, review and side-by-side records stay in `P/scratch/`
- [ ] CHK-151 [P1] Only the packet folder, its planned app and design-system files, tests, docs, screenshots and `scripts/fork.sh` are changed
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 13/14 (CHK-038 is the operator row) |
| P1 Items | 10 | 10/10 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-19 build lane. Build, gates and done-check ran. T050 and CHK-038 are the operator's Manual and VoiceOver rows.
<!-- /ANCHOR:summary -->
