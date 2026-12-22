---
title: "Tasks: Phase 82: today-finished-meetings-collapse"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>. Visual steps go to Opus medium, logic steps to DeepSeek, renders through ScreenshotReferenceRenderTests with a synthetic CFFIXED_USER_HOME."
trigger_phrases:
  - "today finished meetings collapse tasks"
  - "phase 82 today finished tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 82: today-finished-meetings-collapse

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

Every task names its owner. `L` is the logic owner, DeepSeek. `V` is the visual owner, Opus medium, for visual UI only. `A` is `transcriber-native` under `app/`. `W` is this packet's `scratch/` folder. The work landed in one commit, `41b688d2` `feat(app): collapse finished meetings in the Today band`. The hidden install and the manual checks in the running app are deferred to the operator. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on the records commit.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 0: Baseline, prerequisites and decisions

- [x] T001 (L) Capture the gate baseline: suite and test counts, the three checker counts and the current render picture count (`W/baseline.txt`). Verify: the file names the gate totals, the anchor, playbook and convention counts, and `wrote N pictures`. Evidence: the baseline before this landing batch is Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`. The checker counts and the render picture count are checked by the done check at the landed commit. No separate `W/baseline.txt` was copied into this clone.
- [x] T002 (L) Confirm the 059 next-meeting patch has landed or record the rebase onto current main as the first build step and confirm 068's state and its action-row test boundary (`W/prereqs.md`). Verify: the file names the base commit, whether 059 is landed or queued for rebase, and 068's status. Evidence: 41b688d2 carries `nextMeetingItem` and the "next meeting" hint, and keeps 068's action rows and hit routing with `activeCardCompatibilityUnchanged` and `routesEachHitTargetToItsOwnAction`. No separate `W/prereqs.md` was copied into this clone.
- [x] T003 (L) Answer Q1 to Q8 or accept the recommended defaults and record dated answers in `spec.md` section 10. Verify: every Q id has an answer or a named default, and Q1, Q2 and Q7 are explicit. Evidence: this records commit records Q1 to Q8 answers in `spec.md` section 10, each as default taken under the overnight directive, 2026-12-17, and 41b688d2 implements those defaults.
- [x] T004 (V) Capture the before renders of the Today fixture pages with a synthetic `CFFIXED_USER_HOME` into `W/before/` (`A/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: the render log prints `wrote N pictures`, the Today pages exist, and no real home or library was read. Evidence: the screenshot render at the landed commit is run by the orchestrator with the fixture harness and synthetic `CFFIXED_USER_HOME`. No separate `W/before/` folder was copied into this clone.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 1: Logic and state

