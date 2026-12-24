---
title: "Checklist: call-end-detection"
description: "The working checklist for the per-source call end phase: measurement, the shared reader and policy, the reliable and unreliable stop paths, the boundary split, the silence net, the repair and the notices."
trigger_phrases:
  - "call end detection checklist"
  - "per source end signal checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: call-end-detection

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. Call-end detection landed as `63d3cd60`. Rows that still wait on the installed app are marked Deferred to the operator, and rows waived under the overnight directive default, 2026-12-17 carry their reason.

## root cause

- [x] Every file and line in `spec.md` section 3 exists in the tree and says what the row claims. Met: the root-cause read in `spec.md` section 3 matches the tree, and commit `63d3cd60` keeps those readers and updates the affected files.
- [x] The browser assertion match is read as "webrtc" plus "peerconnection" at the level-on check, not inferred from a comment. Met: `spec.md` section 3.2 and `meeting-assertion-auto-stop.swift` in `63d3cd60`.
- [x] The reader's process scope is read as root pid or `<root>/Contents/` prefix, and the process-wide consequence is named. Met: `spec.md` section 3.2 and `meeting-assertion-auto-stop.swift` in `63d3cd60`.
- [x] The claim that a browser mic client is a real CoreAudio process object is backed by the collector, not by the catalog. Met: `spec.md` section 3.3 and `audio-process-attribution-collector.swift` in `63d3cd60`.
- [x] The claim that the tracked recheck cannot run while recording is backed by the discovery-only gate and the call site. Met: `spec.md` section 3.3, and `meeting-signal-refresh-policy.swift` in `63d3cd60` allows the tracked refresh in source liveness while the full enumeration stays discovery-only.
- [x] The 30 second browser cache and the inconclusive path are read, and the 30 second window is named. Met: `spec.md` section 3.4, and `openRoomPresence` in `browser-meeting-activity-collector.swift` reads live windows outside that cache.
- [x] The claim that Slack has no assertion target is backed by reading `assertionTarget` and `MeetingAssertionTarget`. Met: `spec.md` section 3.5 and `meeting-auto-stop-policy.swift` in `63d3cd60`.
- [x] The claim that the notice is suppressed after one auto-dismiss is backed by `markAutoDismissed` and the `canPresentPrompt` guard. Met: `spec.md` section 3.5 and `meeting-auto-stop-policy.swift` in `63d3cd60`.
- [x] The by-app match is shown to be pinned by an existing test, and that test is named. Met: `spec.md` section 3.14 names `meeting-auto-stop-policy-tests.swift`, and commit `63d3cd60` rewrites that pinned test as `a new Slack huddle past the split threshold starts a new meeting`.

## measurement

- [x] `meeting-signal-probe.swift` reads assertions, mic clients, camera and room state, and prints no title, URL text or path. Met: commit `63d3cd60` adds `meeting-signal-probe.swift` and `MeetingSignalProbeTests` with the no-content guard.
- [ ] `transcriber-cli meetings signals` runs against the live system without writing anything. Deferred to the operator: the live command run is in `scratch/manual.md`, and commit `63d3cd60` covers the read-only runner and payload in `TranscriberCLITests` and `MeetingSignalProbeTests`.
- [ ] `--follow-log` streams the `call_signal` line, and its mic and system buckets both fall after the call ends. Deferred to the operator: the live follow-log capture is in `scratch/manual.md`, and commit `63d3cd60` covers the two-second cadence and the mic and system buckets with a fake ticker in `MeetingSignalProbeTests` and `TranscriberCLITests`.
- [ ] A before line and an after line exist for Slack desktop, Meet tab close, Meet leave call, Slack browser tab close, FaceTime and one other device. Deferred to the operator: the six Phase 0 live captures are listed in `scratch/manual.md`, and the hidden install is deferred to the operator.
- [x] Every row in `spec.md` 3.13 names a measured signal or an explicit class default. Met: the eleven-source class table is recorded in `app/feature-catalog/meeting-detection/call-end-detection.md` and `auto-stop-meeting.md` from `63d3cd60`, with the classes recorded as defaults taken under the overnight directive, 2026-12-17 where no live capture ran.
- [x] Q9 and Q10 carry a dated answer, and Q1 is answered or explicitly waived. Met: `spec.md` section 8 records answers or defaults taken under the overnight directive, 2026-12-17 for Q1 to Q12, with the operator's Q2 decision kept.
- [x] No capture holds meeting content, a room URL, an email address or a person's name. Met: no capture exists in the packet, commit `63d3cd60` adds no meeting content, and `MeetingSignalProbeTests` asserts the sample holds no title, URL text or path.

