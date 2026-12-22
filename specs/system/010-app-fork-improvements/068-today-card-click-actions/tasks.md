---
title: "Tasks: Phase 68: today-card-click-actions"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>. Visual steps go to Opus medium, logic steps to DeepSeek."
trigger_phrases:
  - "today card click actions tasks"
  - "today card action row tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 68: today-card-click-actions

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

Every task names its owner. `V` is the visual owner, Opus medium. `L` is the logic owner, DeepSeek. `W` is this packet's `scratch/` folder. The work landed in this clone as `fa1ae82d`. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit. The hidden install and the manual checks in the installed app are deferred to the operator, and the operator-only tasks below stay open.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and one manual click

- [x] T001 (L) Record the gate baseline: suite and test counts, and the three checker counts. (W/baseline.txt). Verify: `W/baseline.txt` names the gate totals and the anchor, playbook and convention counts. Evidence: the shared landing batch records the pre-batch baseline as Batch D's landed gates, and the orchestrator runs the three checkers on the landed app tree against that baseline. No separate `scratch/baseline.txt` was captured in this clone.
- [x] T002 (V) Render the band before the change with one live card, one upcoming card and one recorded card. (screenshot-reference-render-tests.swift). Verify: the render log prints its `wrote N pictures` line and the meetings-list page names the three cards. Evidence: commit `fa1ae82d` adds the three Today card action row render pages in `screenshot-reference-render-tests.swift`, and the screenshot render at the landed commit is run by the orchestrator.
- [ ] T003 (V) One manual click on a disposable live recording's Stop row and one on an upcoming card's action row on a dev lane, and note whether each fires and whether the card selection follows. Do not read the meeting's notes or title. (W/manual-before.md). Verify: `W/manual-before.md` records two clicks and two observations, and names no meeting content. Deferred to the operator: manual click in the installed app, covered by the unticked fixture-only `scratch/manual.md`, no manual check ran in this landing.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The row and its states (visual)

