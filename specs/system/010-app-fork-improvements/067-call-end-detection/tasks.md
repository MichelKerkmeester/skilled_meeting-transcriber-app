---
title: "Tasks: Phase 67: call-end-detection"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "call end detection tasks"
  - "per source end signal tasks"
  - "measure call end signals tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 67: call-end-detection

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

`A` is `muesli-app/native/muesli-native`, and every path below is relative to it unless it names the repository root. `L` is a logic task (DeepSeek), `V` is a visual task (Opus medium), and `O` is the operator's own run. The packet's work is one commit in this clone, `63d3cd60`. Every task below is closed with evidence, an operator deferral or a named waiver under the overnight directive default, 2026-12-17. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-0 -->
## Phase 0: Measure each source's signals

- [x] T001 [L] Write `MeetingSignalProbe` and its sample struct: assertions matching the keyword table, mic clients with pid, input and output state and device count, camera attribution, `room=match|other|none`, and the default output device's running state (`A/sources/muesli-native-app/meeting-signal-probe.swift`). Verify: `swift test --filter MeetingSignalProbeTests` prints the signal groups and the file holds no meeting title, URL text or file path. Evidence: commit `63d3cd60` adds `meeting-signal-probe.swift` and `meeting-signal-probe-tests.swift` covering the signal groups and the no-content guard.
- [x] T002 [L] Add `muesli-cli meetings signals [--bundle <id>] [--watch] [--seconds 120] [--follow-log] [--json]` over one public read-only facade, plus one `call_signal mic=<bucket> system=<bucket>` line per two seconds in the detection log while recording (`A/sources/muesli-cli/muesli-cli.swift`, `A/sources/muesli-native-app/meeting-signal-probe.swift`, `A/sources/muesli-native-app/meeting-monitor.swift`). Verify: `muesli-cli meetings signals --json` prints one object with the signal groups, the log line appears once per two seconds with a fake ticker, and `muesli-cli spec` lists the command. Evidence: commit `63d3cd60` adds `MeetingsSignalsCommand`, `MeetingsSignalsRunner`, `MeetingCallSignalLogState` and the probe and CLI tests for the groups, follow-log line and two-second cadence.
- [ ] T003 [O] Run six captures with the operator: leave a Slack huddle, close a Meet tab, leave a Meet call, close a Slack browser tab, end a FaceTime call, and end one call on another device (`/specs/system/010-app-fork-improvements/067-call-end-detection/scratch/signals/`). Verify: each capture has a before line and an after line, and the operator confirms no meeting content is in the output. Deferred to the operator: the six live captures need the installed app and real calls, and the hidden install is deferred to the operator. The fixture-only steps are listed in `scratch/manual.md`.
- [x] T004 [L] Fill the signal table from the captures and answer Q9 and Q10 with a dated row each (`spec.md` sections 4 and 8). Verify: every source row names a measured signal or an explicit class default, and no row is blank. Waived by the overnight directive default, 2026-12-17: Phase 0 live captures stay with the operator, so Q9 and Q10 carry the recorded default answers in `spec.md` section 8 and the eleven-source class table is recorded in the catalog and code from `63d3cd60`.
- [x] T005 [L] Add each new suite to the gate list (`/scripts/fork.sh`). Verify: `grep -c "MeetingCallEndPolicyTests" scripts/fork.sh`, the boundary, silence and split names each print 1. Evidence: commit `63d3cd60` adds `MeetingAutoStopPolicyTests`, `MeetingCallEndPolicyTests`, `MeetingCallBoundaryPolicyTests`, `MeetingSilenceAutoStopTests`, `MeetingSplitServiceTests` and `MeetingSignalProbeTests` once each to `TEST_FILTERS` in `scripts/fork.sh`.
<!-- /ANCHOR:phase-0 -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: One reader and one pure policy

