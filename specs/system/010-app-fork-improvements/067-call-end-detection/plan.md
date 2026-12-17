---
title: "Implementation Plan: Phase 67: call-end-detection"
description: "Measure each source's real end signals first, then read them in one shared reader: Slack input release, browser mic release and room URL, app assertions with input release, FaceTime input and camera, and silence for devices with no process. A reliable signal stops at once with no prompt and one undo; an unreliable one gets the countdown and the silence net. Then the call-boundary split, the repair tool and the visual notices."
trigger_phrases:
  - "call end detection plan"
  - "per source end signal plan"
  - "browser meeting end plan"
  - "reliable signal stop now plan"
  - "recording boundary split plan"
  - "silence safety net plan"
  - "split recording repair plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 67: call-end-detection

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing, Swift Argument Parser for the CLI |
| **Tree** | `muesli-app/native/muesli-native`, edited directly, built and installed with `scripts/fork.sh` |
| **Cache** | `$HOME/Library/Caches/muesli-spm`, channel per `muesli-app/AGENTS.md`; never two builds into one scratch path |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, then `scripts/fork.sh build` |
| **Checkers** | `muesli-app/fork/conversion/check_catalog_anchors.py`, the playbook checker and the convention source checker |
| **Testing** | Fake audio-process, attribution, assertion, camera and browser-window monitors, a fake recording handoff, the real gate |
| **Out of bounds** | The running app, `~/Library/Application Support/Muesli`, `meeting-notes/`, `config.json`, `local-settings.json` |

### Overview

The operator's decision fixes the shape: a reliable end signal stops the recording with no prompt, and only a source whose end cannot be known gets a countdown and a silence net. That means the plan cannot start with a stop rule. It starts with a measurement of what each source actually emits, then builds one reader over those signals, then one policy that classifies the source from the measurement, then the two stop paths, then the boundary, the repair and the notices.

The measurement is not a research detour. Two of the last three reports depend on it: whether Slack keeps a mic client open between huddles, and which of the browser rule's four gates fails when a Meet tab closes.

### What this plan deliberately reuses

| Reuse | Source | Why |
|-------|--------|-----|
| The tracked process recheck | `audio-process-attribution-collector.swift:71-87` | It already reads only retained CoreAudio objects, which is exactly the safe per-source read |
| The assertion reader | `meeting-assertion-auto-stop.swift:136-155` | It already scopes assertions by process bundle, and the browser limitation is documented |
| The check mode and cadence | `meeting-signal-refresh-policy.swift:27-46`, `meeting-monitor.swift:760-812` | `sourceLiveness` already exists and already ticks |
| The auto-stop tracker | `meeting-auto-stop-policy.swift:229-289` | It already arms a source, refines it and holds a grace |
| The calendar recording switch | `muesli-controller.swift:5153-5192` | It already stops, transcribes and starts inside a 30 second window |
| The notice controller | `meeting-notification-controller.swift:94-139` | It already draws one primary action, a dismiss and a timeout |
| The CLI module | `Package.swift:121-125`, `muesli-cli.swift:579` | `MuesliCLI` already depends on the app module, so a read-only diagnostic fits |
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] The operator answers Q1 to Q12 in `spec.md`, or explicitly waives a question.
- [ ] Phase 0 has a dated row for every source the operator could capture, and an explicit class default for the rest.
- [ ] Packet 062 landed or is close to landing, because it edits the same capture session lifecycle in `muesli-controller.swift` that the split touches.
- [ ] The current gate baseline is taken from the tree this packet starts on, with suite and test counts recorded.
- [ ] Every new suite this plan names is added to `scripts/fork.sh` `TEST_FILTERS` in the same commit as the test.

### Definition of Done
- [ ] The gate passed twice from the final tree, with the delta against the baseline recorded.
- [ ] `scripts/fork.sh build` printed its `ok` line.
- [ ] The catalog anchor checker, the playbook checker and the convention checker hold their baseline.
- [ ] Every source row in `spec.md` 3.13 has a fake-monitor test and a class, and the reliable rows stop with no prompt.
- [ ] Zoom, Teams, Webex, Meet and browser auto-stop tests pass unchanged, except the one pinned test this packet names and rewrites.
- [ ] No real meeting was read, split or re-transcribed by any session, and the diagnostic output in the packet names no meeting.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:verdict -->
## 3. ROOT-CAUSE VERDICT

