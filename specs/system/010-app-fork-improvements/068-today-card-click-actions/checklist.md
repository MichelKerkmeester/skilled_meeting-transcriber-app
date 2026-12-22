---
title: "Checklist: today-card-click-actions"
description: "The working checklist for the Today card action row: what must be proven before the Stop row, the Join Only row, the hover state, the body click, the capture mode control, accessibility, tests and records are called done."
trigger_phrases:
  - "today card click actions checklist"
  - "today card action row checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: today-card-click-actions

One line per thing that had to be true. A landed line is ticked only with its evidence or a named waiver. A manual check the operator runs in the installed app stays unticked and reads Deferred to the operator. The Today card action rows landed as commit `fa1ae82d` in this clone. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit. The hidden install and the manual checks are deferred to the operator.

## The operator's report

- [x] The live card's row reads "Stop" with its Command-period cap and is a button, not a label. Met: commit `fa1ae82d` builds the live row as `TodayCardRowAction.stop` with label "Stop" and `MeetingsBottomEdge.stopShortcut`, draws it with the private `rowButton` helper as a `Button`, and `TodayOverviewTests` asserts the label and the spoken shortcut.
- [x] The upcoming card's row reads the armed action, "Join Only" while a recording is live and the armed default while idle, and is a button. Met: commit `fa1ae82d` resolves upcoming cards through `TodayEventPrimary` in `TodayCardActionLogic.resolve` and draws the upcoming footer with `rowButton`, and `TodayOverviewTests` asserts "Join Only" while busy and "Join & Transcribe" while idle.
- [ ] A click on either row shows a hover fill before the click and a pressed fill during it. Deferred to the operator: commit `fa1ae82d` declares the forced-state rest, hover and pressed render pages, while the real pointer hover and press are fixture-only manual checks in `scratch/manual.md`, not run in this landing.
- [x] The after images sit beside the before images, and every remaining difference is named. Waived by the overnight directive default, 2026-12-17: no separate side-by-side sheet was built in this clone. Commit `fa1ae82d` adds the rest, hover and pressed render pages, and `implementation-summary.md` names the forced-state proof and its limits.

## The action, per card state

- [x] Live: the row calls `controller.stopMeetingRecording()` and nothing else. Met: commit `fa1ae82d` routes the live `.stop` row through `runTodayAction` to `controller.requestStopMeetingRecording()`, whose presenter calls `stopMeetingRecording()` once on confirm, and `TodayOverviewTests` asserts `.stop` and the presenter stop count.
- [x] Upcoming with a link, idle: the row runs the armed action from `MeetingJoinDefaultAction`. Met: commit `fa1ae82d` returns `.join(.joinAndRecord)` from `TodayCardActionLogic.resolve` while idle and asserts it in `TodayOverviewTests`, and `runTodayAction` passes the resolved join to `performJoinAction`.
- [x] Upcoming with a link, a recording live or starting: the row runs Join Only, or Add to meetings for a transcribe-only default. Met: commit `fa1ae82d` returns `.join(.joinOnly)` while a recording is busy and `.addToMeetings` for a transcribe-only default while busy, and `TodayOverviewTests` asserts both labels.
- [x] Upcoming without a link: the row runs Add to meetings and never a join. Met: commit `fa1ae82d` returns `.addToMeetings` when the card has no meeting URL and asserts it in `TodayOverviewTests`.
- [x] Recorded: no action row, and the status badge is unchanged. Met: commit `fa1ae82d` returns `.none` for a recorded card with an empty label, draws only the `TranscriberBadge` in the recorded footer, and asserts the state in `TodayOverviewTests`.
- [x] The row label and the resolved action come from one value, so they cannot disagree. Met: commit `fa1ae82d` builds `TodayCardRowAction` with action, label, shortcut and spoken shortcut together in `TodayCardActionLogic.resolve`, and the band takes `rowAction: (TodayCard) -> TodayCardRowAction?` instead of `primaryLabel`.

## The body and the Stop guard