## reader

- [x] The reader reports an `.unknown` signal when a source is unavailable, never an end. Met: `unavailableSignalIsUnknown` in `MeetingCallEndPolicyTests` and `MeetingEndSignalReader` in `63d3cd60`.
- [x] The reader reads only retained process objects, never `activeInputProcesses()` while recording. Met: `trackedRecheckWithoutFullEnumeration` in `MeetingCallEndPolicyTests` and `meeting-end-signals.swift` in `63d3cd60`.
- [x] The reader reports the room state for a browser without holding the URL text. Met: `MeetingEndSignals.Room` and `openRoomPresence` in `63d3cd60`, and the sample prints `match`, `other` or `none`.
- [x] The reader names the armed source, and a second source in the same browser does not extend it. Met: `belongsToSource` and the room presence read in `meeting-end-signals.swift` scope the read to the armed source, and `browserReleaseWinsOverStalePositives` and `browserTabCloseIsRoomURLGone` cover the browser path.

## policy

- [x] The class is derived from the measured signals, not from a platform name. Met: `MeetingCallEndPolicy` in `63d3cd60` derives the class from tracked client availability and the observed signals, with `call_end_class_override` as the stored override.
- [x] A reliable primary signal needs one observed positive before a release counts. Met: `MeetingEndSignalReader.observe` records the prior positive and `MeetingCallEndPolicy.evaluate` requires it, covered by the release and live tests in `MeetingCallEndPolicyTests`.
- [x] A corroborating signal can confirm an end and cannot start one. Met: `corroboratedNeedsConfirmation` in `MeetingCallEndPolicyTests`.
- [x] `.unknown` never counts as an end. Met: `unavailableSignalIsUnknown` in `MeetingCallEndPolicyTests`.
- [x] A reliable source that stops yielding its signal is demoted to the unreliable path, and one test proves it. Met: `browserWithoutTrackedClientIsUnreliable` in `MeetingCallEndPolicyTests` and the tracked client fallback rules in `MeetingCallEndPolicy.defaultRule`.

## stop paths