Confirmed in code, not inferred:

1. An auto-recorded Slack call starts with the detected origin, and that origin can only warn (`meeting-auto-stop-policy.swift:71-80`), while Slack has no assertion target (`:164-175`).
2. The observer is the only path that stops a recording on its own, and it needs an assertion target (`muesli-controller.swift:11672-11705`).
3. What is left for Slack is a 30 second notice, and its auto-dismiss suppresses it for the rest of the recording (`muesli-controller.swift:11773-11796`, `meeting-auto-stop-policy.swift:111`, `:150-152`).
4. The browser assertion is process-wide: any process under the browser's `Contents/` counts, and the code says another tab can prolong or be mistaken for the meeting (`meeting-assertion-auto-stop.swift:145-147`, `meeting-auto-stop-policy.swift:170-173`).
5. A browser's mic client is a real CoreAudio process object, but the app does not read it while recording (`meeting-signal-refresh-policy.swift:39-41`), and a Control Center line is forced to read as input (`meeting-monitor.swift:856-871`).
6. A browser meeting is cached for 30 seconds, so a closed tab can be reported as a meeting after it is gone (`browser-meeting-activity-collector.swift:35`, `:159-164`).

Inferred, and the reason Phase 0 comes first:

7. The browser rule has four gates: assertion observed once, assertion absent, network known, probe reachable (`meeting-assertion-auto-stop.swift:55-83`). Which gate fails when a Meet tab closes is not measured.
8. A later Slack huddle matches the same by-app source (`meeting-auto-stop-policy.swift:345-351`), which a test currently pins (`meeting-auto-stop-policy-tests.swift:508-520`), and no code path splits a running recording (`scheduled-meeting-notification-policy.swift:39`, `meeting-prompt-state-machine.swift:80`).

The verdict names two defects and one gap: a missing per-source end signal, a missing boundary, and no measured fact about what each source emits when the call ends. Phase 0 closes the third before any rule is fixed.
<!-- /ANCHOR:verdict -->

---

<!-- ANCHOR:signals -->
## 4. THE SIGNAL TABLE THE BUILD FOLLOWS

| Source | What it emits at the end | Class after measurement | Rule |
|--------|--------------------------|-------------------------|------|
| Slack desktop | Slack or its helper releases CoreAudio input; the Control Center mic line clears | Reliable | Stop at once on a sustained input release, with the mic line as corroboration |
| Slack in a browser | The huddle tab's window URL leaves; the browser mic client releases; the assertion may stay | Reliable when a mic client was tracked, otherwise corroborated | Stop on the mic release plus the URL leaving, or on the assertion clearing when no mic client is tracked |
| Meet in a browser | Leave call clears the peer connection; closing the tab clears the URL; the mic client releases | Reliable when a mic client was tracked, otherwise corroborated | Same as Slack in a browser, with the Meet room URL as the room-scoped corroboration |
| Zoom app | The assertion clears; the Zoom process releases input | Reliable | Assertion absent or input released after the grace, with both logged. A lost network never stretches it to 8 minutes |
| Zoom web | Same as Meet in a browser, with the Zoom room URL | Reliable when a mic client was tracked, otherwise corroborated | The browser rule, with the Zoom room URL as the room-scoped corroboration |
| Teams app | The "call in progress" assertion clears; the process releases input | Reliable | Same as Zoom app |
| Teams web | Same as Meet in a browser, with the Teams room URL | Reliable when a mic client was tracked, otherwise corroborated | The browser rule, with the Teams room URL as the room-scoped corroboration |
| Webex app | The "on a call" assertion clears; the process releases input | Reliable | Same as Zoom app |
| Webex web | Same as Meet in a browser, with the Webex room URL | Reliable when a mic client was tracked, otherwise corroborated | The browser rule, with the Webex room URL as the room-scoped corroboration |
| FaceTime | The FaceTime process releases input; the camera clears on a video call | Reliable when input is held, otherwise corroborated | Input release, with the camera clear as corroboration. The app staying open is not an end |
| Other audio devices | The input device stops running; the streams go quiet | Unreliable | Countdown, then stop. The silence net is the only automatic path |