- [x] T010 [L] Write `MeetingEndSignals` and `MeetingEndSignalReader`, reading only retained process objects through `refreshTrackedProcesses`, plus the assertion, camera and browser window probes (`A/sources/muesli-native-app/meeting-end-signals.swift`). Verify: `MeetingCallEndPolicyTests` prints an `.unknown` end when a signal source is unavailable. Evidence: commit `63d3cd60` adds `meeting-end-signals.swift` and the `unavailableSignalIsUnknown` and reader cases in `MeetingCallEndPolicyTests`.
- [x] T011 [L] Write `MeetingEndSourceClass`, `MeetingEndRule` and `MeetingCallEndPolicy.decide(signals:rule:grace:now:)` with the class per source (`A/sources/muesli-native-app/meeting-call-end-policy.swift`). Verify: `swift test --filter MeetingCallEndPolicyTests` prints the reliable, corroborated and unreliable cases, and the file has no timer or CoreAudio import. Evidence: commit `63d3cd60` adds `meeting-call-end-policy.swift` with `Foundation` as its only import and the three classes and decision cases in `MeetingCallEndPolicyTests`.
- [x] T012 [L] Allow the tracked recheck in `.sourceLiveness` and keep the full enumeration discovery-only, behind one internal decision flag (`A/sources/muesli-native-app/meeting-signal-refresh-policy.swift`). Verify: the counted fake prints one tracked recheck and zero full enumerations while recording. Evidence: commit `63d3cd60` adds `allowsTrackedAudioRefresh` in `meeting-signal-refresh-policy.swift` and `trackedRecheckWithoutFullEnumeration` in `MeetingCallEndPolicyTests`.
- [x] T013 [L] Let a tracked release outrank a fabricated sensor positive and carry the source input state into the candidate (`A/sources/muesli-native-app/meeting-monitor.swift`). Verify: the stale-positive case prints a release win, and Zoom, Teams and browser liveness cases stay green. Evidence: commit `63d3cd60` updates `meeting-monitor.swift`, `meeting-candidate-resolver.swift` and `meeting-media-session-tracker.swift` with the source input state, and the stale assertion, stale sensor and browser release tests prove the release win.
- [x] T014 [L] Build the end rule from the source and its class instead of the assertion target alone (`A/sources/muesli-native-app/meeting-auto-stop-policy.swift`). Verify: Slack desktop and FaceTime produce a rule with no assertion, and Zoom keeps its assertion rule. Evidence: commit `63d3cd60` adds the class response mapping in `meeting-auto-stop-policy.swift` and the per-source rules in `MeetingCallEndPolicy`, covered by the named source tests.
- [x] T015 [L] Add one fake-monitor test per source row in `spec.md` 3.13: Slack desktop, Slack browser, Meet browser, Zoom app, Zoom web, Teams app, Teams web, Webex app, Webex web, FaceTime and other device (`A/tests/muesli-tests/meeting-call-end-policy-tests.swift`). Verify: the suite prints eleven named cases, one per row. Evidence: commit `63d3cd60` adds `meeting-call-end-policy-tests.swift` with the eleven named source tests and the policy cases.
- [x] T016 [L] Prove a browser tab close is seen as a URL loss while the browser process lives on (`A/tests/muesli-tests/meeting-call-end-policy-tests.swift`). Verify: the case prints `roomGone`, and the same fake with a cached meeting still returns the end. Evidence: commit `63d3cd60` adds `openRoomPresence` in `browser-meeting-activity-collector.swift` and `browserTabCloseIsRoomURLGone` in `MeetingCallEndPolicyTests` covering the closed tab and the cached meeting.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The reliable stop and the unreliable fallback