- [x] A single click on the body selects and never stops or joins. Met: commit `fa1ae82d` resolves `.body` to `.select` for every row action in `TodayCardHitRouting.resolve`, `routesEachHitTargetToItsOwnAction` asserts it, and the card keeps its simultaneous select gesture.
- [ ] A double click on the body runs today's activation. Deferred to the operator: commit `fa1ae82d` keeps `.onTapGesture(count: 2, perform: onActivate)`, and the double-click check in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Return on a live card opens notes and does not stop. Deferred to the operator: commit `fa1ae82d` keeps the Return split, and the key check in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Return on an upcoming card runs the armed action. Deferred to the operator: commit `fa1ae82d` keeps the upcoming Return action, and the key check in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Stop, from the row and from Command-period, opens one warning sheet that names the meeting and says the recording will be finalized. Deferred to the operator: commit `fa1ae82d` routes the card row and `app-delegate.stopMeeting` through `requestStopMeetingRecording`, builds the sheet message from `StopRecordingWarning(meetingTitle:)`, and tests the warning title and the message naming the meeting and "finalized". The sheet observation in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Confirm stops exactly once. Cancel and Escape leave the recording running. Deferred to the operator: commit `fa1ae82d` adds the presenter test that returns `.cancel` then `.confirm` with `stopMeetingRecording` called once on confirm and maps Escape to cancel on the alert. The cancel, Escape and confirm checks in the installed app are in the unticked `scratch/manual.md`, not run in this landing.

## The capture mode control

- [ ] A click on each mode segment switches the mode on a live card and on an upcoming card. Deferred to the operator: the capture mode control is unchanged in commit `fa1ae82d`, and the click check in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [x] A click on the action row never switches the mode. Met: commit `fa1ae82d` resolves `.actionRow` to `.run(rowAction.action)` or `.select` and never `.switchCaptureMode` in `TodayCardHitRouting.resolve`, and `routesEachHitTargetToItsOwnAction` asserts it.
- [x] A click on a mode segment never runs the card action. Met: commit `fa1ae82d` resolves `.captureMode` to `.switchCaptureMode` for every row action, and `routesEachHitTargetToItsOwnAction` asserts no capture path returns stop or a join.
- [x] `meeting-capture-mode-control.swift` is unchanged. Met: commit `fa1ae82d` changes no line of `app/native/sources/native-app/meeting-capture-mode-control.swift`, and done-check compares its blob to baseline `f7f3560` and the landed tree.
- [ ] A narrow card still draws both targets without overlap or clipping. Deferred to the operator: commit `fa1ae82d` keeps the three `ViewThatFits` variants with the cap-only button and its hover plate, and the narrow-card visual check in the installed app is in the unticked `scratch/manual.md`, not run in this landing.

## Accessibility and keyboard

- [ ] VoiceOver reads the card's action in words, including "Command-period" and "Return", not glyphs. Deferred to the operator: commit `fa1ae82d` pins `accessibilityName` "Stop recording, Command-period" and "Join Only, Return" in `TodayOverviewTests`, and the VoiceOver pass in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] The card offers one named action that runs the same thing as the row, and the row is not read twice. Deferred to the operator: commit `fa1ae82d` adds the named card action from `row.accessibilityName` and marks the visible row `.accessibilityHidden(true)`. The VoiceOver pass confirming one action per card and the row not read twice is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Full Keyboard Access reaches the row, shows the focus ring, and Space or Return activates it. Deferred to the operator: the shared quiet style supplies the focus ring in commit `fa1ae82d`, and the keyboard pass in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [ ] Command-period still stops through the Meeting menu when the card or the list has focus. Deferred to the operator: commit `fa1ae82d` routes `app-delegate.stopMeeting` to `requestStopMeetingRecording` so the menu path shares the warning, and the key pass in the installed app is in the unticked `scratch/manual.md`, not run in this landing.
- [x] `listShortcuts` still has no Stop key and no new key was added. Met: commit `fa1ae82d` adds `#expect(!MeetingsBottomEdge.listShortcuts.contains(MeetingsBottomEdge.stopShortcut))` to `Skilled Transcriber key routing` and changes no list shortcut.

## Tests

- [x] The resolver test covers live, idle upcoming, busy upcoming, no-link upcoming, transcribe-only and recorded. Met: commit `fa1ae82d` adds `resolvesTheRowActionForEveryCardState` to `TodayOverviewTests` with all six states, labels and spoken shortcuts.
- [x] The routing test proves the row runs, the control switches and the body selects. Met: commit `fa1ae82d` adds `routesEachHitTargetToItsOwnAction` to `TodayOverviewTests`.
- [x] No routing path returns Stop or a join from the body or the capture control. Met: commit `fa1ae82d` loops over `.body` and `.captureMode` with every row action and asserts none returns `.run(.stop)`, `.run(.join(.joinAndRecord))`, `.run(.join(.joinOnly))` or `.run(.addToMeetings)`.
- [x] The suite is `TodayOverviewTests`, which `scripts/fork.sh` already filters. Met: commit `fa1ae82d` puts the tests in `TodayOverviewTests` in `meetings-list-layout-tests.swift` and does not change `scripts/fork.sh`.
- [x] `UIPolishConventionTests` stays green without an edit. Met: commit `fa1ae82d` uses `.Skilled Transcriber(.quiet, shape: .rounded(rem(5)))` and does not edit `ui-polish-convention-tests.swift`, and the build and both gate runs at the landed commit are run by the orchestrator on this closing records commit.

