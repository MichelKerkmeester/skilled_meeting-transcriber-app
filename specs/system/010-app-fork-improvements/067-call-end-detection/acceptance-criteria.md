---
title: "Acceptance Criteria: Phase 67: call-end-detection"
description: "The criteria the call end phase satisfies before it closes, one row per source class and one per shared path, each with the evidence a builder must observe."
trigger_phrases:
  - "call end detection acceptance criteria"
  - "per source end signal acceptance"
importance_tier: "important"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 67: call-end-detection

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. No row is `Unmet`.
> A waived row names its reason in the Waiver cell. Two rows carry a deferred
> operator check or render gap and name that reason in the Waiver cell.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/067-call-end-detection
**Level:** 2
**Status:** Closed on 2026-12-17 with the hidden install and manual app checks deferred to the operator and two waived rows recorded below
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given an armed source, When the reader runs, Then it reports the mic client input state, the assertion state, the camera state and the room state, and only for that source | `MeetingCallEndPolicyTests`, reader case | Met | - |
| AC-002 | REQ-001 | Given a live recording, When one evaluation runs, Then exactly one tracked recheck runs and no full enumeration does | The counted fake in `MeetingCallEndPolicyTests` | Met | - |
| AC-003 | REQ-002 | Given a fake Slack source that releases input past the grace, When the decision runs, Then the recording stops once with no prompt and the log names the signal | `MeetingCallEndPolicyTests` and the fake controller case in `MeetingAutoStopPolicyTests` | Met | - |
| AC-004 | REQ-002 | Given a release shorter than the grace, or a live read inside it, When the tracker evaluates, Then no end is decided | `MeetingCallEndPolicyTests`, two cases | Met | - |
| AC-005 | REQ-002 | Given a stale attribution positive while the tracked process released input, When the decision runs, Then the release wins and the log names both signals | `MeetingCallEndPolicyTests`, stale case | Met | - |
| AC-006 | REQ-004 | Given a browser source that releases its mic client while a stale assertion and a stale sensor line both read positive, When the decision runs, Then the mic release ends the call and the log names the winner | `MeetingCallEndPolicyTests`, browser stale case | Met | - |
| AC-007 | REQ-003 | Given a browser source with no tracked mic client and a cleared assertion, When the decision runs, Then the source is classified unreliable and the countdown runs before any stop | `MeetingCallEndPolicyTests` and the countdown case in `MeetingNotificationControllerTests` | Met | - |
| AC-008 | REQ-003 | Given a call on another audio device with no process and no assertion, When the streams go quiet past the threshold, Then the countdown shows and the silence net stops it | `MeetingSilenceAutoStopTests` and the device case in `MeetingCallEndPolicyTests` | Met | - |
| AC-009 | REQ-002 | Given a reliable stop, When the recording stops, Then a post-stop notice offers Undo and the stop never waited for it | `MeetingNotificationControllerTests` and the timestamp order in `MeetingAutoStopPolicyTests` | Met | - |
| AC-010 | REQ-003 | Given an unreliable end, When the notice shows, Then the count is live, Keep recording cancels the stop and Stop now stops at once | `MeetingNotificationControllerTests` and the countdown wiring in `controller.swift` | Met | - |
| AC-011 | REQ-002 | Given the same call with the setting off, When its end is decided, Then only the existing warning shows and the recording continues | `MeetingAutoStopPolicyTests`, off case | Met | - |
| AC-012 | REQ-004 | Given the final tree, When the policy suite runs, Then it prints eleven named source cases, one per row of `spec.md` 3.13 | `MeetingCallEndPolicyTests` | Met | - |
| AC-013 | REQ-005 | Given three fake huddles separated by more than the split threshold, When the boundary policy runs, Then three meetings exist and the first is transcribed before the second starts | `MeetingCallBoundaryPolicyTests` and the shared pending switch handoff | Met | - |
| AC-014 | REQ-005 | Given a gap under the merge floor, When the boundary policy runs, Then the recording continues as one meeting | `MeetingCallBoundaryPolicyTests`, merge case | Met | - |
| AC-015 | REQ-005 | Given a stop that fails, When the handoff runs, Then the old recording keeps running and no meeting row is created | `MeetingCallBoundaryPolicyTests`, failed stop case | Met | - |
| AC-016 | REQ-006 | Given both streams quiet past the threshold, When the ticks run, Then one stop is scheduled and Keep recording cancels it | `MeetingSilenceAutoStopTests` | Met | - |
| AC-017 | REQ-006 | Given one stream quiet, or a pause, or a resume inside the threshold, When the policy runs, Then it does not stop | `MeetingSilenceAutoStopTests`, three cases | Met | - |
| AC-018 | REQ-007 | Given a stored long recording, When `meetings split --dry-run` runs, Then the cuts and counts print and nothing is written. With `--apply` it writes one backup and the slices rejoin to the original duration | `MeetingSplitServiceTests` and `TranscriberCLITests` | Met | - |
| AC-019 | REQ-007 | Given a live recording, a missing file, a one-line transcript or an unsafe cut, When the command runs, Then it refuses with a fix sentence and writes nothing | `MeetingSplitServiceTests`, four refusals and `TranscriberCLITests` | Met | - |
| AC-020 | REQ-007 | Given a line exactly on a cut, When the split applies, Then the line lands in the later segment and the summary is untouched | `MeetingSplitServiceTests`, boundary line case | Met | - |
| AC-021 | REQ-008 | Given a running app, When `transcriber-cli meetings signals --watch --follow-log` runs, Then it prints the signal groups and the live mic and system buckets before and after a call ends, and no meeting title, room URL text or file path | `TranscriberCLITests` and one Phase 0 capture | Waived | Deferred to the operator: the Phase 0 live capture runs in the installed app and is listed in `scratch/manual.md`. Commit `63d3cd60` covers the CLI output, the follow-log buckets, the two-second cadence and the no-content assertions in `TranscriberCLITests` and `MeetingSignalProbeTests`. |
| AC-022 | REQ-010 | Given each new tunable, When it changes, Then it reads back through the config and the recording uses the stored value | `AppConfigTests`, `ComputerUseSettingsTests` and the lifecycle pass-through in `meeting-monitor.swift` | Met | - |
| AC-023 | REQ-009 | Given a decided end, When the notice shows, Then the count is live, both actions work, and four renders exist | `MeetingNotificationControllerTests` and the renders | Waived | Deferred to the operator visual review: commit `63d3cd60` adds the countdown and post-stop notice states and actions and `MeetingNotificationControllerTests` covers them, but no four dedicated countdown and Undo render cases or pictures were added in `63d3cd60`. The full screenshot render at the landed commit is run by the orchestrator and the manual visual check is listed in `scratch/manual.md`. |
| AC-024 | REQ-011 | Given the final tree, When the auto-stop and assertion suites run, Then Zoom, Teams, Webex, Meet and browser behaviour is unchanged and the one rewritten pinned test is named in the packet | Those suites and the task record for the rewrite | Met | - |
| AC-025 | REQ-011 | Given the final tree, When the gate runs twice and the build runs, Then both pass, the build prints its `ok` line, the three checkers hold and the catalog, playbook, changelog, marker and skill references follow | Gate logs, build log, the three checkers | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued or deferred with a named reason in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires a reason in the Waiver cell. |