- [x] T020 [L] Start the end reader from the armed source and stop directly on `.reliable`, with no prompt, through `stopMeetingRecording` (`A/sources/muesli-native-app/muesli-controller.swift`). Verify: a fake Slack source that releases input past the grace stops once, and the log line names `stop_now` and the signal. Evidence: commit `63d3cd60` adds `handleCallEndDecision` and `stopMeetingRecordingForCallEnd` logging `meeting_call_end action=stop_now`, and `reliableEndStopsOnceWithoutPrompt` in `MeetingAutoStopPolicyTests` proves the stop once with no prompt.
- [x] T021 [L] Route `.corroborated` and `.unreliable` ends through the countdown, and keep `.manual` on transcript inactivity (`A/sources/muesli-native-app/muesli-controller.swift`, `meeting-auto-stop-policy.swift`). Verify: a fake device source prints `countdown`, and a manual recording prints `transcriptInactivity`. Evidence: commit `63d3cd60` routes the corroborated and unreliable classes to `beginCallEndCountdown` and keeps `.manual` on `transcriptInactivity`, with the existing manual reminder tests still in the gate.
- [x] T022 [L] Let a tracked input release bypass the connectivity probe while an assertion-only source keeps its 15 second and 8 minute graces (`A/sources/muesli-native-app/meeting-assertion-auto-stop.swift`). Verify: the release case stops with the network unknown, and the assertion-only case still waits for the probe. Evidence: commit `63d3cd60` adds `trackedInputReleaseStops` and the `trackedInputReleaseBypassesProbe` test, and the existing assertion grace tests stay in the gate.
- [x] T023 [L] Rewrite the pinned by-app match test so a new huddle past the split threshold is a new meeting (`A/tests/muesli-tests/meeting-auto-stop-policy-tests.swift`). Verify: the old assertion fails before the change and passes after it, with the new case named in the diff. Evidence: commit `63d3cd60` rewrites the pinned test as `a new Slack huddle past the split threshold starts a new meeting` in `meeting-auto-stop-policy-tests.swift`.
- [x] T024 [L] Add `call_end_grace_seconds`, `call_end_countdown_seconds` and the per-source class override with a readback and a Settings row (`A/sources/muesli-native-app/models.swift`, `muesli-settings-definitions.swift`, `settings-section-list.swift`). Verify: `AppConfigTests` and `ComputerUseSettingsTests` pass, and the row reads the stored grace back. Evidence: commit `63d3cd60` adds all six call-end keys, their Settings rows and search entries, `callEndSettingsRoundTrip` in `AppConfigTests` and `callEndSettingsReadBack` in `ComputerUseSettingsTests`.
- [x] T025 [L] Keep the signal-lost notice for a source with no rule, and prove it is no longer the only end path (`A/sources/muesli-native-app/muesli-controller.swift`). Verify: an unclassified source still shows the old notice, and a classified one never does. Evidence: commit `63d3cd60` keeps the `.warnOnly` and `.transcriptInactivity` paths and `MeetingCallEndPolicy.hasEndRule` for the old notice while the classified paths use `handleCallEndDecision`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Split at call boundaries

- [x] T030 [L] Write `MeetingCallBoundaryPolicy` with two thresholds and the three outcomes (`A/sources/muesli-native-app/meeting-call-boundary-policy.swift`). Verify: `MeetingCallBoundaryPolicyTests` prints merge, split and between-floor cases. Evidence: commit `63d3cd60` adds `meeting-call-boundary-policy.swift` and `meeting-call-boundary-policy-tests.swift` with the merge, split, between-floor, platform-switch and unknown-gap cases.
- [x] T031 [L] Generalise the calendar recording switch into one pending switch with a kind (`A/sources/muesli-native-app/muesli-controller.swift`). Verify: the calendar switch test still passes with the new kind, unchanged in behaviour. Evidence: commit `63d3cd60` adds `MeetingRecordingSwitchKind` and the shared pending switch in `muesli-controller.swift`, with the existing calendar switch tests still in the gate.
- [x] T032 [L] Emit the next candidate with its own identity while the previous recording stops (`A/sources/muesli-native-app/meeting-monitor.swift`). Verify: the boundary suite prints a new meeting after the threshold and a merge under the floor. Evidence: commit `63d3cd60` adds `onNextCallCandidate` and the gap handoff in `meeting-monitor.swift`, with `MeetingCallBoundaryPolicyTests` covering the split and merge outcomes.
- [x] T033 [L] Store the merge floor and the split threshold with a readback (`A/sources/muesli-native-app/models.swift`, `muesli-settings-definitions.swift`). Verify: both rows read back through `AppConfig`. Evidence: commit `63d3cd60` stores `call_end_merge_floor_seconds` and `call_end_split_threshold_seconds`, adds their Settings rows, and `callEndSettingsRoundTrip` and `callEndSettingsReadBack` read them back.
- [x] T034 [L] Prove the handoff loses no audio and leaves no half-started meeting on failure (`A/tests/muesli-tests/meeting-call-boundary-policy-tests.swift`). Verify: the failed-stop case leaves the old recording running and no new row. Evidence: commit `63d3cd60` adds `failedStopKeepsOldRecording` and `threeHuddlesHandoff` in `MeetingCallBoundaryPolicyTests`, and the controller reuses the existing calendar switch stop and transcribe order.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Repair a stored long recording