The class is a property of the observed signals. A reliable source that stops yielding its signal in a later build is demoted by the same rule, without a new platform table.
<!-- /ANCHOR:signals -->

---

<!-- ANCHOR:phases -->
## 5. IMPLEMENTATION PHASES

### Phase 0: Measure before deciding

**Goal**: one dated row for every source the operator can capture, with assertions, mic clients, camera and system audio before and after the end, so the class in section 4 is measured rather than guessed.

**New command**: `muesli-cli meetings signals [--bundle <id>] [--watch] [--seconds 120] [--follow-log] [--json]`.
- It prints one line per second: time, the armed bundle, each assertion name that matches the keyword table, the mic clients with pid, input and output state and device count, the camera attribution, `room=match|other|none` for a browser (never the URL text), and the default output device's running state.
- With `--follow-log` it also streams the app's new `call_signal mic=<bucket> system=<bucket>` line, which the app writes once per two seconds while a recording is live, so the operator sees both stream levels without a second terminal.
- It reads the same readers the detector uses, through one small read-only facade in the app module, and writes nothing.
- It prints no meeting title, no room URL and no file path. Q9 and Q10 are answered from its output.
- The CLI already depends on the app module (`Package.swift:121-125`), so the command adds no target and no permission.

**Operator run**, one capture each, with the output kept in this packet:
1. Open a Slack huddle, join, then leave, and keep the capture running for 30 seconds.
2. Close a Meet tab without leaving the call.
3. Leave a Meet call and keep the tab open.
4. Close a Slack huddle tab in a browser.
5. End a FaceTime call.
6. Take and end a call on an external device, such as a headset or a phone call through Continuity.

**Cross-check**: `pmset -g assertions` before and after each capture, filtered by the app names involved. It is read-only and needs no build.

**Unchanged rows**: the Zoom, Teams and Webex app assertions already ship and are covered by their tests, so their class is the shipped one. A Zoom, Teams or Webex web call is measured only if the operator has one during the capture window; otherwise its browser row takes the browser class and is marked `default`, not `measured`.

**Exit**: the table in section 4 names a measured signal or an explicit class default for every row, and `spec.md` Q9 and Q10 carry the dated answer.

### Phase 1: One shared reader and one pure policy

**New file** `meeting-end-signals.swift`.
- `MeetingEndSignals`: `inputReleased(for:)`, `assertion(before:after:)`, `cameraCleared`, `roomGone`, `observedAt`. An unavailable observation is `.unknown`, never an end.
- `MeetingEndSignalReader` reads only the retained source objects through `refreshTrackedProcesses` (`audio-process-attribution-collector.swift:71-87`), the existing assertion reader, the sensor snapshot and the browser window probe. It never calls `activeInputProcesses()` while a recording is live.

**New file** `meeting-call-end-policy.swift`.
- `MeetingEndSourceClass`: `.reliable`, `.corroborated`, `.unreliable`.
- `MeetingEndRule`: per source, which signal is primary, which corroborates, which class applies, and the stored override key.
- `MeetingCallEndPolicy.decide(signals:rule:grace:now:)` returns `.ended(reason)`, `.alive`, `.unknown`. A primary signal needs one observed positive before a release counts, the corroborating signal can only confirm an end, and `.unknown` never ends a call.

**Changed files**:
- `meeting-signal-refresh-policy.swift:39-41,191-204`: allow the tracked recheck in `.sourceLiveness`, keep the full enumeration discovery-only, and add one decision flag rather than a second mode.
- `meeting-monitor.swift:818-874`: a tracked release outranks a fabricated sensor positive; the sensor line can confirm a live call, never keep a released client alive.
- `meeting-auto-stop-policy.swift:164-175`: build the end rule from the source and the platform, not from the assertion target alone.

**Tests** `MeetingCallEndPolicyTests`, new: input release past the grace ends, shorter does not, a live read cancels, a stale assertion cannot keep a released client, a source with no tracked client is `.unreliable`, and the counted fake proves one tracked recheck and zero full enumerations while recording.

### Phase 2: The reliable stop and the unreliable fallback