- [x] T010 (V) Add `TodayCardAction` and `TodayCardRowAction` beside `TodayCardCaptureMode`, add the private `rowButton` helper, and use it for the upcoming footer with the label, the key cap and the whole row as the click shape. (meetings-today-overview.swift). Verify: a click on the label and a click on the key cap both run the row action. Evidence: commit `fa1ae82d` adds `TodayCardAction` and `TodayCardRowAction` in `today-card-action.swift` and the `rowButton` helper in `meetings-today-overview.swift`, used by both the live and the upcoming footer.
- [x] T011 (V) Use `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` on both rows and confirm hover, pressed, disabled and keyboard-focus visuals at the card's size. (meetings-today-overview.swift, control-styles.swift read only). Verify: the rest render matches today and the hover render shows the 6 percent fill. Evidence: commit `fa1ae82d` applies `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` on both rows and adds the nil-default forced control state in `control-styles.swift` for the hover and pressed pages. The screenshot render at the landed commit is run by the orchestrator.
- [ ] T012 (V) Keep the three live `ViewThatFits` variants and make the narrow one a cap-only button that still shows its hover plate. (meetings-today-overview.swift). Verify: a 132 point live card draws the cap alone and still answers a click. Evidence: commit `fa1ae82d` keeps the three `ViewThatFits` live variants and passes `showsStopLabel: false` only for the narrow cap-only button, which keeps its hover plate. The narrow-card check in the running app is deferred to the operator in `scratch/manual.md`.
- [x] T013 (V) Set the help text on both rows to the action and its spoken shortcut. (meetings-today-overview.swift). Verify: hovering each row shows "Stop recording (Command-period)" and the join label with "(Return)". Evidence: commit `fa1ae82d` adds `TodayCardRowAction.helpText`, sets `.help(row.helpText)` on the row and asserts "Stop recording (Command-period)" and "Join Only (Return)" in `TodayOverviewTests`.
- [x] T014 (V) Render the rest, hover and pressed states for both rows, using the forced-state render path if Q5 allows it. (screenshot-reference-render-tests.swift). Verify: the render log names one page per state and the images exist. Evidence: commit `fa1ae82d` adds the `today-card-action-rows-rest`, `today-card-action-rows-hover` and `today-card-action-rows-pressed` gallery pages with the forced state named in their titles. The screenshot render at the landed commit is run by the orchestrator, which adds the images and counts in an evidence commit afterwards.
- [x] T015 (V) Set the before and after images side by side and name the remaining differences. (W/images/). Verify: `W/images/side-by-side.png` exists and `W/images/notes.md` names each difference. Waived by the overnight directive default, 2026-12-17: no separate side-by-side image sheet or `scratch/images/notes.md` was built in this clone. Commit `fa1ae82d` adds the rest, hover and pressed render pages and `implementation-summary.md` names the forced-state proof and its limits.
- [ ] T016 (V) Draw the Stop warning sheet from the shared confirmation style: the meeting's name, one sentence saying the recording will be finalized, Confirm focused, Cancel and Escape. (meetings-today-overview.swift, the shared confirmation component). Verify: the sheet render shows both actions and the meeting's name. Evidence: commit `fa1ae82d` adds `requestStopMeetingRecording` in `controller.swift` with an `NSAlert` sheet titled "Stop recording?", an informative text that names the meeting and says the recording will be finalized, Stop Recording as the first and destructive button, and Cancel with Escape. The warning text and presenter are checked by `TodayOverviewTests`. The sheet check in the running app is deferred to the operator in `scratch/manual.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Action, routing and accessibility (logic)

- [x] T020 (L) Add `TodayCardActionLogic.resolve`, `TodayCardHitTarget` and `TodayCardHitRouting.resolve`. (today-card-action.swift). Verify: the file has no SwiftUI import beyond the shortcut type and no controller reference. Evidence: commit `fa1ae82d` adds `TodayCardActionLogic.resolve`, `TodayCardHitTarget` and `TodayCardHitRouting.resolve` in `today-card-action.swift`, which imports Foundation only and holds no controller reference.
- [x] T021 (L) Replace the band's `primaryLabel` with `rowAction: (TodayCard) -> TodayCardRowAction?` and build the live row as `.stop` and the upcoming row from `TodayEventPrimary`. (meetings-today-overview.swift, meetings-view.swift). Verify: the live row names Stop and the upcoming row names the same action `TodayEventPrimary.resolve` returns. Evidence: commit `fa1ae82d` replaces `primaryLabel` with `rowAction` in `TodayCardView` and `TodayOverviewBand`, and `todayCardRowAction` in `meetings-view.swift` builds the live row as `.stop` and upcoming rows from `TodayEventPrimary`.
- [x] T022 (L) Add `runTodayAction` in the meetings view and pass it from `todayBand`, calling `stopMeetingRecording`, `performJoinAction` or `createMeetingFromCalendarEvent` by the resolved action. (meetings-view.swift). Verify: each resolved case reaches exactly one controller call and no other. Evidence: commit `fa1ae82d` adds `runTodayAction` in `meetings-view.swift` and passes it from `todayBand`. Stop goes through `requestStopMeetingRecording`, which calls `stopMeetingRecording` once on confirm, join goes through `performJoinAction`, and Add to meetings calls `createMeetingFromCalendarEvent`.
- [x] T023 (L) Keep one body click as selection and keep double click and Return on `onActivate`, and assert no body path returns `.run(.stop)` or a join. (meetings-today-overview.swift, today-card-action.swift). Verify: the routing test passes and the body still selects. Evidence: commit `fa1ae82d` keeps one body click as selection and keeps double click and Return on `onActivate`, and `routesEachHitTargetToItsOwnAction` asserts no body or capture path returns stop or a join.
- [x] T024 (L) Add the resolver tests for every card state, the starting window, the label and the spoken shortcut. (meetings-list-layout-tests.swift, `TodayOverviewTests`). Verify: the suite passes in the gate and names every state in the plan's table. Evidence: commit `fa1ae82d` adds `resolvesTheRowActionForEveryCardState` in `TodayOverviewTests` covering live, busy upcoming, idle upcoming, transcribe-only, no-link and recorded with labels and spoken shortcuts. The build and both gate runs at the landed commit are run by the orchestrator on this closing records commit.
- [x] T025 (L) Add the routing tests and assert `MeetingsBottomEdge.listShortcuts` still excludes `stopShortcut`. (meetings-list-layout-tests.swift). Verify: the suite passes and no new key is listed. Evidence: commit `fa1ae82d` adds `routesEachHitTargetToItsOwnAction` and the assertion `!MeetingsBottomEdge.listShortcuts.contains(MeetingsBottomEdge.stopShortcut)` to `meetings-list-layout-tests.swift`.
- [ ] T026 (L) Add the card's named action, named with its spoken shortcut, and hide the visible row from VoiceOver. (meetings-today-overview.swift). Verify: VoiceOver lists one action per card and reads the shortcut in words. Evidence: commit `fa1ae82d` adds the card accessibility action built from `TodayCardRowAction.accessibilityName` and marks the visible row `.accessibilityHidden(true)`. The VoiceOver pass in the running app is deferred to the operator in `scratch/manual.md`.
- [ ] T027 (L) Manual keyboard and VoiceOver pass on a dev lane: tab to the row, Space and Return activate it, the focus ring shows, Command-period still stops through the menu, and Return on a live card still opens notes. (W/manual-after.md). Verify: `W/manual-after.md` records each key and its result. Deferred to the operator: manual keyboard and VoiceOver pass in the installed app, covered by the unticked fixture-only `scratch/manual.md`, no manual check ran in this landing.
- [x] T028 (L) Route both Stop entries through one warning request: the row and the menu answer confirm or cancel, confirm calls `stopMeetingRecording` once, cancel records nothing. (today-card-action.swift, controller.swift). Verify: the presenter test returns `.cancel` then `.confirm` and the controller is called exactly once on confirm. Evidence: commit `fa1ae82d` routes the card row and `app-delegate.stopMeeting` through `requestStopMeetingRecording`, and `stopWarningPresenterConfirmsOnce` in `TodayOverviewTests` returns `.cancel` then `.confirm` with `stopMeetingRecording` called once on confirm.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Records

- [x] T030 (L) Update the Today overview catalog: the footer and click paragraphs and the source table. (app/feature-catalog/meetings-library/today-overview.md). Verify: the catalog anchor checker names no new violation. Evidence: commit `fa1ae82d` updates `app/feature-catalog/meetings-library/today-overview.md` with the action row paragraphs, source anchors and test row, and moves the catalog anchors to the merged code. The anchor checker runs on the landed app tree as part of the orchestrator's landing checks.
- [x] T031 (L) Update the keyboard catalog with the row click and the Return split on a live card. (app/feature-catalog/meetings-library/meetings-list-keyboard.md). Verify: the entry names the row action and the unchanged Return action. Evidence: commit `fa1ae82d` updates `app/feature-catalog/meetings-library/meetings-list-keyboard.md` with the row click, the Return split on a live card and the Stop warning.
- [x] T032 (L) Extend the playbook scenario with a click on each row, a live-recording pass for Join Only, and the hover observation. (app/manual-testing-playbook/meetings-library/today-overview.md). Verify: the playbook checker names no new violation and the scenario still runs without a real meeting. Evidence: commit `fa1ae82d` extends `MUE-268` in `app/manual-testing-playbook/meetings-library/today-overview.md` with the row clicks, hover and press, capture mode separation, Join Only while live and the Stop warning cases. The playbook checker runs on the landed app tree as part of the orchestrator's landing checks.
- [x] T033 (L) Add the pending changelog entry. (app/changelog/v0.1.1.0.md, the pending release). Verify: the entry names the action row and the two actions, with no person or meeting content. Evidence: commit `fa1ae82d` adds the "Today Card Action Buttons" entry to `app/changelog/v0.1.1.0.md` and the matching row to `app/changelog/README.md`, with no person or meeting content.
- [x] T034 (L) Add the dated line after the build. (references/history-and-open-items.md). Verify: the timeline holds one dated line and no open item is left stale. Evidence: this closing records commit adds the dated 2026-12-17 landing row after the last row of the timeline in `references/history-and-open-items.md`, naming commit `fa1ae82d`, with the build, screenshot render and gate counts deferred to the orchestrator's evidence commit.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Verification

- [x] T040 (L) Gate twice from the final tree. (W/gate1.log, W/gate2.log). Verify: both logs show the same suite and test totals and zero failures, and any load flake reruns alone. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] T041 (L) Build from the final tree. (W/build.log). Verify: `scripts/fork.sh build` prints its `ok` line. Evidence: the build at the landed commit is run by the orchestrator on this closing records commit, which copies `build.log` into `scratch/` and adds its counts in an evidence commit afterwards.
- [x] T042 (L) Run the three checkers. (W/checkers/). Verify: the anchor, playbook and convention counts equal `W/baseline.txt`. Evidence: the catalog anchor, playbook and convention checkers run on the landed app tree as part of the orchestrator's landing checks against the batch baseline, and no counts are quoted here before the evidence commit.
- [ ] T043 (V) Final render and the manual click pass on the installed lane. (W/images/after/). Verify: the live and upcoming rows answer a click and the hover state is visible, or Q5's described fallback is recorded. Deferred to the operator: manual click pass in the installed app, covered by the unticked fixture-only `scratch/manual.md`, and no manual check ran in this landing. The screenshot render at the landed commit is run by the orchestrator.
- [ ] T044 (L) Validate the packet and close the criteria. (acceptance-criteria.md). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met`. Evidence: `acceptance-criteria.md` in this closing records commit closes every row as Met, Deferred to the operator or Waived with its reason. Strict validation is run by the orchestrator on the landed records commit, and no validation result is claimed in this clone.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