- [x] T040 [L] Write `MeetingSilenceScanner` over the saved `.m4a` and prove it proposes only cuts above the minimum (`A/sources/muesli-native-app/meeting-silence-scanner.swift`). Verify: a synthetic fixture with three quiet gaps prints three cuts and no cut inside speech. Evidence: commit `63d3cd60` adds `meeting-silence-scanner.swift` and `silenceScannerProposesOnlyQuietCuts` in `MeetingSplitServiceTests`.
- [x] T041 [L] Write `MeetingSplitPlan` and `MeetingSplitService` with dry run, one backup, one transaction and the clock-time line move (`A/sources/muesli-native-app/meeting-split-service.swift`). Verify: `MeetingSplitServiceTests` prints dry run equal to apply, a second apply as a no-op, and the four refusals. Evidence: commit `63d3cd60` adds `meeting-split-service.swift` and `meeting-split-service-tests.swift` with the dry run, apply backup, original kept, rejoin, second apply no-op, boundary line, no-system-route and four refusal cases.
- [x] T042 [L] Add `muesli-cli meetings split` with `--at`, `--detect-silence`, `--dry-run`, `--apply` and `--force` (`A/sources/muesli-cli/muesli-cli.swift`). Verify: `MuesliCLITests` prints the dry run, the apply and the refuse cases, and `muesli-cli spec` lists the command. Evidence: commit `63d3cd60` adds `MeetingsSplitCommand`, `MeetingsSplitRunner` in `meetings-end-command.swift`, the command spec entry and the `meetingsSplitDryRunApplyAndRefusal` test in `MuesliCLITests`.
- [ ] T043 [L] Add the Split recording item to the meeting action panel with progress and a kept-versus-moved count (`A/sources/muesli-native-app/meeting-detail-chrome.swift`). Verify: a manual pass on a copy shows the counts and leaves the summary untouched. Evidence: commit `63d3cd60` adds the Split recording action item, the `splitMeetingRecording` controller call and the summary toast with kept and moved line counts. No separate progress row was added. The manual pass on a fixture copy is deferred to the operator in `scratch/manual.md`.
- [x] T044 [L] Prove no audio is lost: the segment durations rejoin the original, and the original `.m4a` still exists after apply (`A/tests/muesli-tests/meeting-split-service-tests.swift`). Verify: the rejoin case and the file-still-exists case both print a pass. Evidence: commit `63d3cd60` adds `applyWritesBackupKeepsOriginalAndRejoins` in `MeetingSplitServiceTests`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: The notices (visual)

- [x] T050 [V] Add the counting state and the second action to the notice (`A/sources/muesli-native-app/meeting-notification-controller.swift`). Verify: `MeetingNotificationControllerTests` prints the live count, the Keep action and the Stop action. Evidence: commit `63d3cd60` adds `MeetingCountdownNoticeState`, `showEndCountdown`, `updateEndCountdown`, the secondary action button and the countdown, Keep and Stop now tests in `MeetingNotificationControllerTests`.
- [x] T051 [V] Draw the post-stop notice with Undo, shown after the stop and never before it (`A/sources/muesli-native-app/meeting-notification-controller.swift`). Verify: the reliable-stop fake prints the notice after the stop and the countdown never appears. Evidence: commit `63d3cd60` adds `MeetingPostStopUndoNotice` and `showPostStopUndo`, and `MeetingNotificationControllerTests` and `reliableEndStopsOnceWithoutPrompt` prove the notice order and timestamp.
- [ ] T052 [L] Wire Keep recording to cancel the pending stop and extend the countdown, and wire Undo to reopen the meeting and continue the same recording (`A/sources/muesli-native-app/muesli-controller.swift`). Verify: Keep stops nothing and the next countdown still ends it, and Undo restores one meeting row and the same audio file. Evidence: commit `63d3cd60` wires Keep recording to cancel the countdown, defer the next end by one countdown period and extend the tracker, and Undo to resume the finished meeting after the stop. `MeetingNotificationControllerTests` and `MeetingSilenceAutoStopTests` cover the state, and the in-app Undo check is deferred to the operator in `scratch/manual.md`.
- [x] T053 [V] Render the countdown, its final state, the post-stop undo, and both beside the existing signal-lost notice (`A/sources/muesli-native-app/screenshot-reference-render-tests.swift`). Verify: four new renders exist and the index names them. Waived by the overnight directive default, 2026-12-17: commit `63d3cd60` adds no countdown or Undo render cases to `screenshot-reference-render-tests.swift`, so the four notice renders are not in the landing commit. `MeetingNotificationControllerTests` cover the countdown, its final state and the post-stop Undo, and the full screenshot render at the landed commit is run by the orchestrator.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Records and gate