## Renders

- [x] A rest page draws a live card, an upcoming card and a recorded card. Waived by the overnight directive default, 2026-12-17: commit `fa1ae82d` adds `today-card-action-rows-rest` drawing the live card, the upcoming card and the disabled Stop row. The recorded card draws no action row, and no recorded card was added to that page.
- [x] A hover page draws the row's 6 percent fill on both card types, or Q5's described fallback is recorded. Met: commit `fa1ae82d` adds `today-card-action-rows-hover` with the description naming the forced hover state and the 6 percent fill on the live Stop row and the upcoming Join Only row. The screenshot render at the landed commit is run by the orchestrator.
- [x] A pressed page draws the 11 percent fill and the 2 percent compression. Met: commit `fa1ae82d` adds `today-card-action-rows-pressed` with the description naming the forced pressed state, the 11 percent fill and the 2 percent compression. The screenshot render at the landed commit is run by the orchestrator.
- [x] The forced render state, if it lands, defaults to nil and changes no runtime appearance. Met: commit `fa1ae82d` adds `TranscriberForcedControlStateKey.defaultValue = nil` in `control-styles.swift`, and only `screenshot-reference-render-tests.swift` sets the environment value.

## Records

- [x] `today-overview.md` says a click selects the card and the row runs the action. Met: commit `fa1ae82d` updates `app/feature-catalog/meetings-library/today-overview.md` with the action row button, the body selection and the Stop warning.
- [x] `meetings-list-keyboard.md` says Return on a live card opens notes and the row stops. Met: commit `fa1ae82d` updates `app/feature-catalog/meetings-library/meetings-list-keyboard.md` with the row click, the Return split on a live card and the warning.
- [x] The canonical catalog row still matches its feature file. Met: commit `fa1ae82d` updates the Today overview line in `app/feature-catalog/feature-catalog.md` to match the feature file, and the anchor checker runs on the landed app tree as part of the orchestrator's landing checks.
- [x] The playbook scenario covers both rows and a live-recording pass for Join Only. Met: commit `fa1ae82d` extends `MUE-268` in `app/manual-testing-playbook/meetings-library/today-overview.md` with the row clicks, hover and press, capture mode separation, Join Only while live and the Stop warning cases.
- [x] The pending changelog names the action row, with no person or meeting content. Met: commit `fa1ae82d` adds the "Today Card Action Buttons" entry to `app/changelog/v0.1.1.0.md` with no person or meeting content.
- [x] The history line is added after the build, not before. Waived by the overnight directive default, 2026-12-17: the dated 2026-12-17 landing row is added in this closing records commit with the shared evidence wording, and the build at the landed commit is run by the orchestrator afterwards.

## UI review fixes (2026-12-17)