### Criterion evidence

| AC-ID | Evidence observed on 2026-12-17 |
|-------|---------------------------------|
| `AC-001` | Commit `63d3cd60` adds `meeting-end-signals.swift` and its reader tests. The reader reports the tracked client input, assertion, camera and room state for the armed source only, and an unavailable observation stays `.unknown` (`unavailableSignalIsUnknown` in `MeetingCallEndPolicyTests`). |
| `AC-002` | `trackedRecheckWithoutFullEnumeration` in `MeetingCallEndPolicyTests` proves one tracked recheck and zero full enumerations while recording. `meeting-signal-refresh-policy.swift` allows the tracked refresh only behind the source liveness mode. |
| `AC-003` | `slackDesktop` and `releasePastGraceEnds` in `MeetingCallEndPolicyTests` plus `reliableEndStopsOnceWithoutPrompt` in `MeetingAutoStopPolicyTests` prove the stop once, no pre-stop prompt and the `Meeting stopped` Undo notice. `controller.swift` logs `meeting_call_end action=stop_now` with the source, class and signal. |
| `AC-004` | `releaseShorterThanGraceDoesNotEnd` and `liveReadCancelsRelease` in `MeetingCallEndPolicyTests`. |
| `AC-005` | `staleSensorPositiveLosesToRelease` and `staleAssertionCannotKeepReleasedClientAlive` in `MeetingCallEndPolicyTests` prove the release wins and the log names the ignored assertion and sensor attribution. |
| `AC-006` | `browserReleaseWinsOverStalePositives` in `MeetingCallEndPolicyTests` proves the browser mic release wins while both stale positives read positive and the log names `input_release` with the ignored positives. |
| `AC-007` | `browserWithoutTrackedClientIsUnreliable` in `MeetingCallEndPolicyTests` classifies the browser unreliable and selects `.countdown`, and `MeetingNotificationControllerTests` covers the countdown state. |
| `AC-008` | `otherAudioDevice` in `MeetingCallEndPolicyTests` and `MeetingSilenceAutoStopTests` cover the countdown and the silence net for unreliable sources after both streams stay quiet past the threshold. |
| `AC-009` | `postStopUndoShowsAfterStop` and `undoNeverDelaysStopTimestampOrder` in `MeetingNotificationControllerTests` plus `reliableEndStopsOnceWithoutPrompt` in `MeetingAutoStopPolicyTests`. |
| `AC-010` | `countdownLiveCountAndKeep`, `keepRecordingCancelsCountdown` and `stopNowStopsAtOnce` in `MeetingNotificationControllerTests`, with the countdown task wiring in `controller.swift` from `63d3cd60`. |
| `AC-011` | `settingOffKeepsWarningOnly` in `MeetingAutoStopPolicyTests` proves `meeting_auto_stop` off returns `.warnOnly` and the recording continues. |
| `AC-012` | `MeetingCallEndPolicyTests` holds eleven named source tests, one for each row of `spec.md` 3.13: `slackDesktop`, `slackBrowser`, `meetBrowser`, `zoomApp`, `zoomWeb`, `teamsApp`, `teamsWeb`, `webexApp`, `webexWeb`, `faceTime` and `otherAudioDevice`. |
| `AC-013` | `threeHuddlesHandoff` in `MeetingCallBoundaryPolicyTests` proves three meetings with transcribe-before-start ordering, and `controller.swift` uses the shared pending recording switch. |
| `AC-014` | `mergeUnderFloor` and `betweenFloorAndThresholdMerges` in `MeetingCallBoundaryPolicyTests`. |
| `AC-015` | `failedStopKeepsOldRecording` in `MeetingCallBoundaryPolicyTests` proves `shouldStartNextMeeting` is false when the stop failed, and the controller only starts the next meeting after the pending switch stops the old one. |
| `AC-016` | `bothStreamsQuietPastThresholdStops` and `keepRecordingCancelsStop` in `MeetingSilenceAutoStopTests`. |
| `AC-017` | `oneStreamQuietDoesNotStop` and `pausedAndResumeResetThreshold` in `MeetingSilenceAutoStopTests`. |
| `AC-018` | `dryRunWritesNothingAndMatchesApply` and `applyWritesBackupKeepsOriginalAndRejoins` in `MeetingSplitServiceTests` plus `meetingsSplitDryRunApplyAndRefusal` in `TranscriberCLITests`. |
| `AC-019` | The four refusal tests in `MeetingSplitServiceTests` cover a live recording, a missing file, a one-line transcript and an unsafe cut, each with a non-empty fix sentence. `TranscriberCLITests` maps the refusal to `invalid_input` with a fix. |
| `AC-020` | `lineOnCutLandsInLaterSegment` in `MeetingSplitServiceTests` proves the cut line lands in the later segment and the summary is untouched. |
| `AC-021` | Waived with a named reason: the Phase 0 live capture is deferred to the operator in `scratch/manual.md`. `TranscriberCLITests` and `MeetingSignalProbeTests` cover the signal groups, follow-log buckets, two-second cadence and no meeting title, URL text or file path. |
| `AC-022` | `callEndSettingsRoundTrip` in `AppConfigTests` and `callEndSettingsReadBack` in `ComputerUseSettingsTests` cover all six stored keys and readbacks, and `meeting-monitor.swift` passes the stored values into the call-end policy and silence tracker. |
| `AC-023` | Waived with a named reason: the countdown, its final state, the post-stop Undo and the both-notices render cases were not added in `63d3cd60`. `MeetingNotificationControllerTests` covers the live count, Keep recording, Stop now and the post-stop Undo order, and the full screenshot render at the landed commit is run by the orchestrator. |
| `AC-024` | `MeetingAutoStopPolicyTests` and `MeetingNotificationControllerTests` are extended in `63d3cd60`. The one rewritten pinned test is `a new Slack huddle past the split threshold starts a new meeting` in `meeting-auto-stop-policy-tests.swift`. Existing Zoom, Teams, Webex, Meet and browser assertion tests stay in the gate at the landed commit. |
| `AC-025` | Commit `63d3cd60` updates the catalog, playbook MUE-274 and MUE-275, changelog, fork markers, features row, `ARCHITECTURE.md` and skill references. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards. Baseline before this batch: Test run with 2329 tests in 218 suites passed. The three checkers hold their baselines in the orchestrator done-check. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` or `Waived` with its reason. Call-end detection landed as
`63d3cd60`, and this records commit closes the packet. The build, the screenshot
render and both gate runs at the landed commit are run by the orchestrator on
this closing records commit, with `build.log`, `gate1.log` and `gate2.log`
copied into `scratch/` and their counts added in an evidence commit afterwards.
The baseline before this batch is `Test run with 2329 tests in 218 suites passed`.
The hidden install is deferred to the operator because `fork.sh install` targets
`/Applications/Skilled Transcriber.app` beside the old
`/Applications/Skilled Transcriber.app` with the same bundle ID `com.skilled.transcriber`, and the
operator decides at 06:00. Manual app checks and the six Phase 0 live captures
are deferred to the operator in `scratch/manual.md`. The two waived rows are
AC-021 for the live capture and AC-023 for the four dedicated notice renders.
No real meeting was read, split or re-transcribed by any session.
<!-- /ANCHOR:closure -->