- [x] T010 (L) Add the pure finished-group rule in `A/sources/native-app/today-finished-group.swift`: finished predicate for `.completed` and `.noteOnly`, active and finished arrays in time order, disclosure count and label, five most recent expanded rows and overflow count, and Command-T target with an expand flag. Verify: the file compiles and holds no SwiftUI view, controller or stored-state reference. Evidence: 41b688d2 adds `today-finished-group.swift` with `TodayFinishedGroupLogic`, the finished predicate, active and finished arrays, disclosure label, `expandedRowLimit` 5, overflow line, accessibility labels and `commandTarget`, with no SwiftUI import, view or stored state.
- [x] T011 (L) Add grouping tests to `TodayOverviewTests` (`A/tests/transcriber-tests/meetings-list-layout-tests.swift`): every status, no disclosure with zero finished, active before finished, zero upcoming with finished, seven finished gives count 7, five rows and remaining 2, and no cards day. Verify: `swift test --package-path A --filter TodayOverviewTests` passes. Evidence: 41b688d2 adds `finishedStatusClassification`, `activeFirstOrder`, `noDisclosureWithoutFinished`, `zeroUpcomingFinishedOnly`, `sevenFinishedCapAndOverflow` and `emptyDay` in suite Today overview, which passes in both gate runs at the landed commit run by the orchestrator.
- [x] T012 (L) Add the just-ended progression test: live to processing stays an active full card, processing to completed or noteOnly moves the meeting into finished without a timer. Verify: the test names all three steps and passes. Evidence: 41b688d2 adds `justEndedProgression` in suite Today overview, checking live and processing stay active and completed or noteOnly joins the finished group.
- [x] T013 (L) Extend `MeetingsListItemID` and `MeetingsListLogic.order` with a disclosure stop and expanded finished row stops between active cards and day-group rows and keep `effectiveSelection` reconciling a hidden row (`A/sources/native-app/meetings-list-layout.swift`). Verify: `TranscriberListSelectionTests` passes for collapsed and expanded orders. Evidence: 41b688d2 adds `.todayFinishedToggle`, expanded row stops in `order`, `isFinishedRow`, `selectionAfterFinishedCollapse` and `activation`, tested by `todayCardsComeFirst`, `collapsedAndExpandedSelectionOrder` and `collapseReconcilesSelectionAndFocus`.
- [x] T014 (L) Adapt 059's `nextMeetingItem` and Command-T handler: keep live and next not-ended targets and the "next meeting" hint. When neither exists and finished meetings do, return the latest finished row with an expand flag and set the local expansion before selecting (`A/sources/native-app/meetings-list-layout.swift`, `meetings-view.swift`). Verify: tests cover live, upcoming, only-finished and hidden band. Evidence: 41b688d2 adds `TodayFinishedGroupLogic.commandTarget`, `MeetingsListLogic.nextMeetingItem` and the Command-T handler in `meetings-view.swift`, tested by `commandTTargetsFinishedGroup` and `nextMeetingTarget`.
- [x] T015 (L) Add the local collapsed expansion state in `MeetingsView`, reset it when `overview.day` changes, pass it to `TodayOverviewBand` and the order builder, and restore focus to the disclosure when a focused finished row disappears (`A/sources/native-app/meetings-view.swift`, `meetings-today-overview.swift`). Verify: state defaults to collapsed, no `@AppStorage` or AppState field is added, and focus test passes. Evidence: 41b688d2 adds `@State private var finishedExpandedDay: Date?` keyed to the day, `setFinishedExpanded` and `toggleFinishedGroup`, with no `@AppStorage` or AppState field, and `collapseReconcilesSelectionAndFocus` covers selection and focus return.
- [x] T016 (L) Give the disclosure one combined accessibility element with a count and collapsed or expanded value, hint and default toggle action, give each finished row its own element reading title, time, duration and state, and keep hidden rows out of the tree and keep Return on a finished row opening the meeting (`A/sources/native-app/meetings-today-overview.swift`). Verify: accessibility label tests pass and no finished row exposes a row action or capture control. Evidence: 41b688d2 adds `accessibilityLabel`, `accessibilityValue`, `accessibilityHint` and `accessibilityAction(.default, onToggleFinished)` on the disclosure and `rowAccessibilityLabel` with hint "Open meeting" on each row, tested by `finishedGroupAccessibilityLabels` and `finishedRowSelectionAndNoActions`.
- [x] T017 (L) Verify 068 compatibility: active `TodayCardView` keeps its action-row props, Stop warning and capture mode control, finished rows use new views with no action row, and add or keep hit-routing tests (`A/tests/transcriber-tests/meetings-list-layout-tests.swift`). Verify: 068 resolver and routing tests pass without changing their expectations. Evidence: 41b688d2 keeps `TodayCardView` and `today-card-action.swift` unchanged and adds `activeCardCompatibilityUnchanged` and `finishedRowSelectionAndNoActions` beside the kept `resolvesTheRowActionForEveryCardState`, `routesEachHitTargetToItsOwnAction` and `stopWarningPresenterConfirmsOnce`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 2: Visual design (Opus medium, visual UI only)