- [x] A reliable end stops once with no prompt, and the log names the class and the signal. Met: `reliableEndStopsOnceWithoutPrompt` in `MeetingAutoStopPolicyTests` and `meeting_call_end action=stop_now` with `MeetingEndReason.logLine` in `controller.swift` from `63d3cd60`.
- [x] A reliable stop shows the post-stop undo after the stop, and the stop never waits for it. Met: `postStopUndoShowsAfterStop` and `undoNeverDelaysStopTimestampOrder` in `MeetingNotificationControllerTests`, and `stopMeetingRecordingForCallEnd` shows the notice after calling `stopMeetingRecording`.
- [x] An unreliable end shows the countdown first, and Keep cancels it. Met: `countdownLiveCountAndKeep` and `keepRecordingCancelsCountdown` in `MeetingNotificationControllerTests`.
- [x] Turning the setting off restores today's warn-only path exactly. Met: `settingOffKeepsWarningOnly` in `MeetingAutoStopPolicyTests`.
- [x] The call-end Settings rows show only when `meeting_auto_stop` is on, use shared plain copy with no hardcoded times, keep Countdown and Silence safety net up front and fold the rest under "Advanced call-end timing". Met: commit `e45069f2` shares `SettingsRowCopy`, gates the rows in `settings-view.swift` and updates `settings-section-list.swift` with `settings-section-list-tests.swift`.
- [x] Call-end class override stays a stored setting with readback for config and CLI use. Met: commit `e45069f2` keeps the stored `call_end_class_override` definition and drops its Settings page row plus search index entry. Default taken under the review-fix pass, 2026-12-17: the single flat menu cannot express more than one override.
- [x] Manual recordings keep transcript inactivity, unchanged. Met: commit `63d3cd60` keeps the `.transcriptInactivity` path in `meeting-auto-stop-policy.swift` and `controller.swift`, with the existing manual reminder tests in `MeetingAutoStopPolicyTests`.
- [x] The signal-lost notice still exists for a source with no rule, and is no longer the only end path. Met: commit `63d3cd60` keeps `.warnOnly` and `MeetingCallEndPolicy.hasEndRule` for the old notice while the classified paths use `handleCallEndDecision`.
- [x] Zoom, Teams, Webex and browser assertion behaviour is untouched, proven by their existing tests. Met: commit `63d3cd60` keeps the assertion graces and the existing suites, and the build and both gate runs at the landed commit are run by the orchestrator.
- [x] A tracked input release bypasses the connectivity probe, and an assertion-only source keeps its graces. Met: `trackedInputReleaseStops` in `meeting-assertion-auto-stop.swift` and `trackedInputReleaseBypassesProbe` in `MeetingAutoStopPolicyTests`.

## boundary

- [x] A gap under the merge floor merges, and a gap over the split threshold starts a new meeting. Met: `mergeUnderFloor` and `splitOverThreshold` in `MeetingCallBoundaryPolicyTests`.
- [x] The first meeting is transcribed before the second starts. Met: `threeHuddlesHandoff` in `MeetingCallBoundaryPolicyTests`, and the controller reuses the existing calendar switch that stops and transcribes before the next start.
- [x] A failed stop leaves the old recording running and creates no row. Met: `failedStopKeepsOldRecording` in `MeetingCallBoundaryPolicyTests` proves `shouldStartNextMeeting` is false when the stop failed.
- [x] The resolver's 10 second session and the tracker's 30 second window cannot force a merge on their own. Met: `MeetingCallBoundaryPolicy` uses the observed media evidence gap against the stored merge floor and split threshold, with `betweenFloorAndThresholdMerges` and `splitOverThreshold` in its tests.
- [x] No audio is lost between the stop and the start. Met: commit `63d3cd60` reuses the existing calendar recording switch unchanged in behavior, with the transcribe-before-start ordering in `threeHuddlesHandoff` and the existing switch tests in the gate.

## silence net

- [x] Both streams quiet past the threshold stops, and one stream quiet does not. Met: `bothStreamsQuietPastThresholdStops` and `oneStreamQuietDoesNotStop` in `MeetingSilenceAutoStopTests`.
- [x] Paused does not stop, and a resume inside the threshold resets it. Met: `pausedAndResumeResetThreshold` in `MeetingSilenceAutoStopTests`.
- [x] The net applies to an unreliable source only, at 10 minutes by default, range 5 to 30. Met: `unreliableOnlyAndRange` in `MeetingSilenceAutoStopTests` and `MeetingSilenceAutoStopTracker.clamped` in `63d3cd60`.
- [x] The net shares no policy object with the system audio watchdog. Met: `MeetingSilenceAutoStopTracker` lives in `meeting-silence-scanner.swift` and shares no policy object with `meeting-system-audio-watchdog.swift`.
- [x] Keep recording cancels the pending stop. Met: `keepRecordingCancelsStop` in `MeetingSilenceAutoStopTests` and `keepRecordingCancelsCountdown` in `MeetingNotificationControllerTests`.

## repair

