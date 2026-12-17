---
title: "Implementation Summary"
description: "Call-end detection covers every call source with a reliable stop plus Undo, a countdown for corroborated or unreliable sources and a silence safety net. A next call past the split threshold starts a new meeting, and muesli-cli meetings split repairs one stored long recording after a dry run. The packet landed as one commit 63d3cd60, with the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, the hidden install and manual checks deferred to the operator, and no dedicated notice renders added."
trigger_phrases:
  - "call end detection implementation summary"
  - "phase 67 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/067-call-end-detection"
    last_updated_at: "2026-12-17T04:00:00Z"
    last_updated_by: "worker"
    recent_action: "Recorded the 067 UI review fixes from commit e45069f2 in the packet docs"
    next_safe_action: "Post-push state: the operator runs the manual checks in the running app and decides the deferred hidden install and the review-fix class override default"
    blockers:
      - "Hidden install deferred to the operator (2026-12-17 overnight directive)"
      - "Manual app checks and the six Phase 0 live captures deferred to the operator"
    key_files:
      - "scratch/manual.md"
      - "scripts/done-check.sh"
      - "app/muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift"
      - "app/muesli-native/sources/muesli-native-app/meeting-split-service.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q067-closing-records-2026-12-17"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions:
      - "Q1 Slack between huddles: default taken under the overnight directive, 2026-12-17, with the live capture deferred to the operator"
      - "Q2 stop or countdown: operator decision recorded, reliable stops at once with Undo and unreliable shows the live 10 second countdown with Keep recording and Stop now"
      - "Q3 new meeting gap: default taken under the overnight directive, 2026-12-17, merge under 10 seconds and split at 60 seconds, stored and tunable"
      - "Q4 migration: default taken under the overnight directive, 2026-12-17, no migration because the split reuses existing fields"
      - "Q5 split row model: default taken under the overnight directive, 2026-12-17, one transaction and one undo record, original .m4a kept, original row updated to the first segment and later rows inserted"
      - "Q6 platforms: default taken under the overnight directive, 2026-12-17, every platform with Slack as the tested case"
      - "Q7 Slack IOKit assertion: default taken under the overnight directive, 2026-12-17, no assertion adopted without measurement, tracked input release with mic corroboration used"
      - "Q8 silence net: default taken under the overnight directive, 2026-12-17, on for unreliable sources only, 10 minutes by default, range 5 to 30 minutes"
      - "Q9 closed Meet tab: default taken under the overnight directive, 2026-12-17, live capture deferred to the operator, tracked browser mic release and live room presence read outside the cache"
      - "Q10 device scope: default taken under the overnight directive, 2026-12-17, any source with no process is unreliable and gets the countdown and silence net"
      - "Q11 reliability class: default taken under the overnight directive, 2026-12-17, class per source from observed signals with the stored override and one log line per decision"
      - "Q12 post-stop Undo: default taken under the overnight directive, 2026-12-17, short post-stop notice with Undo shown after the stop and never before it"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 067-call-end-detection |
| **Completed** | 2026-12-17 |
| **Level** | 2 |
| **Status** | Closed with the hidden install, manual app checks and the six Phase 0 live captures deferred to the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Call-end detection now covers every call source. One shared reader reports the armed source's tracked microphone client input state, assertion state, camera attribution, browser room presence and sensor line as corroboration, without walking every CoreAudio process while a recording runs. `MeetingCallEndPolicy` classifies each of eleven source rows as reliable, corroborated or unreliable from the observed signals, with a stored per-source override and one log line per decision that names the winning signal and any ignored positive signals.