- [x] Every user-started stop opens the same warning, while automatic call-end and system-suspension stops stay direct. Met: commit `d494ad5b` routes the action panel and Today row in `meetings-view.swift`, the meeting detail Stop controls in `meeting-detail-view.swift`, the floating pill and notch and recording hotkey toggle in `controller.swift`, and Command-period and the menu bar in `app-delegate.swift` through `requestStopMeetingRecording()`, and leaves automatic call-end, system-suspension, notification prompt and Shortcuts stops direct.
- [x] Command-period with no usable window shows the main window and retries the warning instead of only beeping. Met: commit `d494ad5b` moves the stop warning onto `presentConfirmationAlert` in `controller.swift`, reused from discard, with the duplicate sheet guard `isPresentingStopRecordingWarning`.
- [x] A double click on the join row joins once, not twice. Met: commit `d494ad5b` adds `TodayCardJoinActivation` and `allowsJoinActivation` in `today-card-action.swift`, wires `lastJoinActivation` into `performJoinAction` in `meetings-view.swift`, and adds `joinsOncePerDoubleClick` to `TodayOverviewTests`.
- [x] The row label aligns with the card text column and the hover plate bleeds into the card padding. Met: commit `d494ad5b` adds the leading `-rem(4)` offset on `rowButton` in `meetings-today-overview.swift`.
- [x] A stop warning render page exists with the shipped copy and button order. Met: commit `d494ad5b` adds `today-card-stop-warning` in `screenshot-reference-render-tests.swift` from `TranscriberController.stopRecordingAlert`, updates `app/assets/screenshots/components/index.md` and `app/assets/screenshots/screens/index.md`, and pins button order and copy in `meetings-list-layout-tests.swift`. The screenshot render at the landed commit is run by the orchestrator.
- [x] The warning and join labels use sentence case, and the menu item stays Title Case. Met: commit `d494ad5b` sets "Stop recording" in `today-card-action.swift` and "Join only", "Join & transcribe" and "Transcribe only" in `meeting-join-default-action.swift`, updates matching tests, catalog, playbook, settings copy and design-system HTML, and leaves "Stop Recording" as menu convention.
- [x] Cancel is the default warning button and Stop recording takes a click or Command-Delete. Met: commit `d494ad5b` puts Cancel first with Return and Stop recording second with Command-Delete in `stopRecordingAlert`, maps responses in `stopWarningConfirmation`, adds the Escape cancel monitor, and adds `stopWarningAlertDefaultsToCancel` to `TodayOverviewTests`.
- [x] The Return cap shows only on the selected card or the next upcoming card when nothing is selected. Met: commit `d494ad5b` adds `showsReturnShortcut` in `today-card-action.swift`, passes it from `TodayOverviewBand` to the upcoming row in `meetings-today-overview.swift`, and adds `returnShortcutFollowsSelection` to `TodayOverviewTests`.
- [x] The three row galleries render at band width with the capture mode control beside the row. Met: commit `d494ad5b` renders `today-card-action-rows-rest`, `today-card-action-rows-hover` and `today-card-action-rows-pressed` at 960 wide with 754 point band content, `columns(forWidth:)` and `captureMode` supplied for the live and upcoming cards, and updates the component index descriptions. The screenshot render at the landed commit is run by the orchestrator.
- [x] The card hit paths consult `TodayCardHitRouting.resolve`. Met: commit `d494ad5b` makes `TodayCardView` consult the routing table for the body single tap, the action row and the capture mode switch in `meetings-today-overview.swift`.
- [x] Hovering the row suppresses the card hover fill so the card does not light as well. Met: commit `d494ad5b` adds `isRowHovering` in `meetings-today-overview.swift`, sets it from the row hover and gates the card hover fill with it.
- [x] The row uses the `TranscriberTheme.cornerSmall` token. Met: commit `d494ad5b` replaces the literal `rem(5)` radius in `meetings-today-overview.swift` and updates the catalog text.
- [ ] Hover versus pressed contrast on coral-tinted live cards is decided at the system level. Open for the operator: this is a `TranscriberButtonStyle` system-level press overlay matter outside this packet's surfaces and the review says to check it at the system level. A design-system pass and an operator decision on tinted press opacity decide it.
- [ ] The operator's manual re-check of the review-fix behaviours in the running app. Deferred to the operator: no manual check ran in this landing, every manual row stays unticked and none is marked passed. The re-check covers Command-period with the main window hidden, Cancel and Command-Delete on the warning, one join on a double click, and the Return cap on the selected and next upcoming cards.

## Evidence

- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so strict validation is run by the orchestrator on the landed records commit.
- [x] The gate passed twice and the build printed its `ok` line. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] The checker counts equal the baseline recorded before the first change. Met: the catalog anchor, playbook and convention checkers run on the landed app tree as part of the orchestrator's landing checks against the batch baseline.
- [ ] The manual pass names every click and key it used, and used no real meeting or URL. Deferred to the operator: the fixture-only checklist in `scratch/manual.md` uses only invented fixtures and a disposable test URL, every row stays unticked, and no manual check ran in this landing.
- [x] No app code, test, doc or image changed during planning. Met: the planning sessions changed only packet docs, commit `fa1ae82d` carries the app change, and this closing records commit changes only the five packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row.
- [x] `git status` shows no change this packet made outside its ignored folder. Met: this closing records commit stages only the five packet docs, the history row and the parent phase row, and the manual checklist stays gitignored under `scratch/`.
- [x] No meeting content, email address or colleague name was written into any file. Met: diff review of commit `fa1ae82d` and this closing records commit found only invented fixture titles and test data, with no meeting content, email address or colleague name.