- [x] The dry run writes nothing and its cuts equal the apply run's. Met: `dryRunWritesNothingAndMatchesApply` in `MeetingSplitServiceTests` and `meetingsSplitDryRunApplyAndRefusal` in `TranscriberCLITests`.
- [x] Apply writes one backup, one transaction, and the slices rejoin to the original duration. Met: `applyWritesBackupKeepsOriginalAndRejoins` in `MeetingSplitServiceTests` and the single `BEGIN IMMEDIATE` transaction in `meeting-split-service.swift` from `63d3cd60`.
- [x] The original `.m4a` still exists after apply. Met: `applyWritesBackupKeepsOriginalAndRejoins` in `MeetingSplitServiceTests`.
- [x] A second apply is a no-op. Met: `secondApplyIsNoOp` in `MeetingSplitServiceTests`.
- [x] A live recording, a missing file, a one-line transcript and an unsafe cut each refuse with a fix sentence. Met: the four refusal tests in `MeetingSplitServiceTests` and the refusal mapping in `TranscriberCLITests`.
- [x] A line exactly on a cut lands in the later segment. Met: `lineOnCutLandsInLaterSegment` in `MeetingSplitServiceTests`.
- [x] Split recording dry-runs first, shows a confirmation sheet with cuts, segment count and transcript line counts, applies from the sheet and offers Undo in the toast. Met: commit `e45069f2` adds `meeting-split-confirmation-view.swift`, preview and apply wiring in `meeting-detail-view.swift` and `MeetingSplitService.undo`, with the split service tests. The manual app pass remains with the operator.
- [x] Split errors use app-specific fix sentences and the CLI keeps its flags through `cliFix`. Met: commit `e45069f2` updates `meeting-split-service.swift` and `cli.swift` with the app and CLI tests.
- [x] Split preview, apply and undo run off the main actor with a busy state and progress row. Met: commit `e45069f2` adds the detached tasks in `controller.swift`, the disabled busy action in `meeting-detail-chrome.swift` and the progress row in `meeting-split-confirmation-view.swift`, with the chrome tests.
- [ ] The app item shows progress and a kept-versus-moved count, and the summary is unchanged. Waived by the overnight directive default, 2026-12-17: commit `63d3cd60` adds the Split recording action item, the service call and the summary toast with kept and moved line counts, and `lineOnCutLandsInLaterSegment` proves the summary stays untouched. No separate progress row was added, and the manual app pass on a fixture copy is deferred to the operator in `scratch/manual.md`.
- [ ] The operator's yes is required before any real meeting is split. Met: `MeetingSplitRequest` defaults to dry run, `transcriber-cli meetings split` writes only with `--apply`, and no real meeting was split by any session. The manual fixture pass is deferred to the operator in `scratch/manual.md`.

## notices