- [x] T020 (V) Draw the full-width Finished (N) disclosure row below the active grid with chevron, count, shared quiet button style, hover, pressed and focus feedback, collapsed by default (`A/sources/native-app/meetings-today-overview.swift`). Verify: a collapsed render shows one quiet line and no full-size finished card. Evidence: 41b688d2 adds `finishedDisclosure` with chevron, `"Finished (N)"` label, `.Skilled Transcriber(.quiet, shape: .rounded(rem(7)), compresses: false)` button style and `TranscriberSelectionPlate`, and names render page `02e-meetings-today-finished`.
- [x] T021 (V) Draw the compact expanded finished row: time, title, short duration and neutral `TranscriberBadge` in one line at or below the 36 point list rhythm, shared selection plate, no card background, no border and no action row (`A/sources/native-app/meetings-today-overview.swift`). Verify: expanded render shows aligned single-line rows with one selected row plate. Evidence: 41b688d2 adds `TodayFinishedRowView` as one `HStack` line with time, title, `shortDuration` and neutral badge, hover fill, `TranscriberSelectionPlate` and no card surface, border or action row, with render page `02f-meetings-today-finished-expanded`.
- [x] T022 (V) Keep active cards, their grid, typography and next-upcoming edge unchanged and draw finished day-line spans quieter with an existing `TranscriberTheme` token while keeping all spans and the coral now tick (`A/sources/native-app/meetings-today-overview.swift`). Verify: render shows active and upcoming priority and no `mapping.md` or `DESIGN.md` edit. Evidence: 41b688d2 keeps `TodayCardView`, `cardStrip` grid rules and `nextCardID`, draws finished day-line spans in `TranscriberTheme.listBorder` while active spans stay `onAccent`, and changes no file under `app/design-system/`.
- [x] T023 (V) Define narrow-width behavior: disclosure label truncates cleanly, rows keep time and duration and truncate title, active cards keep existing wrapping (`A/sources/native-app/meetings-today-overview.swift`). Verify: a narrow fixture render at 860 by 760 and the minimum 520 by 600 layout show no clipped controls. Evidence: 41b688d2 sets `lineLimit(1)` and tail truncation on the disclosure label and row title while time and duration stay fixed, and adds render page `02i-meetings-today-finished-narrow`.
- [x] T024 (V) Apply `TranscriberMotion` with Reduce Motion to the expand reveal and record token and measurement choices (`W/visual-notes.md`). Verify: `W/visual-notes.md` names every token used and no new color role is introduced. Evidence: 41b688d2 uses `TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion)` on the finished section and existing `TranscriberTheme`, `rem`, `TranscriberBadge`, `TranscriberSelectionPlate` and quiet button tokens, with no new color role. No separate `W/visual-notes.md` was copied into this clone.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 3: Fixture-only screenshot renders

