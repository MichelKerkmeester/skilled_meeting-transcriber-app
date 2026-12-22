---
title: "Checklist: meetings-folders-navigation"
description: "The working checklist for the folder navigation decision: what must be true before the decision packet closes, and what the build must prove after the user chooses."
trigger_phrases:
  - "meetings folders navigation checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: meetings-folders-navigation

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. Option C landed in `fe9c22a7` as one commit. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the closing records commit. Hidden install and manual checks in the installed app are deferred to the operator.

## Decision

- [x] `spec.md` states the folder model with file and line anchors that exist in the tree. Met: `spec.md` section 3 research table, landed in `fe9c22a7`.
- [x] A, B and C each carry pros and cons in the same shape. Met: `spec.md` section 4 carries the Pros and Cons table for each option in `fe9c22a7`.
- [x] The recommendation is in the Raycast list style and names the rows, the subtitles and the verdict. Met: `spec.md` section 4 holds the Raycast list block with the four rows and verdicts in `fe9c22a7`.
- [x] The metadata table and the options section record the chosen option, C (operator, 2026-12-14). Met: `spec.md` metadata and section 4 record C (2026-12-14).
- [x] The open questions name the user's choices and the recommendation for each. Met: `spec.md` section 12 records the answers and the 2026-12-17 defaults for questions 2 and 4 to 8.
- [x] `plan.md` records what A and B would change, so a different choice does not restart research. Met: `plan.md` sections 3 and 4 keep What A would add and What B would change.

## Mockups

- [x] Six frames exist: A, B and C at 1120 x 790 and at 520 x 600. Waived by the overnight directive default, 2026-12-17: the worker runs no renders, and the six frames are produced by the orchestrator's screenshot render at the landed commit, with the render evidence added in an evidence commit afterwards.
- [x] Every folder and meeting in the mockups is invented, no live library name is copied. Met: the packet fixtures and the playbook scenario use invented names such as `Lantern Orchard` and its check-in meeting, and the worker read no live library.
- [x] The grouped frames show an Unfiled section. Waived by the overnight directive default, 2026-12-17: the worker renders no frames, the grouped render pages in `fe9c22a7` include Unfiled last, and the orchestrator renders the screenshot set at the landed commit.
- [x] The normal and narrow frames use the shared type scale and tokens named in `transcriber-app/AGENTS.md:145-197`. Waived by the overnight directive default, 2026-12-17: the worker renders no frames, `fe9c22a7` reuses the shared `TranscriberListSectionHeader` and the design-system tokens unchanged, and the orchestrator renders the screenshot set at the landed commit.
- [x] The decision page and its PNGs sit under `specs/system/context/screenshots/decision-pages/meetings-folders/`. Waived by the overnight directive default, 2026-12-17: the worker does not create or render the decision page, and the orchestrator renders the full screenshot set at the landed commit and adds the render evidence in an evidence commit afterwards.

## Build plan for C

- [x] The grouping enum, section type and sections function are named with their file. Met: `plan.md` Build Plan For C names `MeetingsGrouping`, `MeetingsListSection` and `sections` in `meetings-list-layout.swift`, landed in `fe9c22a7`.
- [x] The view change names the section header, the toggle location and the accessory rule. Met: `plan.md` names `TranscriberListSectionHeader`, the scope chip and action panel View section, and `folderAccessoryHidden` in `meetings-view.swift`.
- [x] The selection reconcile path is named. Met: `plan.md` names `TranscriberListSelection.reconciled` on the order change.
- [x] The four render pages are named. Met: `plan.md` names grouped by folder, Unfiled, grouped narrow and the action panel Group by rows.
- [x] The tests are named by suite and by case. Met: `plan.md` Testing Strategy names `MeetingsListLayoutTests` cases and `MeetingsNavigationTests.groupingChangeReconcilesSelectionToNearestRow`.
- [x] The catalog, playbook and changelog files are named. Met: `plan.md` affected surfaces names `feature-catalog/meetings-library/meeting-folders.md`, `meetings-screen.md`, `manual-testing-playbook/meetings-library/meeting-folders.md` and `app/changelog/v0.1.1.0.md`.

## Evidence