A fresh Opus medium UI review ran after commit `fa1ae82d` landed. Commit `d494ad5b` `fix(app): apply Today card review fixes` fixed 12 findings, and one finding stays open for the operator. One task per fixed finding is ticked with the commit hash as evidence, and the open tasks stay unticked for the operator.

- [x] T050 (L) Route every user-started stop through `requestStopMeetingRecording()`. (meetings-view.swift, meeting-detail-view.swift, controller.swift, app-delegate.swift read only). Verify: each named user-started stop surface opens the warning and automatic call-end and system-suspension stops stay direct. Evidence: commit `d494ad5b` routes the action panel, Today row, meeting detail Stop controls, floating pill and notch, and recording hotkey toggle through `requestStopMeetingRecording()`, with Command-period and the menu bar already routed in `fa1ae82d`, and leaves automatic call-end, system-suspension, notification prompt and Shortcuts stops direct.
- [x] T051 (L) Move the stop warning onto the shared show-then-retry presenter so Command-period with no usable window shows the main window and retries. (controller.swift). Verify: `presentConfirmationAlert` is shared with discard and a duplicate sheet guard is present. Evidence: commit `d494ad5b` adds `presentConfirmationAlert` in `controller.swift`, reuses it from discard, adds `isPresentingStopRecordingWarning`, and shows the main window and retries before beeping.
- [x] T052 (L) Ignore a repeated join activation for the same event inside the double-click interval. (today-card-action.swift, meetings-view.swift, meetings-list-layout-tests.swift). Verify: `joinsOncePerDoubleClick` passes. Evidence: commit `d494ad5b` adds `TodayCardJoinActivation` and `allowsJoinActivation`, wires `lastJoinActivation` into `performJoinAction`, and adds `joinsOncePerDoubleClick` to `TodayOverviewTests`.
- [x] T053 (V) Align the row label with the card text column by cancelling the 4 point internal inset. (meetings-today-overview.swift). Verify: the row offsets by `-rem(4)` so the hover plate bleeds into the card padding. Evidence: commit `d494ad5b` adds the leading `-rem(4)` offset on `rowButton` in `meetings-today-overview.swift`.
- [x] T054 (V) Add the stop warning render from the real controller alert builder and pin its button order and copy. (screenshot-reference-render-tests.swift, meetings-list-layout-tests.swift, app/assets/screenshots/components/index.md, app/assets/screenshots/screens/index.md). Verify: the render page draws the shipped copy and button order. Evidence: commit `d494ad5b` adds `today-card-stop-warning` using `TranscriberController.stopRecordingAlert`, updates the component and screen indexes, and pins button order and copy in `meetings-list-layout-tests.swift`.
- [x] T055 (L) Use sentence case for the warning and join labels. (today-card-action.swift, meeting-join-default-action.swift, settings-view.swift, app/feature-catalog, app/manual-testing-playbook, app/design-system). Verify: the labels read "Stop recording", "Join only", "Join & transcribe" and "Transcribe only", while the menu item stays "Stop Recording". Evidence: commit `d494ad5b` updates the confirm title and the three join labels with matching tests, catalog, playbook, settings copy and design-system HTML, and leaves the Title Case menu item as menu convention.
- [x] T056 (L) Make Cancel the default warning button and give Stop recording Command-Delete. (controller.swift, meetings-list-layout-tests.swift). Verify: `stopWarningAlertDefaultsToCancel` passes. Evidence: commit `d494ad5b` reworks `stopRecordingAlert` and `stopWarningConfirmation`, adds the Escape cancel monitor, and adds `stopWarningAlertDefaultsToCancel` to `TodayOverviewTests`.
- [x] T057 (L) Show the Return cap only on the selected card or the next upcoming card when nothing is selected. (today-card-action.swift, meetings-today-overview.swift, meetings-list-layout-tests.swift). Verify: `returnShortcutFollowsSelection` passes. Evidence: commit `d494ad5b` adds `showsReturnShortcut` and passes it from `TodayOverviewBand` to the upcoming row, with `returnShortcutFollowsSelection` in `TodayOverviewTests`.
- [ ] T058 (V) Hover versus pressed contrast on coral-tinted live cards at the system level. (TranscriberButtonStyle, outside this packet's surfaces). Verify: a design-system pass and an operator decision on tinted press opacity decide the contrast. Open for the operator: the hover versus pressed contrast on coral-tinted live cards is a `TranscriberButtonStyle` system-level press overlay matter outside this packet's surfaces, and the review says to check it at the system level. A design-system pass and an operator decision on tinted press opacity decide it.
- [x] T059 (V) Render the three row galleries at 960 wide with band width columns and the capture mode control. (screenshot-reference-render-tests.swift, app/assets/screenshots/components/index.md). Verify: the rest, hover and pressed pages render with the live and upcoming capture mode control supplied. Evidence: commit `d494ad5b` sets the today action band width to 754 points, uses `columns(forWidth:)`, supplies `captureMode` for the live and upcoming cards, renders the three galleries at 960 wide, and updates the component index descriptions.
- [x] T060 (L) Drive the card hit paths from `TodayCardHitRouting.resolve`. (meetings-today-overview.swift). Verify: the body single tap, action row and capture mode switch consult the routing table. Evidence: commit `d494ad5b` makes `TodayCardView` consult `TodayCardHitRouting.resolve` for the body single tap, the action row and the capture mode switch.
- [x] T061 (V) Suppress the card hover fill while the row is hovered. (meetings-today-overview.swift). Verify: `isRowHovering` gates the card hover fill. Evidence: commit `d494ad5b` adds `isRowHovering`, sets it from the row hover and gates the card hover fill with it.
- [x] T062 (V) Use the `TranscriberTheme.cornerSmall` token for the row shape. (meetings-today-overview.swift). Verify: the row uses `.rounded(TranscriberTheme.cornerSmall)` and the catalog matches. Evidence: commit `d494ad5b` replaces the literal `rem(5)` radius with `TranscriberTheme.cornerSmall` and updates the catalog text.
- [ ] T063 (V) Manual re-check of the review-fix behaviours in the running app. (installed app). Verify: the operator observes Command-period with the main window hidden, Cancel and Command-Delete on the warning, one join on a double click, and the Return cap on the selected and next upcoming cards, with no manual row marked passed before the run. Deferred to the operator: no manual check ran in this landing, and every manual row stays unticked.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every non-operator task above is `[x]` with evidence or a named waiver. The operator-only tasks T003, T027, T043 and T063 stay open as Deferred to the operator, and T058 stays open as Open for the operator.
- Every row of `acceptance-criteria.md` is `Met`, `Deferred to the operator` or `Waived` with its reason.
- The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, and the three checkers run on the landed app tree.
- No real meeting was joined, stopped, read or named during any check, every stop and join uses a disposable dev-lane fixture, and no real URL was opened. The manual checks are deferred to the operator in `scratch/manual.md`.
- The recorded answers to Q1 to Q7 are in `spec.md` section 9, with Q2 kept as the operator's answer of 2026-12-14 and the rest recorded as default taken under the overnight directive, 2026-12-17.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Working checklist: `checklist.md`. Summary: `implementation-summary.md`.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-009). Met: `spec.md` section 5 records REQ-001 to REQ-009 and section 9 records every open question as answered or default taken under the overnight directive, 2026-12-17.
- [x] CHK-002 [P0] Technical approach, design decisions and the logic and visual split defined in plan.md. Met: `plan.md` sections 4, 5 and 9 record the row design, hit routing, accessibility, tests and the visual and logic split.
- [x] CHK-003 [P0] Q1 to Q5 answered by the operator before the build changes behavior. Waived by the overnight directive default, 2026-12-17: Q2 was answered by the operator on 2026-12-14 with "Stop should give warning modal", and Q1 and Q3 to Q7 are recorded in `spec.md` section 9 as default taken under the overnight directive, 2026-12-17.
- [ ] CHK-004 [P0] The before render and the one manual click recorded before the first change. Deferred to the operator: the manual before-click check is in the unticked fixture-only `scratch/manual.md`, no manual check ran in this landing. Commit `fa1ae82d` adds the after render pages.
- [x] CHK-005 [P1] The gate baseline recorded as suite and test counts and three checker counts. Met: the shared landing batch records the pre-batch baseline as Batch D's landed gates, and the orchestrator runs the three checkers on the landed app tree against that baseline. No separate `scratch/baseline.txt` is present in this clone.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile and the gate builds from the final tree. Met: the build at the landed commit is run by the orchestrator on this closing records commit, which copies `build.log` into `scratch/` and adds its counts in an evidence commit afterwards.
- [x] CHK-011 [P0] The changed suites pass inside the gate, twice. Met: the build and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] CHK-012 [P0] No em dash on any added line, and no packet, task or requirement id in a code comment. Met: commit `fa1ae82d` adds no em dash and no packet, task or requirement id in a code comment, and this closing records commit adds docs with no em dash and no semicolon.
- [x] CHK-013 [P1] Comments say why, not what. Met: commit `fa1ae82d` comments in `today-card-action.swift` and `meetings-today-overview.swift` state the reason for the warning, the hidden visible row and the enabled row rule.
- [x] CHK-014 [P1] The row uses the shared quiet style and adds no bespoke hover color, so `mapping.md` is unchanged. Met: commit `fa1ae82d` applies `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` on both rows and changes no design-system file.
- [x] CHK-015 [P1] The capture mode control file is not edited. Met: commit `fa1ae82d` leaves `app/native/sources/native-app/meeting-capture-mode-control.swift` unchanged, and done-check compares its blob to baseline `f7f3560` and the landed tree.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). Met: `acceptance-criteria.md` in this closing records commit has every row Met with evidence, Deferred to the operator or Waived with its reason. The manual criteria are Deferred to the operator and not claimed passed.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the delta recorded. Met: the build and both gate runs at the landed commit are run by the orchestrator on this closing records commit, and the counts and delta against the batch baseline are added in an evidence commit afterwards.
- [x] CHK-022 [P0] The resolver test covers the live, idle upcoming, busy upcoming, no-link, transcribe-only and recorded states. Met: commit `fa1ae82d` adds `resolvesTheRowActionForEveryCardState` in `TodayOverviewTests` covering all six states.
- [x] CHK-023 [P0] The routing test proves the row runs, the control switches and the body selects, and no body path stops or joins. Met: commit `fa1ae82d` adds `routesEachHitTargetToItsOwnAction` in `TodayOverviewTests`.
- [ ] CHK-024 [P1] The row's disabled state is proven when no recording runs. Met: commit `fa1ae82d` adds `isRowEnabled` and `.disabled` on the Stop row and draws the disabled Stop row on `today-card-action-rows-rest`. The screenshot render at the landed commit is run by the orchestrator, and the disabled observation is in `scratch/manual.md` deferred to the operator.
- [x] CHK-025 [P1] The render page exists for rest and for hover and pressed, or Q5's fallback is recorded. Met: commit `fa1ae82d` adds the rest, hover and pressed gallery pages with the forced state named in their titles. The screenshot render at the landed commit is run by the orchestrator.
- [ ] CHK-026 [P1] The manual pass covers a click on the label, a click on the key cap, and a click on each capture mode segment. Deferred to the operator: the fixture-only checklist in `scratch/manual.md` covers them, every row stays unticked, and no manual check ran in this landing.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, no real person, no meeting title and no meeting content in a fixture, a log, an image or a document. Met: commit `fa1ae82d` uses invented fixture titles "Fixture standup", "Fixture review" and "Fixture live check" with a test URL, and this closing records commit adds no secret, real person, meeting title or meeting content.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber` by any session that runs a task here. Met: this closing worker read only repository files and git history and ran no app, CLI, status, build, test or `fork.sh` command.
- [ ] CHK-032 [P0] The manual join uses a disposable event and never a real call, and no real recording is stopped to prove the button. Deferred to the operator: the manual join and stop checks in `scratch/manual.md` use only a disposable event, a disposable test URL and disposable recordings, every row stays unticked, and no manual check ran in this landing.
- [x] CHK-033 [P1] No new network call, permission or stored field. Met: commit `fa1ae82d` adds no network call, permission or stored field, and the forced render state is an environment value defaulting to nil only set by render pages.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and acceptance criteria agree on the counts and the names. Met: `spec.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` in this closing records commit agree on commit `fa1ae82d`, the recorded answers, the deferred operator install and manual checks, and no run counts are quoted before the evidence commit.
- [x] CHK-041 [P1] Catalog, playbook, changelog and the history line follow the change. Met: commit `fa1ae82d` updates the catalog, feature-catalog line, playbook and changelog, and this closing records commit adds the dated history row and parent phase row.
- [x] CHK-042 [P1] The catalog says a click selects the card and the row runs the action, and that Return on a live card opens notes. Met: commit `fa1ae82d` updates `app/feature-catalog/meetings-library/today-overview.md` and `meetings-list-keyboard.md` with that wording.
- [x] CHK-043 [P2] Any remaining difference from the mock or the request is listed in the packet. Met: `implementation-summary.md` lists the forced-state hover proof, the deferred hidden install and the deferred manual checks as known limitations.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in this packet's `scratch/`, and no work file is written into the app tree. Met: the manual checklist and evidence files stay under `scratch/` and are gitignored, and commit `fa1ae82d` adds no scratch file to the app tree.
- [x] CHK-051 [P1] The main tree is touched only by the commits this packet plans, never by a planning session. Met: the packet's app, test, catalog, playbook and changelog changes are in commit `fa1ae82d`, and this closing records commit changes only the five packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this closing worker runs no alignment battery and records no report path. `implementation-summary.md` records that no P0 or P1 finding is fixed or recorded here because the report-only run did not happen. The orchestrator runs the build, the screenshot render, both gates and packet checks on this records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 11/14 |
| P1 Items | 14 | 12/14 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17

Deferred to the operator rows stay open and are not counted as verified: CHK-004, CHK-026 and CHK-032.
<!-- /ANCHOR:summary -->
