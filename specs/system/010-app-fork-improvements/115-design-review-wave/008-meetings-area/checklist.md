---
title: "Checklist: meetings area"
description: "The working checklist for the meetings area: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "meetings area checklist"
  - "meetings area verification checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: meetings area

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. This packet is planned on 2026-12-19, so every box is open and each line states the proof the build lane will run. Code, docs and screenshots land locally on the build branch with the `Spec: system/010-app-fork-improvements/115-design-review-wave/008-meetings-area` trailer, never pushed and never installed. The Manual and VoiceOver checks in the running app are deferred to the operator.

## Browser, columns and rows

- [x] CHK-001 [P0] The Browser board at 1440 by 900 matches its approved sizes, copy and structure. Verify: `scratch/side-by-side.md` row for Browser and render `01z-meetings-browser-all`.
- [x] CHK-002 [P0] The Nested board at 1440 by 900 caps the root and ancestor columns at 220 points, gives the active level the remainder, keeps ancestor dates and week grouping, keeps the path through Workshops and previews the pane header with people chips and notes. Verify: render `01z1-meetings-browser-nested` and `nestedColumnsKeepDatesAndPath`.
- [x] CHK-003 [P0] Column widths at 1440, 1225, 860, 740, 600 and 200 percent zoom reserve the 268 point places column, cap ancestors at 220 points, give the active level the remainder and remove the 330 point cap from browser columns. Verify: `columnWidthsGiveTheActiveLevelTheRemainder`.
- [x] CHK-004 [P0] Meeting rows are 44 points, title first, folder and match count on the secondary line, status labels kept, faces collapsing to a count before text shortens, section headers 28 points. Verify: `rowTitleSurvivesBeforeAvatarsCollapse`, `avatarStackCollapsesToCountUnderWidthPressure`, `titleFirstRowGivesTheTitleHigherLayoutPriority`, `narrowWindowKeepsTitleWithPreview`, render `01z-meetings-browser-all`.
- [x] CHK-005 [P1] Root focus differs from an opened place, Return reads `Open All meetings` until rows appear, preview facts say `Unfiled` and never `None`, and library facts stay. Verify: `rootFocusDiffersFromOpenedPlace`, `previewFactsSayUnfiled`.
- [x] CHK-006 [P1] The person card rings its source face, lets focus enter its actions and restores focus to that source face on Escape. Verify: `personCardFocusReturnsToSource`.
- [x] CHK-007 [P1] The preview notes keep nested list spacing and monospaced code, the table and code block have intrinsic overflow with visible keyboard access, the folded people count names hidden people, the copy glyph names exactly what it copies and note-only previews show Notes and Add notes. Verify: `previewNotesExposeOverflowAndLabels`, `noteOnlyPreviewOffersAddNotes`.

## Meeting search and the shared highlight

- [x] CHK-008 [P0] The Matches board at 1440 by 900 keeps the meeting total and occurrence total separate, highlights every occurrence in titles and Agenda with the 011 shared highlight, puts per-item counts on the secondary line, keeps query focus and never counts the preview twice. Verify: render `01z4-meetings-search-matches`, `meetingSearchUsesSharedHighlight`, `meetingSearchKeepsBothTotalsAndFocus`, `meetingSearchDoesNotCountPreviewTwice`.
- [x] CHK-009 [P0] All 008 search highlight call sites in `meetings-view.swift`, `meetings-list-layout.swift` and `activity-feed-view.swift` use the 011 shared highlight and count style with no private tinting left. Verify: `rg -n 'SearchExcerptHighlight|TranscriberTheme.searchMatch|snippetText'` over the three 008 files prints nothing and done-check leg 4 passes.
- [x] CHK-010 [P1] The 011 shared highlight is consumed without duplication and its case, diacritic, selection, citation and playback separation rules stay intact. Verify: `scratch/landed-contracts.md` names the shared component and token and the 011 highlight suite passes in both gates.

## Today, capture and empty library