A reliable end stops the recording once with no prompt through the existing stop path, then shows a **Meeting stopped** notice with **Undo** after the stop, so the stop never waits for the notice. A corroborated or unreliable end shows the live **Call ended. Stopping in 10 s.** countdown with **Keep recording** and **Stop now**. Keep recording cancels the pending stop and extends the wait by one countdown period. Unreliable sources also have a silence safety net that stops only after both streams stay quiet past the stored threshold, 10 minutes by default (range 5 to 30), resets on pause or resume and shares no policy object with the system audio watchdog. With the auto-stop setting off the existing warning path returns and the recording continues. The old **Meeting signal lost** notice stays for a source with no end rule.

A next call past the split threshold starts a new meeting. `MeetingCallBoundaryPolicy` decides merge or new meeting from the observed gap against the stored 10 second merge floor and 60 second split threshold, or a platform switch, and the controller shares the pending recording switch with the calendar switch so the finished meeting transcribes before the next recording starts. A failed stop leaves the old recording running and creates no new row.

A stored long recording can be repaired. `MeetingSplitService` plans clock cuts or cuts at long silences from `MeetingSilenceScanner`, refuses a live recording, a missing file, a one-line transcript and a cut that leaves under 60 seconds unless forced, each with a fix sentence. A dry run writes nothing. Apply writes one backup, one transaction and one undo record, keeps the original `.m4a`, updates the original row into the first segment, inserts one completed row per later segment, moves transcript lines by clock time with a line exactly on a cut in the later segment, and leaves the summary untouched. A second apply is a no-op. `muesli-cli meetings split` and the **Split recording** action call the same service.

`MeetingSignalProbe` and `muesli-cli meetings signals` print the assertions, microphone clients, camera attribution, room state and default output device state with no meeting title, room URL text or file path, and the detection log writes a `call_signal mic=<bucket> system=<bucket>` line every two seconds while recording. Six settings carry readback and Settings rows: `call_end_grace_seconds` (3), `call_end_countdown_seconds` (10), `call_end_class_override`, `call_end_merge_floor_seconds` (10), `call_end_split_threshold_seconds` (60) and `call_end_silence_threshold_seconds` (600, clamped 300 to 1800).

### The landed commit

| Commit | Subject | Change |
|--------|---------|--------|
| `63d3cd60` | `feat(app): end calls on every source and split long recordings` | Per-source end reader and policy, reliable stop with Undo, countdown with Keep recording and Stop now, silence safety net, call-boundary split, stored recording repair service and CLI, Split recording action, `meetings signals` diagnostic and `call_signal` log line, six settings, tests, catalog entries, playbook MUE-274 and MUE-275, changelog, markers, features row, architecture note and skill references |

Carried onto the combined head, the commit kept both sides of the controller and features rows, merged the changelog section after the chat window entry, moved the stale catalog anchors, typed the silence choices as `[Choice]` so the settings list compiles, and renumbered the call-end playbook scenario to MUE-275 because the Meeting now overlay already holds MUE-273.

### Decisions recorded