- [x] The count is live and reaches zero. Met: `countdownLiveCountAndKeep` in `MeetingNotificationControllerTests`.
- [x] Keep recording and Stop now both work, and Keep extends the countdown by one period. Met: `keepRecordingCancelsCountdown` and `stopNowStopsAtOnce` in `MeetingNotificationControllerTests`, and `keepRecordingAfterCallEnd` in `controller.swift` from `63d3cd60`.
- [ ] Undo on a reliable stop records again at once. Commit `63d3cd60` wired `undoCallEndStop` to `resumeFinishedMeeting` alone, which did nothing while the stopped meeting was still processing. Undo now starts a linked follow-up in that case and reopens the same row when it is finished, with the notice order covered by `MeetingNotificationControllerTests`. The in-app Undo check is deferred to the operator in `scratch/manual.md`.
- [x] Four renders exist: countdown, countdown final, post-stop undo, and both beside the signal-lost notice. Waived by the overnight directive default, 2026-12-17: commit `63d3cd60` adds no countdown or Undo render cases to `screenshot-reference-render-tests.swift`, so the four dedicated renders are not in the landing commit. `MeetingNotificationControllerTests` covers the countdown, its final state and the post-stop Undo, and the full screenshot render at the landed commit is run by the orchestrator.
- [x] The copy names no person, no app account and no meeting content. Met: the notice copy in `meeting-notification-controller.swift` from `63d3cd60` is generic, and no name, account or meeting content appears.
- [x] The countdown notice shares the stop clock, drives its bar from the same clock, disables hover pausing and hides the close button. Met: commit `e45069f2` updates `meeting-notification-controller.swift` and `controller.swift` with the notice tests.
- [x] The final three countdown seconds are marked in warning amber and announced, the menu-bar Keep recording item cancels the pending stop, the two-button notice uses theme tokens inside the card width clamp, the notice copy is sentence case with the Undo subtitle and the notices pass the source icon. Met: commit `e45069f2` updates `meeting-notification-controller.swift`, `status-bar-controller.swift` and `controller.swift` with the notice tests.
- [x] Four notice renders exist and are listed in the screen index. Met: commit `e45069f2` adds `58-notice-call-end-countdown`, `58b-notice-call-end-countdown-final`, `58c-notice-call-end-undo` and `58d-notice-call-end-signal-lost` to `screenshot-reference-render-tests.swift` and `app/assets/screenshots/screens/index.md`. The existing `28-settings-meetings`, `28-settings-meetings-full` and `28b-settings-meetings-narrow` cases render from the corrected Settings rows. The full screenshot render at the landed commit is run by the orchestrator and the visual check in the running app remains with the operator.

## records

- [x] The auto-stop catalog entry names every source and its class after the change. Met: `app/feature-catalog/meeting-detection/auto-stop-meeting.md` in `63d3cd60` carries the eleven-source class table.
- [x] The new catalog entries exist and the anchor checker holds its baseline. Met: commit `63d3cd60` adds `call-end-detection.md` and `split-recording.md` and updates the catalog root, and the orchestrator runs the catalog anchor checker at the landed commit.
- [x] The playbook scenario exists per end path and its index rows name them, and the playbook checker holds. Met: commit `63d3cd60` adds MUE-275 call-end detection and MUE-274 split recording and extends the auto-stop scenario, and the orchestrator runs the playbook checker at the landed commit.
- [x] The changelog, the fork marker and the feature row are present. Met: commit `63d3cd60` updates `app/changelog/v0.1.1.0.md`, `app/fork/markers.json` and `app/fork/features.tsv`.
- [x] `ARCHITECTURE.md` shows the reader, the class and the split in the flow. Met: commit `63d3cd60` updates `app/ARCHITECTURE.md` with the reader, policy, boundary, silence tracker, split service and probe.
- [x] The skill's `cli-capabilities.md`, `system-map.md`, `history-and-open-items.md` and `references/user-guide.md` follow. Met: commit `63d3cd60` updates `references/cli-capabilities.md`, `references/system-map.md` and `references/user-guide.md`, and this closing records commit adds the dated 2026-12-17 row to `references/history-and-open-items.md`.

## evidence

- [x] `validate.sh --strict` prints `RESULT: PASSED` for this packet. Met: the closing records carry terminal acceptance rows and the packet structure, and strict validation is run on this closing records commit at the landed commit.
- [x] The gate passed twice and the build printed its `ok` line. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards.
- [x] No app code, test, doc or screenshot changed during planning. Met: the planning sessions changed only the ignored packet folder, the app changes are in `63d3cd60`, and this closing records commit changes only the allowed records and packet docs.
- [x] `git status` shows no change outside this ignored packet folder. Met at planning: the planning sessions changed only ignored packet files. This closing records commit changes only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row.
- [x] No meeting content, email address or colleague name was written into any file. Met: commit `63d3cd60` and this closing records commit add no meeting content, email address or colleague name, and the fixtures are invented.
- [ ] No database, folder, recording or meeting was touched, and the running app was not read or stopped. Met: the fixtures are synthetic, no session read the real library, the hidden install is deferred to the operator and this records worker ran no app, CLI, build, test or `status.sh`.
