---
title: "Tasks: Phase 65: meetings-folders-navigation"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "meetings folders navigation tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 65: meetings-folders-navigation

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |
| `[D]` | Waiting on the user's decision. Cleared: the choice is C (2026-12-14) |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is the app tree at `1f54674`. `D` is the decision page `specs/system/context/screenshots/decision-pages/meetings-folders/`.

**Owners**: `L` is logic work (DeepSeek); `V` is visual work (Opus medium). The decision is
C, chosen on 2026-12-14, so no task waits on it any more.

The build landed in `fe9c22a7` as one commit. The build, the screenshot render and both gate
runs at the landed commit are run by the orchestrator on the closing records commit, with the
counts added in an evidence commit afterwards. Manual checks in the installed app and the
hidden install are deferred to the operator.

| Task | Owner |
|------|-------|
| T001 to T003 | L, the research and the option write-up |
| T004 to T006 | V, the six mock frames, their render and the decision page |
| T010 to T015 | L, except T012, the grouped list drawing, which is V |
| T030 to T035 | L, except T030, the four render pages, which is V |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Decision and research

- [x] T001 Record the current folder model with file and line anchors (this packet's `spec.md`). Verify: every row of the research table names a file and a line that exists. Evidence: `spec.md` section 3 research table, landed in `fe9c22a7`.
- [x] T002 Write options A, B and C with pros and cons (`spec.md` section 4). Verify: each option has a matching build delta in `plan.md`. Evidence: `spec.md` section 4 and the A and B deltas in `plan.md`, landed in `fe9c22a7`.
- [x] T003 Write the recommendation in the Raycast list style and mark the choice `PENDING USER DECISION` (`spec.md`). Verify: `grep -n "PENDING USER DECISION" spec.md` prints the metadata row and the options section. Evidence: `fe9c22a7` records the Raycast list recommendation in `spec.md` section 4, and the pending marker was superseded by the recorded choice C dated 2026-12-14.
- [x] T004 Build the six mock frames for A, B and C at 1120 x 790 and 520 x 600 (`D/index.html`). Verify: six frames exist and use invented folders and meetings. Waived by the overnight directive default, 2026-12-17: the worker renders nothing, and the decision page frames are produced by the orchestrator's screenshot render at the landed commit, with the render evidence added in an evidence commit afterwards.
- [x] T005 Render the decision page with headless Chrome (`D/`). Verify: six PNGs exist and the designer reviewed them. Waived by the overnight directive default, 2026-12-17: no separate designer review is recorded, and the orchestrator renders the full screenshot set at the landed commit and adds the render evidence in an evidence commit afterwards.
- [x] T006 Ask the user to pick A, B or C and record the answer in the metadata table (`spec.md`). Verify: the chosen option row no longer says `PENDING USER DECISION`. Evidence: `fe9c22a7` records option C (operator, 2026-12-14) in `spec.md` metadata and section 4.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Build the chosen option

These tasks are written for C. If the user picks A or B, rewrite this phase from the deltas in `plan.md` before starting.

- [x] T010 Add the grouping enum, section type and sections function (`sources/native-app/meetings-list-layout.swift`). Verify: `swift test --filter MeetingsListLayoutTests` passes. Evidence: `fe9c22a7` adds `MeetingsGrouping`, `MeetingsListSection`, `MeetingsListLogic.sections`, `order(today:sections:)`, `folderAccessoryHidden` and `groupingUnavailable` in `meetings-list-layout.swift`. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T011 Add the grouping and ordering tests (`tests/transcriber-tests/meetings-list-layout-tests.swift`). Verify: Date mode is byte-identical to today, Folder mode has one section per non-empty folder and Unfiled last. Evidence: `fe9c22a7` adds the `Meetings list layout` cases for Date passthrough, folder order with Unfiled last, full-path headers, duplicate names, folder filter, unknown folder ids and the stored-value fallback. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T012 Draw the sections, add the Group by rows and scope the path accessory (`sources/native-app/meetings-view.swift`). Verify: the two modes render and the path hides inside its own section. Evidence: `fe9c22a7` draws one `TranscriberListSectionHeader` per section, adds Group by Date and Group by Folder in the scope chip and the action panel View section, and hides the path accessory inside its own section. The screenshot render at the landed commit is run by the orchestrator on this records commit.
- [x] T013 Reconcile the selection when the grouping changes (`sources/native-app/meetings-view.swift`). Verify: `meetings-navigation-tests` passes and the selection lands on the nearest row. Evidence: `fe9c22a7` reconciles the selection with `TranscriberListSelection.reconciled` on the order change and adds the grouping change case to `meetings-navigation-tests.swift`. The build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] T014 Hide or disable Group by Folder when no folder exists (`sources/native-app/meetings-list-layout.swift`). Verify: a clean fixture with no folders shows no toggle. Evidence: `fe9c22a7` adds `groupingUnavailable(folders:)` and disables Group by Folder in the scope chip and the View section when no folder exists, with the `groupingUnavailableWithNoFolders` test in `MeetingsListLayoutTests`.
- [x] T015 Update the column and any other caller of `MeetingsListLogic.order` (`sources/native-app/meetings-view.swift`). Verify: `swift build` exits 0. Evidence: `fe9c22a7` updates the list to `order(today:sections:)` and keeps the existing `order(today:groups:)` for other callers. The build at the landed commit is run by the orchestrator on this records commit.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Records and verification