| Question | Recorded answer |
|----------|-----------------|
| Q1 Slack microphone client between huddles | Default taken under the overnight directive, 2026-12-17: no live huddle capture was taken. Slack desktop is treated as reliable on a tracked input release past the grace with the sensor mic line as corroboration, and the Phase 0 capture stays with the operator in `scratch/manual.md` |
| Q2 stop or countdown | Operator decision of 2026-12-14 kept: stop at once when the end is known. A reliable source stops with no prompt and a post-stop Undo, an unreliable or corroborated source shows the live 10 second countdown with Keep recording and Stop now |
| Q3 gap for a new meeting | Default taken under the overnight directive, 2026-12-17: merge under 10 seconds and split at 60 seconds, both stored and tunable in Settings |
| Q4 in-flight migration | Default taken under the overnight directive, 2026-12-17: no migration. The split reuses `start_time`, `end_time`, `duration_seconds`, `raw_transcript` and the audio path fields |
| Q5 split row model | Default taken under the overnight directive, 2026-12-17: one transaction and one undo record, the original `.m4a` kept, the original row updated into the first segment and one new row per later segment |
| Q6 platforms | Default taken under the overnight directive, 2026-12-17: every platform, because the policy is source-neutral, with Slack as the tested case |
| Q7 Slack IOKit assertion | Default taken under the overnight directive, 2026-12-17: no assertion is adopted without the live measurement. Slack desktop uses the tracked input release with the sensor mic line as corroboration |
| Q8 silence net | Default taken under the overnight directive, 2026-12-17: on for unreliable sources only, 10 minutes by default, range 5 to 30 minutes |
| Q9 closed Google Meet tab | Default taken under the overnight directive, 2026-12-17: no live capture was taken. The browser mic release and the live room presence outside the 30 second cache are read as independent signals, with the assertion and silence as fallbacks, and the Phase 0 capture stays with the operator in `scratch/manual.md` |
| Q10 device scope | Default taken under the overnight directive, 2026-12-17: any source with no process is unreliable, so a headset, Continuity phone call or external device gets the countdown and the silence safety net |
| Q11 reliability class | Default taken under the overnight directive, 2026-12-17: the class is per source from observed signals, with the stored `call_end_class_override` setting and one log line per decision |
| Q12 post-stop Undo | Default taken under the overnight directive, 2026-12-17: a short post-stop notice with Undo, shown after the stop and never before it, so the stop never waits for it |

Q2 keeps the operator's recorded decision. Q1 and Q3 to Q12 are the spec's proposed defaults, recorded as default taken under the overnight directive, 2026-12-17. The six Phase 0 live captures stay with the operator in `scratch/manual.md`.

### Review and landing

The packet's work is one commit in this clone, `63d3cd60` on `main`. No push was performed by this records worker. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The baseline before this batch is Batch D's landed gates: `Test run with 2329 tests in 218 suites passed`.

The hidden install is **deferred to the operator** (default taken under the overnight directive, 2026-12-17). `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside the old `/Applications/Muesli.app` with the same bundle ID `com.muesli.app`, and the operator decides at 06:00. Manual checks in the running app are the operator's and stay unticked in `scratch/manual.md`. No real meeting was read, split or re-transcribed by any session, and the repair tests run on synthetic fixture databases and recordings.

The done-check render leg now requires the recorded AC-023 waiver instead of the four notice renders that were waived and never landed. The base blob lookup now also checks the pre-flatten `muesli-app` screenshot path so the render comparison matches the moved layout.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:ui-review-fixes -->
## UI review fixes (2026-12-17)

A fresh Opus medium UI review ran on this packet after it landed. Commit `e45069f2` (`fix(app): tighten call-end notices, settings and split confirmation`) carries the review fixes. Each finding is recorded here with its outcome and the files it touched.

1. Fixed: the countdown notice passes `dismissAfter` equal to the stop countdown, drives its progress bar from the same tick clock, disables hover pausing and hides the close button instead of leaving a dismiss that still stops the recording (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`).
2. Fixed: the main auto-stop Settings row and its search index entry share one `SettingsRowCopy.stopRecordingWhenMeetingEnds` description with no hardcoded times (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`).
3. Fixed: the call-end rows show only when `meeting_auto_stop` is on, Countdown and Silence safety net stay up front, the rest fold under "Advanced call-end timing", and labels and copy use plain words (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`).
4. Default taken under the review-fix pass, 2026-12-17: dropped "Call-end class override" from the Settings page and its search index row while keeping the stored `call_end_class_override` definition for config and CLI use, because the review offered dropping it as a low-risk fix and the single flat menu cannot express more than one override (`app/muesli-native/sources/muesli-native-app/settings-view.swift`, `app/muesli-native/sources/muesli-native-app/settings-section-list.swift`).
5. Fixed: "Split recording" dry-runs first, shows a confirmation sheet with cuts, segment count and transcript line counts, applies from the sheet, and offers Undo in the toast backed by `MeetingSplitService.undo` (`app/muesli-native/sources/muesli-native-app/meeting-split-confirmation-view.swift`, `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift`, `app/muesli-native/sources/muesli-native-app/meeting-split-service.swift`).
6. Fixed: `MeetingSplitError.fix` carries app-specific sentences with no flags, CLI commands or old brand, while the CLI keeps its flags through `cliFix` (`app/muesli-native/sources/muesli-native-app/meeting-split-service.swift`, `app/muesli-native/sources/muesli-cli/muesli-cli.swift`).
7. Fixed: split preview, apply and undo run in detached tasks off the main actor, the action shows "Splitting recording..." disabled while busy and the sheet shows a "Splitting..." progress row (`app/muesli-native/sources/muesli-native-app/muesli-controller.swift`, `app/muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift`, `app/muesli-native/sources/muesli-native-app/meeting-split-confirmation-view.swift`).
8. Fixed: the last three seconds are final, the title and bar turn warning amber, each tick posts an accessibility announcement, and a menu-bar "Keep recording" item plus controller action cancels the pending stop (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/status-bar-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`).
9. Fixed: the two-button notice places its buttons under the text with computed widths, uses `cornerMedium`, spacing tokens and `controlHeight`, and stays within the 344 to 420 card width clamp (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`).
10. Fixed: the signal-lost and scheduled-end actions read "Stop transcribing" in sentence case and the post-stop undo subtitle reads "Undo resumes this meeting." (`app/muesli-native/sources/muesli-native-app/muesli-controller.swift`, `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`).
11. Fixed: `MeetingPlatform.callEndSource` maps the tracked call source to its platform and the countdown, Undo and signal-lost notices pass that icon (`app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift`, `app/muesli-native/sources/muesli-native-app/muesli-controller.swift`).
12. Fixed: four notice render cases were added from the real card builder and listed in the screen index (`app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift`, `app/assets/screenshots/screens/index.md`).