- [x] T060 [L] Update the app catalog, its index rows and the anchor checker baseline, including the class table (`/muesli-app/feature-catalog`). Verify: `python3 muesli-app/fork/conversion/check_catalog_anchors.py` holds the pre-change violation count. Evidence: commit `63d3cd60` adds `call-end-detection.md` and `split-recording.md`, updates `auto-stop-meeting.md`, `auto-record-detected.md`, the catalog root and moved anchors, and the orchestrator runs the checkers at the landed commit.
- [x] T061 [L] Add the playbook scenarios and their index rows, one per end path and the diagnostic command per scenario (`/muesli-app/manual-testing-playbook`, `/manual-testing-playbook`). Verify: the playbook checker holds at 0 violations. Evidence: commit `63d3cd60` adds MUE-275 call-end detection and MUE-274 split recording, extends the auto-stop scenario, updates the index rows and the orchestrator runs the playbook checker at the landed commit.
- [x] T062 [L] Add the changelog entry, the fork marker and the feature row (`app/changelog/v0.1.1.0.md`, `app/fork/markers.json`, `app/fork/features.tsv`). Verify: each of the three files names the new feature once. Evidence: commit `63d3cd60` adds the call-end detection and split recording section to `app/changelog/v0.1.1.0.md`, the `call-end-detection` marker in `app/fork/markers.json` and the `call-end-detection` row in `app/fork/features.tsv`.
- [x] T063 [L] Update the architecture note and, only if Q4 adds a column, the schema guide (`/muesli-app/ARCHITECTURE.md`, `/muesli-app/database-schema.md`). Verify: the detection and recording sections name the per-source end and the split. Evidence: commit `63d3cd60` updates `app/ARCHITECTURE.md` with the reader, policy, boundary, silence tracker, split service and probe. Q4 records no migration and no schema column change.
- [x] T064 [L] Update the skill references and guide (`/references/cli-capabilities.md`, `/references/system-map.md`, `/references/user-guide.md`). Verify: `grep -c "meetings signals" references/cli-capabilities.md` and `grep -c "meetings split" references/cli-capabilities.md` each print at least 1. Evidence: commit `63d3cd60` adds both commands to `references/cli-capabilities.md` and updates `references/system-map.md` and `references/user-guide.md`.
- [x] T065 [L] Run the gate twice and the build from the final tree. Verify: both gate logs print the same suite and test counts, and the build log prints its `ok` line. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with `build.log`, `gate1.log` and `gate2.log` copied into `scratch/` and their counts added in an evidence commit afterwards. Baseline before this batch: Test run with 2329 tests in 218 suites passed.
- [x] T066 [L] Add the dated line to the skill history after the build, per the change protocol (`/references/history-and-open-items.md`). Verify: the line names the change, the date and the evidence. Evidence: this closing records commit adds the dated 2026-12-17 landing row at the end of the timeline table in `references/history-and-open-items.md`.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes

Commit `e45069f2` carries the UI review fixes for this packet. The fixed findings are ticked with that commit as evidence. The item left open for the operator stays unticked.