**Changed files**:
- `muesli-controller.swift:11655-11705`: start the end reader from the armed source. A `.reliable` end calls `stopMeetingRecording` directly after the short grace, with no prompt, then shows the post-stop undo. A `.corroborated` or `.unreliable` end routes through the countdown.
- `meeting-auto-stop-policy.swift:71-80,97-102`: add `.stopNow` and `.countdown` and keep `.manual` for a manual recording. The mapping is by class, not by platform.
- `meeting-assertion-auto-stop.swift:72-83`: keep the existing graces for an assertion-only source and let a tracked input release bypass the connectivity probe, because the probe was never about the call.
- `muesli-controller.swift:11773-11796`: the signal-lost notice stays for a source with no end rule at all, and is no longer the only end path.
- `models.swift`, `muesli-settings-definitions.swift`, `settings-section-list.swift`: `call_end_grace_seconds` (default 3), `call_end_countdown_seconds` (default 10), `call_end_class_override` (per source, empty by default), and the existing `meeting_auto_stop`.

**Tests**: the rewritten pinned test (`meeting-auto-stop-policy-tests.swift:508-520`), a fake controller case proving a reliable end stops once with no prompt, an unreliable end shows the countdown, Keep recording cancels, and a declined stop leaves the recording running with a fresh grace.

### Phase 3: Split at call boundaries

**New file** `meeting-call-boundary-policy.swift`.
- `MeetingCallBoundaryPolicy.decide(gap:mergeFloor:splitThreshold:)` returns `.merge`, `.newMeeting` or `.tooShortToKnow`. Defaults: merge floor 10 seconds, split threshold 60 seconds, both stored.
- The decision reads the observed gap between the last media evidence and the next candidate, so the resolver's 10 second app session and the tracker's 30 second quiet window cannot force a merge (`meeting-candidate-resolver.swift:316-321`, `meeting-media-session-tracker.swift:22`).

**Changed files**:
- `muesli-controller.swift:5153-5192`: generalise `requestCalendarRecordingSwitch` and `finishCalendarRecordingSwitch` into one pending switch with a kind (calendar event, detected call), keeping the 30 second window at `:5175`.
- `meeting-monitor.swift`: emit the next candidate with its own identity while the previous recording stops, so the handoff starts the next meeting with the right title and source.
- `meeting-prompt-state-machine.swift:80`: no change to prompt suppression. A second call is a boundary, never a second prompt.

**Tests** `MeetingCallBoundaryPolicyTests`, new: merge under the floor, split over the threshold, a gap between the floors merges, a platform switch inside the gap is still a new meeting, and a failed stop leaves the old recording running with no half-started meeting.

### Phase 4: Repair a stored long recording

**New service** `MeetingSplitService.swift`.
- Plan first: `MeetingSplitPlan` from explicit clock cuts or from `MeetingSilenceScanner`, which reads the saved `.m4a` and proposes cuts longer than a minimum silence.
- Apply: one backup, one transaction. Slice the mic, system and saved recording files where present (`mic_audio_path`, `system_audio_path`, `saved_recording_path`), create one meeting row per segment, move transcript lines by their clock stamps, and set `start_time`, `end_time`, `duration_seconds` per row.
- The transcript format is absolute clock time (`transcript-formatter.swift:70-78`), so a line needs no rebasing; it belongs to the segment whose window contains its stamp. A line exactly on a cut goes to the later segment.
- The original `.m4a` is never deleted. Q5 decides whether the original row is replaced by the segments or kept as a parent.

**New CLI command**: `muesli-cli meetings split --id N (--at HH:mm:ss,HH:mm:ss | --detect-silence --min-silence 90) [--dry-run|--apply] [--force]`.
- Dry run writes nothing and prints the cuts, the segment counts, the line counts and the estimated file sizes.
- `--apply` refuses a recording that is `meeting_status = recording`, a missing file, a one-line transcript, or a cut that leaves under 60 seconds on a side without `--force`.
- Exit shape follows the other commands: `ok`, `data`, `meta`.

**App**: one "Split recording" item on the meeting action panel, the same service, a progress row and a kept-versus-moved count. No summary is regenerated.

**Tests** `MeetingSplitServiceTests`, `MuesliCLITests` extension: dry run equals apply, a second apply is a no-op, the four refusals, a line on the cut, a meeting with no system route, and a plan whose segments rejoin to the original duration.