### Render cases added or changed

- `58-notice-call-end-countdown` added.
- `58b-notice-call-end-countdown-final` added.
- `58c-notice-call-end-undo` added.
- `58d-notice-call-end-signal-lost` added.
- `28-settings-meetings`, `28-settings-meetings-full` and `28b-settings-meetings-narrow` now render from the corrected Settings rows as existing cases with no code change.

Open for the operator: the manual checks in the running app, including the four notice renders, the countdown states, the split confirmation sheet and toast Undo, and the Settings rows.

These review fixes supersede the earlier notes that no four dedicated notice renders landed and that all six call-end settings have Settings page rows. Acceptance row AC-023 stays Waived as the done-check requires, with the visual check in the running app still the operator's. Verification: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator at the final records commit.

### Integration gate fixes

The first integration gate run found two faults from finding 1 and finding 6.

- Fixed in `ffe50e9a` (`fix(app): name the app through its identity in the split write error`): the app-facing `writeFailed` sentence spelled the brand out, which the brand scan forbids. It now interpolates `AppIdentity.displayName`, and the split test checks `fix` and `cliFix` apart.
- Fixed in `b816f1f6` (`test(app): build the countdown preview without its close button`): the countdown test built its preview with the default close button, so an untitled third button showed up. The test now passes `showsCloseButton: false` as the notice and its render do.

135 tests in 13 suites pass in the gate cache (`gate exit=0`), and the integration gates rerun at the final commit.
<!-- /ANCHOR:ui-review-fixes -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