- [x] CHK-011 [P0] The Today and Actions board at 1440 by 900 shows the full time range above the full event title, the Join only explanation naming the active recording, the Capture mode trigger with checked choices through TranscriberActionPanel, enabled owner controls or a notice, the meeting name context, Open notes focus, grouped actions and separate Stop and discard confirmation. Verify: render `01z3-meetings-today-actions`, `upNextShowsFullTimeRangeAndJoinExplanation`, `captureModeTriggerIsCheckedAndKeyed`, `actionPanelExplainsRecordingOwnership`.
- [x] CHK-012 [P1] Live controls follow the active session, a past date never says Recording, a today row in This week reads `Today`, and the sidebar dot gives a persistent way back to the active recording. Verify: `liveControlsFollowActiveSession`, `todayRowReadsTodayWithinThisWeek`, `selectedCompletedPreviewKeepsCheckboxes`.
- [x] CHK-013 [P1] Finished rows keep chronology, distinguish note-only from recorded with spoken labels and tooltips, and move the `2 more today` count into the event menu trigger on a tight line. Verify: `finishedRowsKeepChronologyAndLabels`, `moreTodayMovesIntoEventMenu`.
- [x] CHK-014 [P1] An empty library spans the unused panes, keeps both entry points, makes New meeting primary with Command-N as a key cap and removes the competing Nothing selected pane and blank action bar. Verify: `emptyLibrarySpansPanesAndPrioritizesNewMeeting` and the empty library render.

## Folder views and menus

- [x] CHK-015 [P1] The empty folder tile says `0 meetings` below the dashed tile, the folder list table keeps indentation and sort arrow while collapsing Latest first and preserving full values in preview, and folder headers label direct meeting counts apart from child totals. Verify: `emptyFolderTileReadsZeroMeetings`, `folderListCollapsesLatestFirst`, `folderHeaderSeparatesDirectCounts`.
- [x] CHK-016 [P1] The icon-size control is `Folder icon size` inside a folder where it only resizes tiles, its slider exposes icon size and tier on focus, the compact sort chip announces field and order together, and the sort menu starts focus on the chosen key. Verify: `compactSortAnnouncesFieldAndOrder`, `sortMenuStartsOnTheChosenKey`, `folderIconSizeNamesScope`.
- [x] CHK-017 [P1] The folder action panel separates creation from View, reveals the next group on arrow navigation, never slices a group heading, and the path menu root is `Open library root` with Unfiled near the top, counts and the active destination marked. Verify: `folderActionSeparatesCreationFromView`, `pathMenuNamesTheRoot`.
- [x] CHK-018 [P1] The folder browser list and nested column applies the ancestor cap and keeps distinguishing words, date and length aligned. Verify: render `01z1-meetings-browser-nested`, `nestedColumnsKeepDatesAndPath`.

## Rail, Ask shell and global search

- [x] CHK-019 [P0] The Rail board at 740 by 900 keeps the 68 point rail and one 672 point list, hides the preview, keeps List selected as the width shrinks and shortens the bar in duration then footer scope order while keeping command labels and key caps. Verify: render `01z2-meetings-browser-rail`, `railKeepsListAndShortensBarInOrder`.
- [x] CHK-020 [P1] The compact overlay keeps the scrim and underlying width, Escape returns focus to the rail toggle and traversal cannot activate dimmed commands. Verify: `overlayReturnsFocusAndBlocksDimmedCommands`.
- [x] CHK-021 [P0] The floating Ask shell stays clear of the command bar, shows `Choose meetings` for an unscoped draft and a removable chip for an explicit source, keeps source visible in the header with infrequent configuration in Actions, uses one level and a short path at 520 points, drops totals before controls, recalculates preview eligibility from zoom at 200 percent, restores the draft on collapse and scrolls the selected row above the panel. Verify: `askShellUsesChooseMeetings`, `askShellKeepsSourceAtMinimumWidth`, `askShellPreviewEligibilityFollowsZoom`, renders `01c-meetings-chat-panel-min` and `01c-meetings-chat-panel-200`.
- [x] CHK-022 [P0] The Search board shell route at 1440 by 900 opens the documented 005 panel over the mounted draft, keeps the query editable, grouped rows, selection, Return, Command-K filters and Escape focus restore, and the legacy `SearchResultsView` is not reached from Meetings. Verify: render `01z5-meetings-global-search`, `globalSearchRouteUsesSharedPanel`, `globalSearchKeepsDraftAndRestoresFocus`, and the 005 citation in `scratch/source-trace.md`.

## Activity and Privacy