### Phase 5: The notices, visual

- Countdown, for an unreliable source: "Call ended. Stopping in 10 s." with a live count, primary "Keep recording", secondary "Stop now".
- Post-stop, for a reliable source: "Meeting stopped" with "Undo", shown after the stop, never before it.
- Reuse `MeetingNotificationController.show` (`meeting-notification-controller.swift:94-139`), which today supports one primary action, a dismiss and `dismissAfter`. A live count and a second action are a real addition, so this is sized as visual work.
- Keep recording cancels the pending stop and extends the tracker by one countdown period. Undo on a reliable stop reopens the meeting and continues the same recording, so a misfire costs one click and never a lost meeting.
- Renders: the countdown in its counting and final states, the post-stop undo, and one shot with both notices beside the existing signal-lost notice.

**Owner**: Opus medium. Every decision, read and test beside it is logic work for DeepSeek.

### Phase 6: Records and gate

Gate twice, build, checkers, changelog, markers, feature list, catalog, playbook, architecture note, skill references and the dated history line.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:architecture -->
## 6. ARCHITECTURE

```text
CoreAudio tracked clients ─┐
IOKit assertion by process ├─> MeetingEndSignalReader ─> MeetingEndSignals
Control Center attribution ┤                                    │
Camera attribution ────────┤                                    v
Browser window URL ────────┘                          MeetingCallEndPolicy
                                                        (class + rule)
                                                                 │
                          ┌──────────────────────────────────────┴───────────────┐
                          v                                                      v
                    .reliable end                                     .corroborated / .unreliable
                          │                                                      │
                          v                                                      v
                  stopMeetingRecording                                  countdown notice
                  + post-stop undo                                             │
                                                                               v
                                                                      stopMeetingRecording
                          │
                          v
                MeetingCallBoundaryPolicy ──> .newMeeting ──> recording handoff
                                                                 (stop, transcribe, start)
```

| Concern | Home | Why there |
|---------|------|-----------|
| What a source emitted | `meeting-end-signals.swift` | One reader over the five signals, no acting |
| Whether that means the call ended | `meeting-call-end-policy.swift` | Pure, no timers, no CoreAudio, testable with values |
| Whether a next call is a new meeting | `meeting-call-boundary-policy.swift` | Pure, one gap and two thresholds |
| Both signals in one place | `meeting-monitor.swift` | It already merges the sources and owns the cadence |
| The stop and the handoff | `muesli-controller.swift` | It already owns `stopMeetingRecording` and the calendar switch |
| Stored-recording repair | `MeetingSplitService` plus the CLI | The store and the CLI own writes; the app calls the same service |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:testing -->
## 7. TESTING STRATEGY

### Fakes, not the system

| Fake | Seam that exists | What it proves |
|------|------------------|----------------|
| Audio process monitor | `AudioAttributionService(collect:)` (`meeting-monitor.swift:1005-1010`) and `AudioProcessAttributionCollector` behind it | A tracked release is observed, and a full enumeration is not run |
| Attribution stream | `ControlCenterSensorAttributionMonitor(initialSnapshot:)` (`control-center-sensor-attribution-monitor.swift:31-33`) and `SensorAttributionSnapshot` | A stale positive cannot keep a released source alive |
| Assertion reader | `MeetingAutoStopObserver(readAssertion:)` (`meeting-assertion-auto-stop.swift:186-226`) | The gate order and each grace are tested without IOKit |
| Browser window probe | `BrowserMeetingActivityCollector(documentURLProbeProvider:)` (`browser-meeting-activity-collector.swift:26`, `:122`) | A closed tab's URL leaves while the browser process lives on |
| Recording handoff | The controller's pending switch, already closure-driven at `muesli-controller.swift:5153-5192` | The first meeting is transcribed before the second starts, and no audio is lost |
| Silence meter | Injected tick values with an injected clock, as `MeetingAutoStopObserver` already does (`meeting-assertion-auto-stop.swift:205-226`) | Both-stream quiet stops, one-stream quiet does not |

### Suites and filters