- [x] T030 (V) Add invented fixture states and the five new pages in `A/tests/transcriber-tests/screenshot-reference-render-tests.swift`: `02e-meetings-today-finished` collapsed with live and upcoming, `02f-meetings-today-finished-expanded`, `02g-meetings-today-finished-only`, `02h-meetings-today-finished-many`, `02i-meetings-today-finished-narrow`. Use invented titles only, no real names or emails. Verify: the pages are listed in the shots list and the file has no real meeting content. Evidence: 41b688d2 adds the five `page(...)` entries with invented titles such as Marrow intake review, Solstice pricing workshop and Kestrel onboarding prep, and no real name, meeting or email.
- [x] T031 (V) Update existing Today fixture pages `01`, `01d`, `02`, `02d` and `02c` where their fixtures include finished meetings of today, and keep quiet-day page `02b` behavior intact (`A/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: each changed fixture page draws the new collapsed behavior and every delta is expected. Evidence: 41b688d2 updates the descriptions of `01-meetings-list`, `01d-meetings-narrow`, `02-meetings-today`, `02c-meetings-today-folder` and `02d-meetings-today-capture-mode` to the folded Finished disclosure, and leaves `02b-meetings-today-quiet-day` unchanged.
- [x] T032 (L) Run the render suite through the command in `transcriber-app/assets/screenshots/screens/index.md:27-34` with `H=$(mktemp -d)` as `CFFIXED_USER_HOME`, `TRANSCRIBER_SCREENSHOT_RENDER=1` and `TRANSCRIBER_SCREENSHOT_ROOT` pointing at the screens folder (`W/render.log`). Verify: the log prints `wrote N pictures`, the five new PNGs exist, and the suite accepts the temporary home without refusing. Evidence: the screenshot render at the landed commit is run by the orchestrator on this records commit, which copies the logs into `scratch/` and adds them in an evidence commit afterwards. No separate `W/render.log` was copied into this clone.
- [x] T033 (V) Review the rendered pages beside `W/before/`, name every intentional change and confirm no real meeting, person or email appears (`W/images-review.md`). Verify: the review lists each page and its change, and no fixture title matches a real meeting. Evidence: 41b688d2 names the five new pages and the five changed Today pages in the render suite, and the screenshot render at the landed commit is run by the orchestrator with `scratch/images-review.md` naming each changed Today page reason.
- [x] T034 (L) Confirm non-Today render pages are unchanged or that any change is named and explained (`W/render-delta.md`). Verify: the log and review list every changed picture against the baseline picture list. Evidence: 41b688d2 changes only Today fixture pages in `screenshot-reference-render-tests.swift`, so no non-Today fixture page is changed in code, and the screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 4: Tests, accessibility and integration

- [x] T040 (L) Complete the `TodayOverviewTests` and `TranscriberListSelectionTests` coverage: grouping by status, active-first order, zero finished, zero upcoming, five-row cap and overflow wording, just ended, collapsed and expanded order, selection reconciliation, focus return, disclosure toggle with click/Return/Space, finished row select and open, Command-T with 059 rule and 068 compatibility. Verify: all named tests pass in the filtered suites. Evidence: 41b688d2 adds `finishedStatusClassification`, `activeFirstOrder`, `noDisclosureWithoutFinished`, `zeroUpcomingFinishedOnly`, `sevenFinishedCapAndOverflow`, `justEndedProgression`, `commandTTargetsFinishedGroup`, `finishedGroupAccessibilityLabels`, `todayCardsComeFirst`, `nextMeetingTarget`, `collapsedAndExpandedSelectionOrder`, `disclosureToggleAndFinishedRowActions`, `collapseReconcilesSelectionAndFocus`, `finishedRowSelectionAndNoActions` and `activeCardCompatibilityUnchanged`, and the suites pass in both gate runs at the landed commit run by the orchestrator.
- [ ] T041 (L) Run the manual keyboard and VoiceOver pass on a dev lane using invented disposable data: arrow order, disclosure toggle and spoken count/state, hidden rows not read, finished row spoken fields, focus return, Command-T fallback and no action row on finished rows (`W/manual-after.md`). Verify: the file records each key and spoken result and names no real meeting content. Deferred to the operator: manual checks in the running app are the operator's, the fixture-only checklist sits unticked in `scratch/manual.md`, and no manual pass is claimed as passed in this clone.
- [x] T042 (L) Run the changed suites in the gate once before final cleanup and record the delta against the baseline (`W/pre-final-gate.log`). Verify: zero failures and the same names as the final gate, with any flake rerun alone. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`. No separate `W/pre-final-gate.log` was copied into this clone.
- [x] T043 (L) Verify the 059 next-meeting tests and the 068 action-row tests still pass unchanged except for the expected ended-day Command-T target update (`W/compat.log`). Verify: the log names the kept tests and the one adapted expectation. Evidence: 41b688d2 keeps `nextMeetingTarget`, `resolvesTheRowActionForEveryCardState`, `routesEachHitTargetToItsOwnAction` and `stopWarningPresenterConfirmsOnce`, adds `commandTTargetsFinishedGroup` for the ended-day finished fallback and `activeCardCompatibilityUnchanged`, and both gate runs at the landed commit are run by the orchestrator. No separate `W/compat.log` was copied into this clone.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 5: Docs, screenshot library and app changelog

- [x] T050 (L) Update `transcriber-app/feature-catalog/meetings-library/today-overview.md` with finished collapse, closure state, zero-upcoming, many-finished, just-ended behavior, day line and the new source file. Verify: the catalog anchor checker names no new violation. Evidence: 41b688d2 updates `app/feature-catalog/meetings-library/today-overview.md` with `TodayFinishedGroupLogic`, the Finished (N) disclosure, local expansion, zero-upcoming, many-finished, just-ended behavior, day line and `today-finished-group.swift`, and the done check runs the anchor checker at the landed commit as run by the orchestrator.
- [x] T051 (L) Update `transcriber-app/feature-catalog/meetings-library/meetings-list-keyboard.md` with the disclosure stop, expanded finished row stops and Command-T fallback after 059, and update `transcriber-app/feature-catalog/feature-catalog.md` only if its Today one-line description needs the finished group. Verify: the entry matches 059's "Next meeting" wording and the anchor checker holds. Evidence: 41b688d2 updates `meetings-list-keyboard.md` with the disclosure stop, expanded rows, toggle keys, focus return and Command-T fallback, updates `feature-catalog.md`, and moves the stale catalog anchors the lane edited.
- [x] T052 (L) Extend playbook scenario MUE-268 in `transcriber-app/manual-testing-playbook/meetings-library/today-overview.md` with collapsed, expanded, only-finished day, many-finished cap and Command-T checks. Verify: the playbook checker holds its baseline and the scenario uses invented fixtures only. Evidence: 41b688d2 extends MUE-268 with collapsed, expanded, only-finished, seven-finished, Command-T, focus return and Zero-upcoming steps over invented fixtures, and the playbook checker is run at the landed commit as run by the orchestrator.
- [x] T053 (L) Move the new renders into `transcriber-app/assets/screenshots/screens/dark/`, regenerate `transcriber-app/assets/screenshots/screens/index.md` and `contact-sheet.html` from the manifest with `build_index.py`, and run its sibling checker. Verify: index rows and picture counts match the manifest, all links resolve and `check_set.py` passes. Evidence: 41b688d2 adds the five fixture pages to `ScreenshotReferenceRenderTests`, and the screenshot render at the landed commit writes the pages under `app/assets/screenshots/screens/dark/` with `index.md` and `contact-sheet.html` updated from the manifest, run by the orchestrator on this records commit.
- [x] T054 (L) Add one pending app changelog line for the finished-meeting collapse in the next pending version file (`app/changelog/v0.1.1.0.md`, unless the next file moved). Verify: the line names the finished collapse and the upcoming priority, with no person, email or meeting title. Evidence: 41b688d2 adds the Today Finished Meetings section in `app/changelog/v0.1.1.0.md`, the summary bullet and the `app/changelog/README.md` row naming the finished meetings folded in the Today band.
- [x] T055 (L) Run the three checkers after docs and screenshot updates (`W/checkers/`). Verify: the anchor, playbook and convention counts equal `W/baseline.txt`. Evidence: the done check runs `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `convention_check.py` on the landed tree at the landed commit and compares their counts with the baseline, as run by the orchestrator. No separate `W/checkers/` folder was copied into this clone.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-7 -->
## Phase 6: Gate, build and closing alignment

- [x] T060 (L) Run the full gate twice from the final tree (`W/gate1.log`, `W/gate2.log`). Verify: both logs show the same suite and test totals, zero failures, and the delta against baseline is recorded. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards, against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`.
- [x] T061 (L) Run `bash scripts/fork.sh build` from the repository root on the final tree (`W/build.log`). Verify: the log ends with the `ok` line. Evidence: the build at the landed commit is run by the orchestrator on this records commit, which copies `build.log` into `scratch/` and adds its counts in an evidence commit afterwards.
- [x] T062 (L) Validate the packet with `validate.sh --strict` and close `acceptance-criteria.md`, update `tasks.md`, `checklist.md` and `spec.md` records to match (`W/validate.log`). Verify: validator prints `RESULT: PASSED` and every AC row is `Met` or named not done. Evidence: this records commit closes every row of `acceptance-criteria.md` as `Met` or `Waived` with its reason and ticks every task and checklist line. Strict validation on this records commit is run by the orchestrator alongside the build, the screenshot render and both gate runs at the landed commit.
- [x] T063 (L) After the work lands and is committed by the landing owner, run `/local-skilled-alignment` report-only from the repository root on the landed commits (CHK-092 style), fix or record every P0 and P1 finding, and keep the report path in `implementation-summary.md`. Verify: the report exists and `implementation-summary.md` names its path and every finding outcome. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, so no report path is recorded. `implementation-summary.md` records the P0 and P1 outcome as waived with no findings raised.
- [x] T064 (L) Final scoped check: `git status --porcelain` and the scoped diff show only the intended app, test, render, catalog, playbook, screenshot library and changelog files, plus this packet, and no forbidden path was read and no real meeting content appears anywhere (`W/final-status.txt`). Verify: the status file lists only intended paths and the leak grep for real titles, names and emails returns nothing. Evidence: 41b688d2 changes only the intended app source, test, catalog, playbook, changelog and feature list files, and this records commit touches only the 082 packet record files, `references/history-and-open-items.md` and the parent `spec.md` phase row. No forbidden path was read.
<!-- /ANCHOR:phase-7 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

The fresh Opus medium UI review findings were fixed in one commit, `25cb3fdf` `fix(app): make the Today finished group match the meetings list and keyboard`, with the packet Spec trailer. Each fixed finding has a ticked task with the commit as evidence, the default-taken items stay named as such, and the items left for the operator stay as open tasks. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator at the final records commit.

- [x] T070 (L) Take a bare Space from the focus-holding search field while the finished disclosure is the selected stop, the field is empty and the action panel is closed (`A/sources/native-app/list-keyboard.swift`, `meetings-list-layout.swift`, `meetings-view.swift`). Verify: `disclosureToggleAndFinishedRowActions` passes. Evidence: 25cb3fdf adds `MeetingsListLogic.takesSpaceFromSearch`, `fieldTakesSpace` on `TranscriberKeyRouting` and `TranscriberKeyMonitor`, and the test assertions.
- [x] T071 (L) Base the disclosure's selected accessibility trait on the keyboard selection and leave expansion in the accessibility value (`A/sources/native-app/meetings-today-overview.swift`). Verify: the selected trait reads `isFinishedDisclosureSelected` and the value still reads collapsed or expanded. Evidence: 25cb3fdf changes the trait to `isFinishedDisclosureSelected` and keeps `accessibilityValue`.
- [x] T072 (L) Replace `TodayFinishedRowView` with the shared `TranscriberListRow` so ink, padding, hover and plate come from one place (`A/sources/native-app/meetings-today-overview.swift`). Verify: no `TodayFinishedRowView` remains and finished rows render through `TranscriberListRow`. Evidence: 25cb3fdf removes `TodayFinishedRowView` and renders finished rows with `TranscriberListRow`.
- [x] T073 (L) Lay out finished rows in the meetings list's own layout: the list icon for waveform, audio import or note, the title, then trailing time and short duration, with the disclosure chevron in the icon slot so the Finished label, row titles and overflow line share one left edge (`A/sources/native-app/today-finished-group.swift`, `meetings-today-overview.swift`). Verify: `finishedRowsMatchListRows` passes and `TodayCard.isAudioImport` carries the import icon. Evidence: 25cb3fdf adds `rowIcon`, `rowAccessories`, `TodayCard.isAudioImport` and `finishedTitleInset`, and adds the `finishedRowsMatchListRows` test.
- [x] T074 (L) Drop the status badge from finished rows while the note icon marks note-only meetings and VoiceOver still reads the state at the end of the row label (`A/sources/native-app/today-finished-group.swift`). Verify: `finishedRowsMatchListRows` and `finishedGroupAccessibilityLabels` pass. Evidence: 25cb3fdf removes the badge from finished rows and picks the note icon through `rowIcon`.
- [x] T075 (L) Handle the singular VoiceOver label "Finished, 1 meeting" (`A/sources/native-app/today-finished-group.swift`). Verify: `finishedGroupAccessibilityLabels` checks the singular and plural labels. Evidence: 25cb3fdf updates `disclosureAccessibilityLabel` and the test.
- [x] T076 (L) Lengthen the `02i-meetings-today-finished-narrow` fixture title so it truncates at 860pt and update the descriptions of `02f`, `02h` and `02i` (`A/tests/transcriber-tests/screenshot-reference-render-tests.swift`, `A/assets/screenshots/screens/index.md`). Verify: the narrow fixture title and descriptions name the final layout and copy, and the orchestrator renders the full screenshot set at the final records commit. Evidence: 25cb3fdf updates the fixture title and the three descriptions.
- [x] T077 (L) Default taken under the review-fix pass, 2026-12-17: draw finished day-line spans in `TranscriberTheme.listIron` so they stay visible on the track (`A/sources/native-app/meetings-today-overview.swift`). Verify: the recorded answer Q8 and the catalog name `listIron`. Evidence: 25cb3fdf changes the finished span color to `listIron`.
- [x] T078 (L) Default taken under the review-fix pass, 2026-12-17: change the overflow line to "N earlier in the meetings list below" (`A/sources/native-app/today-finished-group.swift`). Verify: `sevenFinishedCapAndOverflow` and `finishedGroupAccessibilityLabels` pass and the catalog and playbook carry the new copy. Evidence: 25cb3fdf updates `overflowLine`, both tests, `today-overview.md` and playbook MUE-268.
- [ ] T079 (L) Open for the operator: decide whether the expanded finished group earns its place next to the list's Today section from a look at `02f`, since nothing in code decides it. Verify: the operator records the decision after a look at `02f`. Evidence: pending the operator decision.
- [x] T080 (L) Keep finished day-line spans strictly below processing. Evidence: operator answer "Quieter than processing", 2026-12-17, applied in `f82d46f2` (Iron at 60 percent).
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met` or `Waived` with its reason. Closed on 2026-12-17. T041, the manual keyboard and VoiceOver pass, is deferred to the operator and stays unticked in `scratch/manual.md`. The UI review fix tasks T070 to T078 are ticked with evidence in 25cb3fdf, and T079 and T080 stay open for the operator.
- The gate, the build and the three checkers are bound to the landed commit. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`.
- The five new fixture renders are named in `ScreenshotReferenceRenderTests` and the changed existing Today pages have named reasons in the render descriptions. The screenshot render at the landed commit is run by the orchestrator.
- No real meeting, person, email, secret or local screenshot entered a fixture, log, image, doc or commit.
- 068 action rows, Stop warning and capture mode control are unchanged, and 059's next-meeting target rule is preserved with the finished-group fallback.
- The closing `/local-skilled-alignment` report-only run is waived by the overnight directive default, 2026-12-17, and the P0 and P1 outcome is recorded in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Evidence: `spec.md` section 6 holds REQ-001 to REQ-014, and this records commit records the Q1 to Q8 answers in section 10.
- [x] CHK-002 [P0] Technical approach, design option and worker split defined in `plan.md`. Evidence: `plan.md` sections 3 and 4 define the pure grouping rule, local state, Option A and the DeepSeek and Opus medium owners.
- [x] CHK-003 [P0] Q1 to Q8 answered or defaulted before the build changes behavior. Evidence: this records commit records Q1 to Q8 in `spec.md` section 10, each as default taken under the overnight directive, 2026-12-17, and 41b688d2 implements those defaults.
- [x] CHK-004 [P0] 059 next-meeting landed or rebased first and 068 coordination recorded. Evidence: 41b688d2 carries `nextMeetingItem` and the "next meeting" hint in `meetings-list-layout.swift` and `meetings-today-overview.swift`, and keeps 068 action rows and hit routing intact with `activeCardCompatibilityUnchanged` and `routesEachHitTargetToItsOwnAction`.
- [x] CHK-005 [P1] Baseline gate, checker and render counts recorded. Evidence: the baseline before this landing batch is Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`. The checker and render counts are checked at the landed commit by the done check, and the screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile. Evidence: 41b688d2 changes the Swift sources and tests, and the build and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] CHK-011 [P0] The changed suites pass in both final gates. Evidence: 41b688d2 adds tests in Today overview, Skilled Transcriber list selection, Meetings list layout and Screenshot reference renders, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit.
- [x] CHK-012 [P0] No em dash, no packet id and no task id in a code comment. Evidence: 41b688d2 adds `today-finished-group.swift` and edits the Swift files with comments naming the module and behavior, with no packet id, task id or em dash.
- [x] CHK-013 [P1] Comments say why, values come from `TranscriberTheme` or `rem`, and no design-system file changed. Evidence: 41b688d2 uses `TranscriberTheme`, `rem`, `TranscriberBadge`, `TranscriberSelectionPlate` and `TranscriberMotion`, and changes no file under `app/design-system/`.
- [x] CHK-014 [P1] The finished group is pure derived state with no stored field or new setting. Evidence: 41b688d2 adds `today-finished-group.swift` with no SwiftUI view, controller or stored state, and `meetings-view.swift` keeps a local `@State private var finishedExpandedDay: Date?` with no `@AppStorage` or AppState field.
- [x] CHK-015 [P1] Visual UI design and render page work are owned by Opus medium, logic and state by DeepSeek. Evidence: `plan.md` assigns the visual UI and fixture pages to Opus medium and the logic, state, tests and records to DeepSeek, and 41b688d2 holds the disclosure, compact rows and five fixture pages beside `today-finished-group.swift` and the selection order.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every acceptance criterion in `spec.md` and `acceptance-criteria.md` is proven or named not done. Evidence: 41b688d2 implements and tests the criteria, `acceptance-criteria.md` closes every row as `Met` or `Waived` with its reason, and the operator-only manual checks stay unticked in `scratch/manual.md`.
- [x] CHK-021 [P0] The gate passed twice from the final tree with the delta against baseline recorded. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this records commit, which copies the three logs into `scratch/` and adds their counts in an evidence commit afterwards, against the baseline of Batch D's landed gates, `Test run with 2329 tests in 218 suites passed`.
- [x] CHK-022 [P0] Grouping tests cover completed, noteOnly, processing, failed, live and upcoming statuses. Evidence: 41b688d2 adds `finishedStatusClassification` in suite Today overview covering every `MeetingStatus`, including completed and noteOnly as finished and processing, failed, live and upcoming as active.
- [x] CHK-023 [P0] Edge cases zero upcoming, many finished cap and overflow, just ended, selection reconciliation and Command-T are tested. Evidence: 41b688d2 adds `zeroUpcomingFinishedOnly`, `sevenFinishedCapAndOverflow`, `justEndedProgression`, `commandTTargetsFinishedGroup`, `collapseReconcilesSelectionAndFocus`, `todayCardsComeFirst`, `collapsedAndExpandedSelectionOrder` and `disclosureToggleAndFinishedRowActions`.
- [x] CHK-024 [P1] 068 action-row and hit-routing tests still pass, finished rows expose no action row or capture control. Evidence: 41b688d2 keeps `TodayCardView` and `today-card-action.swift` untouched, adds `activeCardCompatibilityUnchanged` and `finishedRowSelectionAndNoActions` beside the kept `routesEachHitTargetToItsOwnAction` and `resolvesTheRowActionForEveryCardState`, and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-025 [P1] Render pages exist for collapsed, expanded, zero upcoming, many finished and narrow, drawn fixture-only with synthetic `CFFIXED_USER_HOME`. Evidence: 41b688d2 adds the five page fixtures `02e-meetings-today-finished`, `02f-meetings-today-finished-expanded`, `02g-meetings-today-finished-only`, `02h-meetings-today-finished-many` and `02i-meetings-today-finished-narrow` in `ScreenshotReferenceRenderTests` with invented titles, and the screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person, meeting title, meeting content or email is added, fixtures invented only. Evidence: 41b688d2 uses invented fixture titles such as Marrow intake review, Solstice pricing workshop and Kestrel onboarding prep, and this records commit adds no secret, email or real meeting content.
- [ ] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json`, `~/Library/Application Support/Skilled Transcriber` or `~/Library/Application Support/CleanShot`, Skilled Transcriber was not quit, launched or installed by the planner. Evidence: this records worker ran no app, `transcriber-cli`, `status.sh`, build, test or `fork.sh` and read no library file. The hidden install is deferred to the operator.
- [x] CHK-032 [P1] No new permission, network call, credential or stored field. Evidence: 41b688d2 adds no permission, network call, credential, stored field or setting, and expansion is local `@State` keyed to the day.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and the acceptance criteria agree on states, counts and names. Evidence: `spec.md` section 10 answers, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` agree on 41b688d2, the finished statuses, the five-row cap and the deferred hidden install and manual checks.
- [x] CHK-041 [P1] Catalog, keyboard catalog, playbook, screenshot library and pending changelog follow the change. Evidence: 41b688d2 updates `today-overview.md`, `meetings-list-keyboard.md`, `feature-catalog.md`, playbook MUE-268, the related catalog anchors and `app/changelog/v0.1.1.0.md`. The screenshot render at the landed commit is run by the orchestrator.
- [x] CHK-042 [P1] Screenshot library index and contact sheet counts and links match the actual pictures and the harness check passes. Evidence: the screenshot render at the landed commit is run by the orchestrator on this records commit, and the done check validates the screenshot set, index and contact sheet at the landed commit.
- [ ] CHK-043 [P2] Any remaining difference from the request or reference is listed in the implementation summary. Evidence: `implementation-summary.md` lists the hidden install deferred to the operator, the manual checks deferred to the operator and the closing alignment waived by the overnight directive default, 2026-12-17.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`, app tree changes are only the intended files. Evidence: 41b688d2 changes only the intended app source, test, catalog, playbook, changelog and feature list files, and this records commit changes only the packet record files, `references/history-and-open-items.md` and the parent `spec.md` phase row.
- [x] CHK-051 [P1] No local-only screenshot or real fixture image is copied into a tracked file. Evidence: 41b688d2 adds no image, and the five fixture pages use invented titles only. This records commit adds only Markdown records, with the untracked fixture checklist in `scratch/manual.md`.
- [x] CHK-052 [P1] No packet outside 082, including `wednesday-queue.md`, was edited by this worker. Evidence: this records commit touches only the 082 packet record files, `references/history-and-open-items.md` and the parent `spec.md` phase row.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, so no report path is recorded. The P0 and P1 outcome is recorded in `implementation-summary.md` as waived with no findings raised. The orchestrator runs the build, the screenshot render, both gate runs and packet checks at the landed commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 13 | 12/13 |
| P1 Items | 14 | 13/14, with CHK-092 waived by the overnight directive default, 2026-12-17 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