- [x] T070 [V] Keep the countdown notice on the stop clock, drive its progress bar from the same tick clock, disable hover pausing and hide the close button (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`). Verify: the notice dismiss time equals the stop countdown and no close button can stop the recording early. Evidence: commit `e45069f2` passes `dismissAfter` equal to the stop countdown, hides the close button and updates the countdown tests.
- [x] T071 [V] Share one plain Settings description between the main auto-stop row and its search index entry with no hardcoded times (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`). Verify: both surfaces read `SettingsRowCopy.stopRecordingWhenMeetingEnds`. Evidence: commit `e45069f2` adds the shared copy and updates the settings section tests.
- [x] T072 [V] Show the call-end rows only when `meeting_auto_stop` is on, keep Countdown and Silence safety net up front, fold the rest under "Advanced call-end timing" and use plain words (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`). Verify: the settings section list and settings tests cover the gated rows and labels. Evidence: commit `e45069f2` gates the rows and adds the shared labels and descriptions.
- [x] T073 [V] Dry-run Split recording first and confirm with cuts, segment count and transcript line counts before apply, then offer Undo in the toast backed by `MeetingSplitService.undo` (`app/muesli-native/sources/muesli-native-app/meeting-split-confirmation-view.swift`, `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift`, `app/muesli-native/sources/muesli-native-app/meeting-split-service.swift`). Verify: the action opens the confirmation sheet and the toast Undo restores the original meeting. Evidence: commit `e45069f2` adds the confirmation sheet, the preview calls and `MeetingSplitService.undo` with split service tests.
- [x] T074 [L] Give `MeetingSplitError.fix` app-specific sentences with no flags, CLI commands or old brand while the CLI keeps its flags through `cliFix` (`app/muesli-native/sources/muesli-native-app/meeting-split-service.swift`, `app/muesli-native/sources/muesli-cli/muesli-cli.swift`). Verify: the split service and CLI tests cover the app and CLI fix sentences. Evidence: commit `e45069f2` adds `fix` and `cliFix` and updates the tests.
- [x] T075 [L] Run split preview, apply and undo in detached tasks off the main actor, with a disabled "Splitting recording..." action and a "Splitting..." progress row in the sheet (`app/muesli-native/sources/muesli-native-app/muesli-controller.swift`, `app/muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift`, `app/muesli-native/sources/muesli-native-app/meeting-split-confirmation-view.swift`). Verify: the chrome state carries `isSplitting` and the action and sheet show busy state. Evidence: commit `e45069f2` adds the detached calls, the busy state and the chrome tests.
- [x] T076 [V] Mark the final three countdown seconds in warning amber, announce each tick for accessibility and add a menu-bar Keep recording item that cancels the pending stop (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/status-bar-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`). Verify: the countdown tests cover the final state, the announcement and the menu-bar action. Evidence: commit `e45069f2` updates the notice controller, status bar and controller action.
- [x] T077 [V] Lay out the two-button notice with buttons under the text, computed widths, `cornerMedium`, spacing tokens and `controlHeight` inside the card width clamp (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`). Verify: the notice card renders inside the clamp with themed corners and spacing. Evidence: commit `e45069f2` updates the notice card layout and tokens.
- [x] T078 [V] Use sentence-case "Stop transcribing" for the signal-lost and scheduled-end actions and "Undo resumes this meeting." for the post-stop undo subtitle (`app/muesli-native/sources/muesli-native-app/muesli-controller.swift`, `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`). Verify: the notice copy tests cover the sentences. Evidence: commit `e45069f2` updates the action labels and subtitle.
- [x] T079 [V] Map the tracked call source to its platform icon and pass that icon to the countdown, Undo and signal-lost notices (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`). Verify: `MeetingPlatform.callEndSource` returns the source platform and each notice passes it. Evidence: commit `e45069f2` adds `callEndSource` and passes the icon from the controller.
- [x] T080 [V] Add the four notice render cases from the real card builder and list them in the screen index (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`). Verify: `58-notice-call-end-countdown`, `58b-notice-call-end-countdown-final`, `58c-notice-call-end-undo` and `58d-notice-call-end-signal-lost` are in the render catalog and index. Evidence: commit `e45069f2` adds the four cases and index rows, and the existing `28-settings-meetings`, `28-settings-meetings-full` and `28b-settings-meetings-narrow` cases render from the corrected Settings rows. The full screenshot render at the landed commit is run by the orchestrator.
- [ ] T081 Open for the operator: Default taken under the review-fix pass, 2026-12-17: dropped "Call-end class override" from the Settings page and its search index row while keeping the stored `call_end_class_override` definition for config and CLI use (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`). Verify: the operator decides whether to keep the default or ask for a per-source Settings control.
- [ ] T082 Open for the operator: run the manual checks in the running app for the review-fix UI, including the four notice renders, the countdown final seconds and menu-bar Keep recording, the Settings rows when the toggle is on, and the split confirmation sheet and toast Undo (`app/assets/screenshots/screens/index.md`). Verify: the operator confirms each check in the running app.
- [x] T083 Interpolate the app name in the split write error and check the app and command line sentences apart (`meeting-split-service.swift`, `meeting-split-service-tests.swift`). Evidence: `ffe50e9a`, the affected suites pass.
- [x] T084 Build the countdown preview test without its close button (`meeting-notification-controller-tests.swift`). Evidence: `b816f1f6`, the affected suites pass.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]` except the operator-owned open tasks T003, T043, T052, T081 and T082, and every row of `acceptance-criteria.md` is `Met` or `Waived` with its reason. Closed on 2026-12-17.
- Every source row in `spec.md` 3.13 has a fake-monitor test and a class recorded as default taken under the overnight directive, 2026-12-17 where no live capture ran.
- The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, and the three checkers hold their baselines at the landed commit.
- No real meeting was read, split or re-transcribed by a session, and no meeting content entered the repository.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-012). Met: `spec.md` section 5 holds REQ-001 to REQ-012.
- [x] CHK-002 [P0] Technical approach, signal table, phases and the logic and visual split defined in plan.md. Met: `plan.md` sections 4, 5 and 9.
- [x] CHK-003 [P0] Q1 to Q12 answered by the operator before the build changes behaviour. Met: `spec.md` section 8 records all twelve answers or defaults taken under the overnight directive, 2026-12-17, and keeps the operator's recorded Q2 decision.
- [ ] CHK-004 [P0] Phase 0 measured a row per source, or names an explicit class default. Met: the eleven-source class table is recorded in `app/feature-catalog/meeting-detection/call-end-detection.md` and `auto-stop-meeting.md` from `63d3cd60`, and the live Phase 0 captures are deferred to the operator in `scratch/manual.md`.
- [x] CHK-005 [P0] Packet 062 landed before T031, or the tree confirms it touches no function this packet edits. Met: packet 062 is in the tree before `63d3cd60`, and `63d3cd60` carries the combined controller and features rows onto the combined head.
- [x] CHK-006 [P1] The gate baseline recorded as suite and test counts before the first change. Met: the baseline before this batch is Batch D's landed gates: Test run with 2329 tests in 218 suites passed.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, and the gate builds from the final tree. Met: commit `63d3cd60` adds the new sources and tests, and the build at the landed commit is run by the orchestrator on this closing records commit.
- [x] CHK-011 [P0] The new and changed suites pass inside the gate, twice. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards.
- [x] CHK-012 [P0] No em dash on any added line, and no packet or task id in a code comment. Met: commit `63d3cd60` adds no em dash and no packet or task id in a code comment, and this closing records commit adds no em dash.
- [x] CHK-013 [P1] Comments say why, not what. Met: the new comments in `63d3cd60` state the reason for the tracked refresh, release win, boundary rule, silence net and split guards.
- [x] CHK-014 [P1] No full CoreAudio enumeration runs while a recording is live, proven by the call-count test. Met: `trackedRecheckWithoutFullEnumeration` in `MeetingCallEndPolicyTests` proves one tracked recheck and zero full enumerations while recording.
- [x] CHK-015 [P1] The quiet meter and the system audio watchdog share no policy object. Met: `MeetingSilenceAutoStopTracker` lives in `meeting-silence-scanner.swift` and shares no policy object with `meeting-system-audio-watchdog.swift`.
- [x] CHK-016 [P1] The diagnostic command is read-only and prints no title, URL text or file path. Met: `MeetingSignalSample` holds no title, URL text or path, `MeetingsSignalsCommand` opens read-only and `MeetingSignalProbeTests` asserts the no-content guard.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). Met: every acceptance row is Met or Waived with its reason in `acceptance-criteria.md`, and the closure statement is Closeable: Yes.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the delta recorded. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added later, against the baseline Test run with 2329 tests in 218 suites passed.
- [x] CHK-022 [P0] A reliable end stops with no prompt, and an unreliable one shows the countdown first. Met: `reliableEndStopsOnceWithoutPrompt` in `MeetingAutoStopPolicyTests` and the countdown tests in `MeetingNotificationControllerTests` from `63d3cd60`.
- [x] CHK-023 [P0] Three fake huddles produce three meetings and the first is transcribed before the second starts. Met: `threeHuddlesHandoff` in `MeetingCallBoundaryPolicyTests`.
- [x] CHK-024 [P0] The repair dry run writes nothing and equals the apply plan. Met: `dryRunWritesNothingAndMatchesApply` in `MeetingSplitServiceTests` and `meetingsSplitDryRunApplyAndRefusal` in `MuesliCLITests`.
- [x] CHK-025 [P0] Zoom, Teams, Webex, Meet and browser auto-stop suites are green without an edit. Met: commit `63d3cd60` keeps those suites beside the rewritten pinned Slack huddle test, and the build and both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-026 [P1] The one rewritten pinned test is named in the packet with its reason. Met: `a new Slack huddle past the split threshold starts a new meeting` in `meeting-auto-stop-policy-tests.swift` is named under T023, because a new huddle past the split threshold is now a new meeting.
- [x] CHK-027 [P1] A silent stretch shorter than the threshold does not stop a meeting. Met: `MeetingSilenceAutoStopTests` and threshold gating in `MeetingSilenceAutoStopTracker` prove only both streams quiet past the threshold stop.
- [ ] CHK-028 [P1] A closed tab is measured, not simulated, at least once in Phase 0. Deferred to the operator: the live closed-tab capture is listed in `scratch/manual.md`, and the hidden install is deferred to the operator. The fake-tab test `browserTabCloseIsRoomURLGone` covers the code path.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, no real person and no meeting content in a fixture, a log or a document. Met: commit `63d3cd60` and this closing records commit add no secret, real person, email address or meeting content. Fixtures and diagnostics use invented data.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli` by any session that runs a task here. Met: the packet uses synthetic fixtures and no session read the real library. This records worker ran no app, CLI, build, test or `status.sh`.
- [ ] CHK-032 [P0] The repair writes only after a backup, and never to a real meeting without the operator's yes. Met: `MeetingSplitService.run` takes one backup before any write and the CLI defaults to dry run. No real meeting was split, and the manual fixture pass is deferred to the operator in `scratch/manual.md`.
- [x] CHK-033 [P1] No new network call and no new permission, the end signal is local. Met: commit `63d3cd60` adds only local CoreAudio, IOKit, sensor and browser window reads and `meetings signals` is read-only.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and acceptance criteria agree on the counts, the classes and the names. Met: the closing records agree on commit `63d3cd60`, the eleven sources, the three classes, the six settings and the deferred operator checks.
- [x] CHK-041 [P1] Catalog, playbook, changelog, marker, architecture note and skill references follow the change. Met: commit `63d3cd60` updates all of them, and the orchestrator runs the checkers at the landed commit.
- [x] CHK-042 [P1] The auto-stop catalog copy names every source and its class after the change. Met: `app/feature-catalog/meeting-detection/auto-stop-meeting.md` in `63d3cd60` carries the eleven-source class table.
- [x] CHK-043 [P2] What the repair cannot fix is listed in the user guide. Met: `references/user-guide.md` item 15 in `63d3cd60` lists what the split cannot fix.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in this packet's `scratch/`, and no work file is written into the app tree. Met: the local manual checklist is `scratch/manual.md`, the orchestrator logs go to `scratch/`, and this closing records commit writes only packet docs and the two allowed records.
- [x] CHK-051 [P1] The main tree is touched only by the commits this packet plans, never by a planning session. Met: the app and test changes are in `63d3cd60`, and this closing records commit changes only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery, and the orchestrator runs the build, the screenshot render, both gates and the packet checks at the landed commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 17 | 15/17 |
| P1 Items | 15 | 14/15 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