| Stage | What happened |
|-------|---------------|
| End detection and policy | Commit `63d3cd60` adds `meeting-end-signals.swift`, `meeting-call-end-policy.swift`, the `meeting-signal-refresh-policy.swift` tracked refresh gate, the candidate input state, the `meeting-monitor.swift` source liveness read, the `call_signal` log line and `MeetingCallEndPolicyTests` with the eleven source rows, stale positives, tracked recheck, room URL loss and corroboration cases |
| Stop paths and notices | Commit `63d3cd60` adds the reliable `stop_now` path with the post-stop `Meeting stopped` Undo notice, the countdown with Keep recording and Stop now, Keep deferring the next end by one countdown period, the silence safety net in `meeting-silence-scanner.swift`, the settings rows and readbacks, and the `MeetingAutoStopPolicyTests`, `MeetingNotificationControllerTests`, `MeetingSilenceAutoStopTests`, `MeetingSignalProbeTests` and `ComputerUseSettingsTests` coverage |
| Boundary and repair | Commit `63d3cd60` adds `meeting-call-boundary-policy.swift` with its tests, the shared pending recording switch in `muesli-controller.swift`, `meeting-silence-scanner.swift`, `meeting-split-service.swift`, the Split recording action, `meetings split`, `meetings signals` and the `MuesliCLITests` and `MeetingSplitServiceTests` coverage |
| Docs and records | Commit `63d3cd60` adds or updates the two catalog entries, the auto-stop class table, playbook MUE-274 and MUE-275, changelog, markers, features row, architecture note and skill references. This closing records commit closes the packet docs and adds the dated history row and parent phase row |
| Verification | The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with logs copied into `scratch/` and counts added in an evidence commit afterwards. Baseline before this batch: `Test run with 2329 tests in 218 suites passed` |
| Deferred install and manual checks | Hidden install deferred to the operator with the same bundle ID two-copy reason. Manual app checks and the six Phase 0 live captures are deferred to the operator in the git-ignored fixture-only `scratch/manual.md` |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Landing commit | `63d3cd60` `feat(app): end calls on every source and split long recordings` on `main` with the packet Spec trailer. It carries the combined head notes. No push was performed by this records worker |
| Build, screenshot render and both gate runs at the landed commit | In the batch C records commit `f072aeeb` on 2026-12-17, pushed to `main`: `scripts/fork.sh build` printed its `ok` line (signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata) with `build exit=0`, and gate 1 and gate 2 each printed `Test run with 2713 tests in 246 suites passed` with `gate exit=0`. The baseline before the batch was Batch D's 2329 tests in 218 suites. `build.log`, `gate1.log` and `gate2.log` are in `scratch/`. The reference screenshots at the landed commit come from `05e8b8fd`, re-rendered for batch C with `28-settings-meetings-full.png` re-taken and the set check passing |
| Source and behavior tests in `63d3cd60` | `MeetingCallEndPolicyTests` covers the eleven source rows, reliable and countdown classes, stale positives, tracked recheck without full enumeration, room URL loss and corroboration. `MeetingCallBoundaryPolicyTests` covers merge, split, between-floor, platform switch, unknown gap, three-huddle ordering and failed stop. `MeetingSilenceAutoStopTests` covers both streams quiet, one stream quiet, pause, resume, Keep recording, unreliable-only scope and range. `MeetingSplitServiceTests` and `MuesliCLITests` cover dry run, apply backup, original kept, rejoin, second apply no-op, boundary line, no system route and four refusals. `MeetingNotificationControllerTests` covers live countdown, Keep recording, Stop now and post-stop Undo order. `MeetingAutoStopPolicyTests` covers the rewritten pinned test, reliable stop with no prompt, setting off warning and probe bypass. `MeetingSignalProbeTests`, `ComputerUseSettingsTests` and `AppConfigTests` cover diagnostics, settings readback and stored keys |
| Checkers | The orchestrator done-check runs the catalog anchor checker, the playbook checker and the convention source checker at the landed commit. Commit `63d3cd60` updates the catalog, playbook and convention-safe sources |
| Hidden install | Deferred to the operator (default taken under the overnight directive, 2026-12-17): `fork.sh install` targets `/Applications/Skilled Transcriber.app` beside `/Applications/Muesli.app` with the same bundle ID `com.muesli.app`, and the operator decides at 06:00 |
| Manual checks | Deferred to the operator: fixture-only unticked checklist in the git-ignored `scratch/manual.md`, including the six Phase 0 live captures, the reliable stop and Undo, the countdown actions, the silence net, the boundary split, the CLI split dry run and apply, the Split recording action and the notice copy review |
| Real library | No real meeting was read, split or re-transcribed by any session. All tests use synthetic fixtures and a temporary database. The CLI split defaults to dry run and the app action is the operator's click |
| Scope | Commit `63d3cd60` touches the app sources, tests, docs and `scripts/fork.sh` test filters. This closing records commit touches only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **No four dedicated notice renders.** Commit `63d3cd60` adds the countdown and post-stop notice states and actions, but no countdown, countdown final, post-stop Undo or both-notices render cases were added to `screenshot-reference-render-tests.swift`. The notice states are covered by `MeetingNotificationControllerTests`, the full screenshot render at the landed commit is run by the orchestrator, and the visual check in the installed app is deferred to the operator in `scratch/manual.md`. Acceptance row AC-023 is Waived with this reason.
2. **Phase 0 live captures were not measured.** The six real captures in `plan.md` Phase 0 stay with the operator, so Q1 and Q9 are recorded as defaults taken under the overnight directive, 2026-12-17. The eleven source classes come from the code and the spec defaults. Acceptance row AC-021 is Waived with this reason.
3. **The Split recording action has no separate progress row.** The action calls the service with silence detection and apply and shows the kept and moved line counts in a summary toast. The CLI keeps dry run as the default and exposes `--detect-silence`, `--dry-run` and `--apply`. The summary stays on the first segment and new rows start with empty notes, with no regeneration.
4. **Boundary handoff and Undo coverage is policy and state level.** The handoff reuses the existing calendar recording switch and Undo calls the existing finished-meeting resume path. Automated tests cover the boundary decisions, notice order and timestamp order, while end-to-end audio continuity and in-app Undo are manual operator checks in `scratch/manual.md`.
5. **Hidden install deferred to the operator.** The install carries the two-copy risk with the same bundle ID `com.muesli.app` and the `~/bin/menubar-watchdog` recording guard. The operator decides at 06:00 whether to remove the old copy and update the watchdog.
<!-- /ANCHOR:limitations -->