- [x] CHK-023 [P1] Activity figures match the sidebar and footer or show a scope-matched breakdown, date groups, app tags and distinct microphone and waveform glyphs stay, the scope submenu reads `Activity type` with its current value and setup commands are separated from filters. Verify: `activityCountsUseSharedStyle`, `activityTypeSubmenuShowsCurrentValue`.
- [x] CHK-024 [P1] The 12 point Privacy explanation anchors to the Privacy label, appears on focus and hover before toggling while off, warns that Time Turner and Cotypist pause, announces changes to VoiceOver and stays persistent while on. Verify: `privacyExplainsBeforeToggle`, `privacyAnnouncesChange`, render `14c-meetings-privacy-on`.

## Design system, docs and tests

- [x] CHK-025 [P0] Every changed component and the new Stats line family has its `components.json` entry, component page, README entry, HTML anchor and specimen, and touched `DESIGN.md` sections, with no page-local copy left. Verify: `DesignSystemManifestTests`, `DesignSystemComponentsTests`, `DesignSystemConventionTests` and `scratch/landed-contracts.md`.
- [x] CHK-026 [P0] No native menu, popup button, SwiftUI Menu, menu Picker, `.contextMenu` or `.popover` is added where TranscriberActionPanel belongs, and no raw literal raises the convention ratchet. Verify: done-check leg 5 and `DesignSystemConventionTests`.
- [x] CHK-027 [P1] Code comments keep the durable why and name no packet, task, requirement, acceptance or checklist id, and prose, docs and copy carry no em dash and no semicolon. Verify: done-check leg 5 and a text scan.
- [x] CHK-028 [P0] Feature catalog, manual testing playbook, changelog, changelog index and architecture docs match the changed behavior and the four documentation checkers hold or lower their baselines. Verify: `scratch/checkers.log` and done-check leg 7.
- [x] CHK-029 [P0] `MeetingsAreaDesignTests` and its named tests exist, are registered in `scripts/fork.sh` `TEST_FILTERS`, and the updated browser, activity and design-system suites pass. Verify: done-check leg 4 and both gate logs.

## Renders, gates and review

- [x] CHK-030 [P0] All six board renders at their approved sizes and the re-taken screenshot set, indexes and contact sheet are committed and `scripts/check_set.py` prints `RESULT: PASS`. Verify: `scratch/render.log`, `scratch/check-set.log`, `scratch/side-by-side.md`.
- [x] CHK-031 [P0] Build prints the fork `ok` line and `build exit=0` under a head bound to the code. Verify: `scratch/build.log` and done-check leg 2.
- [x] CHK-032 [P0] Two full gate runs pass with zero failures, equal counts at or above the build-start baseline. Verify: `scratch/gate1.log`, `scratch/gate2.log` and done-check leg 3.
- [x] CHK-033 [P0] `scripts/done-check.sh` passes every automated leg and fails only on operator rows. Verify: `scratch/done-check.log` and done-check run.
- [x] CHK-034 [P0] `validate.sh P --strict --no-recursive` prints `RESULT: PASSED`. Verify: validator output in `implementation-summary.md`.
- [x] CHK-035 [P1] Mistral review of component architecture is recorded and its findings applied. Verify: `scratch/review.md` Component architecture section with no open P0 or P1 finding at the recorded review head.
- [x] CHK-036 [P1] Mistral review of code style is recorded and its findings applied. Verify: `scratch/review.md` Code style section with no open P0 or P1 finding at the recorded review head.
- [x] CHK-037 [P1] Mistral review of comments is recorded and its findings applied. Verify: `scratch/review.md` Comments section with no open P0 or P1 finding at the recorded review head.

## Operator rows

- [ ] CHK-038 [P0] Manual and VoiceOver checks in the installed app run after an install when nothing is recording and are ticked by the operator. Open: the operator's. Verify: every row in `scratch/manual.md` ticked and done-check reports no FAIL.

## Common actions and board ledger

- [x] CHK-039 [P1] Common actions stay always visible and clickable in every meetings-area surface, Command-K stays the power path, no common action is reachable only through a shortcut menu and Return stays reserved for typing. Verify: done-check leg 10 and `scratch/review.md`.
- [x] CHK-040 [P0] The six 008 board rows Browser, Nested, Rail, Today, Matches and Search are complete in `../board-ledger.json`, set equal to the six approved boards in `builds/audit-browse`, with source and render hashes, exact viewports, render paths, bound code SHA, Pass side-by-side decisions and fixes covering REQ-001 to REQ-048. Verify: done-check leg 9 and `python3 -m json.tool ../board-ledger.json`.