| Suite | State | Filter entry |
|-------|-------|--------------|
| `MeetingAutoStopPolicyTests` | Exists, extended | Missing from `TEST_FILTERS`; add it |
| `MeetingCallEndPolicyTests` | New | Add |
| `MeetingCallBoundaryPolicyTests` | New | Add |
| `MeetingSilenceAutoStopTests` | New | Add |
| `MeetingSplitServiceTests` | New | Add |
| `MuesliCLITests` | Exists, extended | Present |
| `MeetingNotificationControllerTests` | Exists, extended | Present |

### What is not a test

A real call is a measurement, taken in Phase 0 with the operator's yes and recorded as a dated row with its signal counts. The 61 minute recording is not a test either: the repair's proof is a dry run against a copy, never against the live library.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## 8. DOCS AND RECORDS

### App
- `feature-catalog/meeting-detection/auto-stop-meeting.md`, rewritten: it says today that the toggle supports Zoom, Teams, Webex and browser meetings, which is true and is the defect. It gains the class table and the reliable versus countdown split.
- `feature-catalog/meeting-detection/auto-record-detected.md`, extended with the boundary and the per-source end.
- `feature-catalog/meeting-detection/call-end-detection.md`, new.
- `feature-catalog/meetings-library/split-recording.md`, new.
- `manual-testing-playbook/meeting-detection/auto-stop-meeting.md`, extended with the Slack desktop, Meet browser, Slack browser, FaceTime and device scenarios, and the diagnostic command per scenario.
- `manual-testing-playbook/meetings-library/split-recording.md`, new: dry run, apply, refusal, undo.
- `changelog/v0.1.1.0.md`, entry; `fork/features.tsv` and `fork/markers.json`; `ARCHITECTURE.md` detection and recording sections; `database-schema.md` only if Q4 adds a column.

### Skill
- `references/cli-capabilities.md`: `meetings signals` and `meetings split`, their refusals and their dry run.
- `references/system-map.md` section 2: the recording row gains the end signal, the class and the split.
- `references/user-guide.md`: what stops a recording per source, how to split a long recording, and what undo does.
- `feature-catalog/feature-catalog.md` and `manual-testing-playbook/manual-testing-playbook.md`: one new improvement scenario per new end path, including a closed browser tab.
- `references/history-and-open-items.md`: a dated line after the build, per the change protocol.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:logic-visual -->
## 9. LOGIC VERSUS VISUAL

| Item | Kind | Owner | Why |
|------|------|-------|-----|
| Phase 0 diagnostic command | Logic | DeepSeek | Read-only facade, CLI command, output format |
| Phase 1 reader and policy | Logic | DeepSeek | Pure policy, signal wiring, settings |
| Phase 2 stop and fallback | Logic | DeepSeek | Controller path, class mapping, tests |
| Phase 3 boundary split | Logic | DeepSeek | Pure policy and the existing handoff |
| Phase 4 repair | Logic | DeepSeek | Service, store write, CLI |
| Phase 5 countdown and undo | Visual | Opus medium | Live count, two actions, renders |
| Phase 6 records | Logic | DeepSeek | Catalog, playbook, schema note |

The split between the owners is one file line: Opus medium owns the notice views and their renders, and DeepSeek owns every decision, read and test beside them.
<!-- /ANCHOR:logic-visual -->

---

<!-- ANCHOR:dependencies -->
## 10. DEPENDENCIES

- Packet 062, for sequencing only: it edits the same capture session lifecycle in `muesli-controller.swift`, so the two must not land in parallel on the same functions.
- The operator's answers to Q1 to Q12, and the Phase 0 captures, with Q1 and Q9 as explicit measurements or waivers.
- No worker agents beyond the logic and visual split in section 9.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 11. ROLLBACK PLAN

- Code: revert the commits; every new setting defaults to today's behaviour when absent, so an older config keeps recording as it does now.
- End policy: `meeting_auto_stop` off restores the warn-only path exactly, and the class override restores one source to the old rule.
- Silence net: never the primary path for a reliable source, and its threshold is stored, so turning it off restores no-stop.
- Repair: dry run is the default, `--apply` writes one backup first, the original `.m4a` is never deleted, and the transaction is one undo record.
- Diagnostic command: read-only by construction, and removing it changes no stored state.
- No database migration is applied by this packet unless Q4 reverses that, and then the migration ships in the same commit as its rollback note.
<!-- /ANCHOR:rollback -->