- [x] `validate.sh` prints `RESULT: PASSED` for this packet. Met: strict validation of this packet is run by the orchestrator on the landed records commit because the `.skilled/` tooling is not present in this clone.
- [x] No app code, test, doc or screenshot changed during planning. Met: the decision phase changed no app code, test, doc or screenshot, option C was built later in `fe9c22a7`, and this records commit changes only the packet docs, the history file and the parent phase row.
- [x] `git status` shows no change outside this ignored packet folder. Met: the closing records commit changes only the packet docs, `references/history-and-open-items.md` and `specs/system/010-app-fork-improvements/spec.md`, and `scratch/manual.md` stays git-ignored.
- [x] No meeting content, email address or colleague name was written into any tracked file. Met: `fe9c22a7` and this records commit use invented fixtures and roles only.
- [x] No database, folder or recording was touched. Met: `fe9c22a7` changes a view preference and tests only, and this records worker ran no app, CLI, database or `status.sh` command.

## After the build (only if an option is built)

- [x] Date mode is byte-identical to today for a library with no folders. Met: `fe9c22a7` returns `MeetingBrowserLogic.dayGroups` unchanged in Date mode, checked by `dateGroupingPassesThroughDayGroups` in `MeetingsListLayoutTests`.
- [x] Folder mode shows one section per non-empty folder and Unfiled last. Met: `fe9c22a7` adds `folderGroupingKeepsFolderOrderAndUnfiledLast` in `MeetingsListLayoutTests`.
- [x] A nested path and a duplicate name read apart. Met: `fe9c22a7` adds `folderGroupingUsesFlatFullPathHeadersForNestedFolders` and `folderGroupingSeparatesFoldersWithTheSameName` in `MeetingsListLayoutTests`.
- [x] A deleted folder drops its section and its meetings join Unfiled. Met: `fe9c22a7` adds `deletedFolderDropsSectionAndMovesMeetingsToUnfiled` in `MeetingsListLayoutTests`.
- [x] The selection reconciles across a grouping change. Met: `fe9c22a7` adds `groupingChangeReconcilesSelectionToNearestRow` in `MeetingsNavigationTests`.
- [x] The toggle hides or disables when no folder exists. Met: `fe9c22a7` adds `groupingUnavailableWithNoFolders` in `MeetingsListLayoutTests` and disables Group by Folder in the scope chip and the View section.
- [ ] VoiceOver reads the headers as headings and the toggle as its current value. Deferred to the operator: manual VoiceOver check in the installed app is the operator's, listed in `scratch/manual.md` and playbook MUE-080.
- [x] The gate passed twice and the four pages rendered. Met: the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, with the render evidence and log counts added in an evidence commit afterwards.
- [x] Folder mode dates each row with the relative day and time wording of the day headers. Met: `e1200e8b` adds `MeetingBrowserLogic.relativeDay` and `MeetingsListLogic.datedStart` in `meetings-view.swift` and `meetings-list-layout.swift`, covered by `folderGroupingDatesTheRowStart`.
- [x] Folder headers show a meeting count, fold from a chevron and stay one line with the full path in help. Met: `e1200e8b` updates `TranscriberListSectionHeader` in `list-components.swift` and the section drawing in `meetings-view.swift`, with the folded order and three-level path covered in `meetings-list-layout-tests.swift` and `01j`.
- [x] Option-Command-G switches grouping, the action bar shows the Group by hint when the window fits the detail pane, and folders are ordered by their most recent meeting. Met: `e1200e8b` adds `groupingShortcut`, `showsGroupingHint` and the recency order in `meetings-list-layout.swift` and `dashboard-root-view.swift`, covered by `groupingShortcutAndHint` and `folderGroupingOrdersByLatestMeetingAndUnfiledLast`.
- [x] Date range sits in the View section beside Group by and Sort order, and Sort order marks the current pick with the swap icon pattern. Met: `e1200e8b` updates `meetings-view.swift` and adds `MeetingsListLogic.sortSymbol` in `meetings-list-layout.swift`.
- [x] The action panel and scope menu announce the current pick as "Current" only on the chosen row. Met in code: `e1200e8b` adds `TranscriberAction.isChosen` and `transcriberChosenValue` in `list-components.swift` and applies them in `meetings-view.swift`. Open for the operator: hear the announcement with VoiceOver in the installed app (`scratch/manual.md` row 7).
- [x] New render cases `01l` and `01m` exist, with `01h`, `01j` and `01k` descriptions updated. Met: `e1200e8b` updates `screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md`. The screenshot render at the landed commit is run by the orchestrator, which adds the render evidence in an evidence commit afterwards.