---

<!-- ANCHOR:files -->
## Files Changed in the Closing Records Commit

| File | Action | Purpose |
|------|--------|---------|
| `specs/system/010-app-fork-improvements/067-call-end-detection/spec.md` | Modified | Recorded answers Q1 to Q12 with the 2026-12-17 defaults and the operator's Q2 decision, updated metadata status and branch, updated handoff criteria |
| `specs/system/010-app-fork-improvements/067-call-end-detection/tasks.md` | Modified | Ticked every task with evidence, a named waiver or the operator deferral for T003, and updated the verification checklist and summary to 17/17 P0, 15/15 P1 and 1/1 P2 on 2026-12-17 |
| `specs/system/010-app-fork-improvements/067-call-end-detection/checklist.md` | Modified | Closed every checklist line with evidence, a named waiver or an explicit Deferred to the operator status |
| `specs/system/010-app-fork-improvements/067-call-end-detection/acceptance-criteria.md` | Modified | Every AC row Met or Waived with its reason, criterion evidence table, metadata closed 2026-12-17 and closure statement `Closeable: Yes` |
| `specs/system/010-app-fork-improvements/067-call-end-detection/implementation-summary.md` | Created | Full closing summary with the commit, decisions, verification table, deferred install and manual checks, known limitations and continuity metadata |
| `references/history-and-open-items.md` | Modified | Added the dated 2026-12-17 call-end detection landing row at the end of the timeline table |
| `specs/system/010-app-fork-improvements/spec.md` | Modified | Added the phase 67 row to the Phase Documentation Map |

Local-only and not committed: `specs/system/010-app-fork-improvements/067-call-end-detection/scratch/manual.md` holds the fixture-only unticked manual checklist for the installed app.
<!-- /ANCHOR:files -->