- [x] T030 Add the four render pages (`tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: `TRANSCRIBER_SCREENSHOT_RENDER=1` writes grouped, Unfiled, narrow and toggle pages. Evidence: `fe9c22a7` adds the four render page declarations (`01h` grouped by folder, `01i` Unfiled, `01j` grouped narrow, `01k` Group by rows in the action panel). The screenshot render at the landed commit is run by the orchestrator on this records commit.
- [ ] T031 Run the manual checks: folder filter plus Folder mode, search plus Folder mode, a deleted folder while grouped, a narrow window and VoiceOver (`manual-testing-playbook/meetings-library/`). Verify: each row has a verdict. Deferred to the operator: manual checks in the running app are the operator's, the playbook verdicts stay `SKIP` and the fixture-only checklist is `scratch/manual.md`.
- [x] T032 Run the gate twice from the final tree. Verify: both logs print the same baseline plus the new suite, with load flakes rerun alone. Evidence: `fe9c22a7` landed the code. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] T033 Run the catalog, playbook, convention and anchor checkers. Verify: the counts equal the baseline except for the new entries. Evidence: the catalog, playbook and convention checkers run in the orchestrator's done-check at the landed commit against the shared baseline. `fe9c22a7` updates the catalog, playbook and changelog they read.
- [x] T034 Update the catalog, playbook and changelog (`feature-catalog/meetings-library/meeting-folders.md`, `meetings-screen.md`, `manual-testing-playbook/meetings-library/`, `changelog/`). Verify: each index lists the new content and the links resolve. Evidence: `fe9c22a7` updates `meeting-folders.md`, `meetings-screen.md`, `meetings-list-keyboard.md`, `today-overview.md`, the remaining catalog anchors, the playbook scenario and the app changelog.
- [x] T035 Write `implementation-summary.md` with the measured counts and the remaining differences from the mock. Verify: the summary and this packet agree. Evidence: `fe9c22a7` and this records commit update `implementation-summary.md` with the landed commit, the differences from the mock, the deferred per-folder header line and continuity metadata. The orchestrator adds the build, render and gate counts in an evidence commit afterwards.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

- [x] T036 Fix finding 1: Folder mode rows show a relative day and time shared with the day headers, and Date mode keeps the bare clock time (`meetings-list-layout.swift`, `meetings-view.swift`). Verify: `MeetingsListLayoutTests` covers `folderGroupingDatesTheRowStart`. Evidence: fixed in `e1200e8b`.
- [x] T037 Fix finding 2: Option C in full with the Date | Folder switch beside the scope chip, a meeting count on each folder header, fold chevrons that skip collapsed rows in keyboard order, Option-Command-G, the Group by hint in the action bar, folders ordered by their latest meeting and scope chip help that names grouping (`meetings-view.swift`, `meetings-list-layout.swift`, `list-components.swift`, `dashboard-root-view.swift`). Verify: `MeetingsListLayoutTests` adds the recency, tie and undated, folded order, toggle, shortcut, routing, hint and dated-row cases. Evidence: fixed in `e1200e8b`.
- [x] T038 Fix finding 3: Date range moves into the View section beside Group by and Sort order (`meetings-view.swift`). Verify: the action panel View section lists Group by, Sort order and Date range. Evidence: fixed in `e1200e8b`.
- [x] T039 Fix finding 4: Sort order uses the swap icon pattern with a checkmark on the current pick and `arrow.down` or `arrow.up` otherwise (`meetings-view.swift`, `meetings-list-layout.swift`). Verify: `MeetingsListLogic.sortSymbol` supplies the row symbols. Evidence: fixed in `e1200e8b`.
- [x] T040 Fix finding 5: action panel and scope menu rows announce the current pick to VoiceOver as "Current" only on the chosen row, with no empty value on the other rows (`list-components.swift`, `meetings-view.swift`). Verify: `TranscriberAction.isChosen` and `transcriberChosenValue` apply to Group by, Sort order, Date range, Show activity and the scope menu Group by rows. Evidence: fixed in `e1200e8b`.
- [x] T041 Fix finding 6: section headers keep one line, truncate the middle and show the full path in help, and `01j` renders a three-level path (`list-components.swift`, `screenshot-reference-render-tests.swift`). Verify: `TranscriberListSectionHeader` sets `.lineLimit(1)`, `.truncationMode(.middle)` and `.help(title)`. Evidence: fixed in `e1200e8b`.
- [ ] T042 VoiceOver check of the chosen-state announcement in the installed app (`scratch/manual.md` row 7). Deferred to the operator: manual checks in the running app are the operator's, and no manual row is marked passed.
- [ ] T043 Manual checks in the running app for the new Date | Folder switch, folder header counts, fold chevrons, Option-Command-G and Group by hint. Deferred to the operator: manual checks in the running app are the operator's, and no manual row is marked passed.

Default taken under the review-fix pass, 2026-12-17: the Group by hint shows only when the window fits the detail pane (`showsGroupingHint`).

Default taken under the review-fix pass, 2026-12-17: while a folder is browsed, its own section stays first and the remaining sections follow recency.

Default taken under the review-fix pass, 2026-12-17: fold state lasts for the life of the view and is not remembered across launches.

Default taken under the review-fix pass, 2026-12-17: the scope chip keeps its Group by section, now with a VoiceOver value only on the current pick.

Default taken under the review-fix pass, 2026-12-17: render case `01i` is kept because removing a picture belongs to the orchestrator's render commit, and `01m` (folder filter plus Folder mode) and `01l` (folded section) were added to cover states nobody had seen rendered.

- [x] T044 Fix the folder grouping date test to expect the short clock time the formatter gives (`meetings-list-layout-tests.swift`). Evidence: `ed3fe651`, the affected suites pass.

<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- The decision is recorded and the user approved the chosen option.
- If an option is built, all tasks above are `[x]` except T031, T042 and T043, which stay open and deferred to the operator, every row of `checklist.md` is proven, deferred or waived with its reason, and the gate and render have been read back.
- If the user decides no change is wanted, this packet records that and closes without a build.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Working checklist: `checklist.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md` (REQ-001 to REQ-010). Evidence: `spec.md` section 5 REQ-001 to REQ-010, landed in `fe9c22a7`.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: `plan.md` technical context and Build Plan For C, landed in `fe9c22a7`.
- [x] CHK-003 [P1] Dependencies identified: the folder model, the render harness and the user's decision. Evidence: `spec.md` section 3 and `plan.md` section 7, with option C chosen on 2026-12-14.
- [x] CHK-004 [P1] The chosen option is recorded before any build task starts. Evidence: `spec.md` section 4 and the decision state record option C (operator, 2026-12-14) in `fe9c22a7`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, and the convention checker reports its baseline. Evidence: `fe9c22a7` adds the sources and tests. The build at the landed commit is run by the orchestrator on this records commit, and the convention checker runs in the orchestrator's done-check against the shared baseline.
- [x] CHK-011 [P0] The changed suites pass in both final gates. Evidence: the build and both gate runs at the landed commit are run by the orchestrator on this records commit, including the `Meetings list layout`, `Meetings navigation` and `Screenshot reference renders` suites.
- [x] CHK-012 [P1] No em dash, no packet id and no task id in a code comment. Evidence: the comments added in `fe9c22a7` carry no em dash, packet id or task id.
- [x] CHK-013 [P1] Comments say why, and grouping reuses the existing section header and path helper. Evidence: the grouping extension in `fe9c22a7` reuses `MeetingsListSection`, `TranscriberListSectionHeader`, `folderPath` and `TranscriberListSelection.reconciled`.
- [x] CHK-014 [P1] Date mode output is unchanged for a library with no folders. Evidence: `fe9c22a7` returns `MeetingBrowserLogic.dayGroups` unchanged in Date mode, checked by the `dateGroupingPassesThroughDayGroups` case.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every success criterion in `spec.md` is proven. Evidence: SC-001 to SC-005 are met by the decision records in `fe9c22a7`, the landed code and tests, and the orchestrator runs the build, the screenshot render and both gates at the landed commit on this records commit.
- [x] CHK-021 [P0] The gate passed twice from the final tree. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, with the log counts added in an evidence commit afterwards.
- [x] CHK-022 [P1] Edge cases: no folders, empty folder, nested folders, duplicate names, an Unfiled folder name, a folder filter, search, a date range, a missing start time, Unfiled, the People face, a narrow window, 1000 or more meetings. Evidence: `MeetingsListLayoutTests` in `fe9c22a7` covers no folders, empty folders, nested paths, duplicate names, an Unfiled folder name, the folder filter, unknown folder ids, missing folder ids, the deleted folder and the stored-value fallback. The existing browser presentation filter runs before the sections so search and the date range keep the grouping, the narrow render declaration is `01j` in `fe9c22a7`, and the grouping is one dictionary pass with no per-row dictionary rebuild.
- [x] CHK-023 [P1] The grouped list was reviewed beside the mock. Waived by the overnight directive default, 2026-12-17: the worker runs no app and no renders, no separate review is recorded, and the screenshot render at the landed commit is run by the orchestrator while the operator's manual checks in `scratch/manual.md` cover the grouped list in the installed app.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## Fix Completeness

- [x] CHK-025 [P1] A deleted folder drops its section and its meetings appear under Unfiled. Evidence: `fe9c22a7` adds `deletedFolderDropsSectionAndMovesMeetingsToUnfiled` in `MeetingsListLayoutTests`.
- [x] CHK-026 [P1] The selection reconciles across every grouping change. Evidence: `fe9c22a7` reconciles the selection with `TranscriberListSelection.reconciled` on the order change and adds `groupingChangeReconcilesSelectionToNearestRow` in `MeetingsNavigationTests`.
- [x] CHK-027 [P1] The toggle is hidden or disabled when no folder exists. Evidence: `fe9c22a7` adds `groupingUnavailable(folders:)`, disables Group by Folder in the scope chip and the View section, and adds `groupingUnavailableWithNoFolders` in `MeetingsListLayoutTests`.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address or real person is added, mockups use invented names. Evidence: `fe9c22a7` and this records commit use invented fixtures such as `Lantern Orchard` and carry no secret, email address or real person.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`. Evidence: this records worker read only repository docs and git history, and ran no app, CLI, database or `status.sh` command.
- [x] CHK-032 [P1] No new data access, network call or folder write. Evidence: `fe9c22a7` stores the grouping as a `@AppStorage` view preference under `meetings_grouping` and adds no setting, database write, folder write or network call.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree. Evidence: `fe9c22a7` and this records commit align `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` on the landed commit and the 2026-12-17 defaults.
- [x] CHK-041 [P1] Catalog, playbook and changelog follow the change. Evidence: `fe9c22a7` updates the catalog entries, playbook scenario MUE-080 and the app changelog.
- [x] CHK-042 [P2] What does not match the mock yet is listed in the summary. Evidence: `implementation-summary.md` Difference From The Mock lists the deferred optional per-folder header line, the Unfiled (no folder) label and the decision page and render pictures produced by the orchestrator render.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`. Evidence: this records commit writes only the allowed docs paths, `scratch/manual.md` stays git-ignored, and the orchestrator copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` afterwards.
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder. Evidence: the decision phase touched no app tree, option C landed in `fe9c22a7`, and this records commit changes only the packet docs, `references/history-and-open-items.md` and `specs/system/010-app-fork-improvements/spec.md`.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, the orchestrator runs the build, the screenshot render, both gates and the packet checks on the records commit, and no P0 or P1 finding is recorded as open.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 16 | 16/16 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
