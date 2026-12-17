---
title: "Feature Specification: Phase 67: call-end-detection"
description: "Three Slack huddles became one 61 minute recording, and a closed Google Meet tab left a recording running. Every call source has a different end signal: an app assertion, a browser process-wide assertion, a mic client release, a camera clear or only silence. Read the signals a source actually gives, stop with no prompt when one is reliable, fall back to a countdown and a silence net when it is not, split at call boundaries, and repair a stored long recording."
trigger_phrases:
  - "slack huddle end detection"
  - "auto stop slack recording"
  - "one long recording three calls"
  - "closed google meet tab keeps recording"
  - "browser meeting end signal"
  - "split recording at call boundary"
  - "meeting silence auto stop"
  - "repair split recording"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 67: call-end-detection

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0, the operator's reported defect |
| **Status** | Done: landed as `63d3cd60` with the UI review fixes in `e45069f2`, and with the build, the screenshot render and both gate runs at the landed commit run by the orchestrator, and the hidden install and manual app checks deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main |
| **Parent Spec** | ../spec.md |
| **Phase** | 67 of 67 |
| **Predecessor** | 066-mic-bleed-transcript |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, every open question has a dated answer or default in section 8, and the closing records name the landing commit, the verification, the deferred operator checks and the known limitations. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: how a call end is detected for every source, how a running meeting recording reacts to one call ending and another starting, and how an already stored long recording is split. It covers one shared end-signal reader, one pure end policy per source class, the auto-stop decision in the controller, the boundary handoff, one silence scanner and meter, one repair service, one new `muesli-cli` command, one diagnostic command, one new app action, the countdown notice for unreliable sources, the post-stop notice for reliable ones, and the tests, catalog, playbook, changelog and skill references.

It does **not** change how a call is detected at its start, the Slack helper attribution, the capture pipeline, the recording format, the transcription model, the summary pipeline, the folders or the meeting list layout. It does not add a new permission, a new network call or a second summary provider.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

> Operator report, 2026-12-14: "Automatic slack recording detection works as its triggered but it doesnt close the recording / transcription properly i had 3 slack calls but its detected as one long one"
>
> Operator addition, 2026-12-14: "Also when i close a google meet meeting in the browser it doesnt stop the recording", then "or slack browser, or device etc".
>
> Operator decision, 2026-12-14: "We want to always automatically stop when user actually closes the metting if possible somehow".

The decision widens the packet from one source to every source and fixes the policy shape: when a source gives a reliable end signal, the recording stops on its own, with no prompt. The countdown notice and the silence safety net are only for sources whose end cannot be known for certain. Every stop stays undoable after the fact.

### Problem Statement

The operator held three separate Slack calls inside one recorded meeting. The library shows one meeting titled Slack, started at 15:09 and still recording after 61 minutes, so the three conversations share one audio file, one transcript and one summary.

The next day the same shape appeared on another source: closing a Google Meet tab in a browser did not stop the recording either. The browser does have an end rule, which is why Q9 asks why it misses. Two separate defects sit under the report. An auto-recorded call has no end rule for its own source in most cases, and the one shared browser rule reads a signal that is process-wide, not call-wide.

### Purpose

Give every call a real end, close the meeting it belongs to, start a new one only when the next call is genuinely a new call, and repair the recording that already exists. A reliable end signal stops immediately. An unreliable one gets a short countdown and a silence net. Every stop either never happened or can be undone in one click.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ muesli-cli (not run; the app is recording and the library is out of bounds for this packet)
Reported by the operator, with a screenshot of the Meetings list:
  meeting title       Slack
  auto-started        15:09
  still recording     61 minutes
  calls held          3 separate Slack calls
```

No session measured the recording, and this block claims no measurement. It records the operator's report and their screenshot, and it names no call, person or content. The measurements this packet needs and cannot take are listed in Phase 0 of `plan.md`: for each source, the assertions, the mic clients and the system audio before and after a call ends.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:root-cause -->
## 3. ROOT CAUSE, AS FOUND IN THE CODE

The app can read five things about a call: an IOKit power assertion held by a process, a CoreAudio process object that runs input, a Control Center sensor attribution line, a camera attribution, and the audio levels on the two capture routes. No source exposes an explicit "call ended" event, so every source is a combination of these five.

| Signal | Where it is read | What it names |
|--------|------------------|---------------|
| IOKit assertion | `meeting-assertion-auto-stop.swift:136-155` | A process or any helper inside its bundle, plus an assertion type and name |
| CoreAudio input client | `audio-process-attribution-collector.swift:40-66` | A process object, its pid, bundle id, input and output state, and devices |
| Control Center attribution | `control-center-sensor-attribution-monitor.swift:21`, `:36-66` | A bundle id that used the mic or camera, with no pid and no tab |
| Camera attribution | `meeting-monitor.swift:268-273` | A bundle id that holds the camera |
| Stream level | `buffered-transcription-session.swift:480-510`, `meeting-system-audio-watchdog.swift:23-29` | Silence on the mic and system routes, not a call state |

### 3.1 What starts an auto-recorded call

| Step | Source |
|------|--------|
| The platform switch is read from `auto_record_detected_meeting_platforms`, which this setup sets to `["slack"]` | `muesli-controller.swift:11806`, `models.swift:2338`, `references/system-map.md` section 2 |
| A Slack process must be running input and output at once before it is a candidate | `meeting-candidate-resolver.swift:550-556`, full-duplex set at `:299-302` |
| Slack helper processes are attributed to Slack | `meeting-candidate-resolver.swift:675-690` |
| An auto-record decision starts the recording with the detected origin and the title Slack | `muesli-controller.swift:11805-11839`, title at `:11826` |
| The source is armed from the candidate, with its bundle and room identity | `muesli-controller.swift:11837`, `meeting-auto-stop-policy.swift:193-200` |
| Liveness afterwards comes from CoreAudio process objects and the Control Center attribution stream | `audio-process-attribution-collector.swift:40-66`, `meeting-monitor.swift:818-874` |

### 3.2 The browser rule as written

| Step | Source |
|------|--------|
| A browser target matches an assertion whose level is on and whose lowercased name contains "webrtc" and "peerconnection" | `meeting-assertion-auto-stop.swift:110-111` |
| The reader walks `IOPMCopyAssertionsByProcess` and counts a process when its pid is the browser root pid or its executable path starts with `<root>/Contents/` | `meeting-assertion-auto-stop.swift:136-155`, path match at `:145-147` |
| The target is built only for an accepted source, and only when a candidate was observed | `meeting-auto-stop-policy.swift:164-175` |
| Chromium's assertion is process-wide, so another tab can prolong or be mistaken for this meeting | `meeting-auto-stop-policy.swift:170-173`, the comment on the browser branch |
| The observer starts only with the setting on, a live recording and a target, and polls every 3 seconds | `muesli-controller.swift:11672-11705`, `meeting-assertion-auto-stop.swift:218` |
| A stop needs the assertion observed once, then absent, plus a known network and, online, a reachable probe and 15 seconds | `meeting-assertion-auto-stop.swift:55-70`, `:72-83` |

Four gates therefore stand between a closed tab and a stop: the assertion must have been seen at least once, it must clear, the network state must be known, and the connectivity probe must answer. A recording that started on the join screen before the call connected may never see the first one, and the last two are unrelated to the call.

### 3.3 How a browser's mic use is attributed

| Step | Source |
|------|--------|
| Every CoreAudio process object is read for pid, bundle id, input and output state, and its input devices | `audio-process-attribution-collector.swift:40-66`, devices at `:184-201` |
| A browser helper is mapped back to its browser root, so the mic client reads as Chrome, Safari or Edge | `meeting-candidate-resolver.swift:608-613`, `:656-661` |
| The browser mic client becomes the candidate's input process and source pid | `meeting-candidate-resolver.swift:574-600`, `:320-340` |
| The Control Center stream adds bundle ids that used the mic or the camera, from a log line the app streams | `control-center-sensor-attribution-monitor.swift:21`, `:36-66` |
| While recording, only the armed bundle is kept, and a sensor line fabricates an input process with input forced true | `meeting-monitor.swift:818-874`, especially `:856-871` |
| A full attribution pass is discovery-only, so the cheap tracked recheck never runs while recording | `meeting-signal-refresh-policy.swift:39-41`, `:191-204`, `audio-process-attribution-collector.swift:71-87` |

The mic release is therefore observable in principle, because the client is a real CoreAudio process object with a real input state. The app simply does not read it while a recording is live, and it manufactures a positive input line from the sensor stream, so a released client cannot win.

### 3.4 What happens when one tab closes while the browser runs

| Cause | Source |
|-------|--------|
| The browser meeting probe reads each window's document URL, then the active tab | `browser-meeting-activity-collector.swift:188-269`, `:271-332` |
| A meeting is cached per browser bundle for 30 seconds, and an inconclusive probe reuses the cache | `browser-meeting-activity-collector.swift:35`, `:88-98`, `:159-164` |
| Closing a tab can leave a cached meeting reported for up to 30 seconds, and a second window with a meeting URL is the same bundle | the same cache, no per-tab identity |
| The assertion is not scoped to a tab. A second Meet tab, a huddle tab, a screen-share preview or any WebRTC app in the same browser keeps it present | `meeting-assertion-auto-stop.swift:145-147`, `meeting-auto-stop-policy.swift:170-173` |
| If the assertion does clear, the stop still waits for a known network and a reachable probe | `meeting-assertion-auto-stop.swift:72-83` |
| The browser's mic release is never read while recording, and the sensor line is forced positive | `meeting-signal-refresh-policy.swift:39-41`, `meeting-monitor.swift:856-871` |
| A different room stops extending the source, because the room URL is compared first | `meeting-auto-stop-policy.swift:320-329` |

So a closed Meet tab has three independent ways to leave the recording running: the assertion survives in a sibling tab or helper, the assertion clears but the probe gate never passes, or the assertion clears and the probe passes but the mic line continued to read as live. Q9's measurement separates them.

### 3.5 Slack desktop

| Aspect | Finding |
|--------|---------|
| End rule today | None. The detected origin maps to `warnOnly` (`meeting-auto-stop-policy.swift:71-80`), and Slack has no assertion target (`:164-175`) |
| What remains | A 30 second notice with one Stop button (`muesli-controller.swift:11773-11796`, `meeting-auto-stop-policy.swift:111`) |
| Why it never returns | An auto-dismiss suppresses the notice for the rest of the recording (`muesli-controller.swift:11790-11794`, `meeting-auto-stop-policy.swift:150-152`, guard at `:118`) |
| The 20 second grace | Consulted only to decide whether to show that notice (`muesli-controller.swift:991`, `:11655-11663`) |
| Likely miss | The call ends and no rule reads the Slack process at all, so the recording can only stop by hand |
| Best end signal | The retained Slack process object reports input false for the grace, with the Control Center mic line clear as corroboration. Helper attribution already maps Slack helpers to Slack (`meeting-candidate-resolver.swift:675-690`) |
| Open risk | Slack may keep a call process open between huddles, which Q1 measures |

### 3.6 Slack in a browser

| Aspect | Finding |
|--------|---------|
| End rule today | The browser rule only. A huddle in a tab is a browser meeting, so the assertion is shared with every other tab |
| Likely miss | Closing the huddle tab leaves the assertion if another tab holds a peer connection, or the stop stalls on the probe gate |
| Best end signal | The huddle tab's room URL leaves the window list, plus the browser mic client release. If both are unavailable, the assertion absence plus the silence net |
| Why the URL helps | The browser probe already reads each window's document URL (`browser-meeting-activity-collector.swift:188-269`), and the cache is the only reason a closed tab can linger for 30 seconds |

### 3.7 Google Meet in a browser

| Aspect | Finding |
|--------|---------|
| End rule today | The browser rule only |
| The operator's case | Closing the tab does not stop the recording (2026-12-14) |
| Meet's own shape | "Leave call" clears the peer connection but keeps the page open, so the assertion clears while the URL still matches. Closing the tab clears the URL but can leave the assertion in a sibling process |
| Likely miss | The two ends disagree, and the app reads only the assertion. The cached meeting and the probe gate can each add a stall on top |
| Best end signal | The tracked browser mic client releases input, corroborated by the assertion clearing. The window URL leaving the meeting page is a second, room-scoped signal |
| Camera | A video call also holds the camera, so the camera attribution clearing is a corroboration, not a primary rule |

### 3.8 Zoom

| Aspect | Finding |
|--------|---------|
| End rule today | IOKit assertion, type `NoDisplaySleepAssertion` or `PreventUserIdleDisplaySleep` (`meeting-assertion-auto-stop.swift:104-106`) |
| Graces | 15 seconds online, 8 minutes offline (`meeting-assertion-auto-stop.swift:13-20`) |
| Zoom web | Uses the browser rule, not this one, because the call runs in a browser tab |
| Likely miss | The assertion type is broad and is held for screen sharing too, and a network drop stretches the stop to 8 minutes. A second Zoom call inside the offline grace merges into the first |
| Best end signal | The assertion absent plus the Zoom process input released, so a lost network no longer decides the end. The call window closing is a corroboration the app does not read |

### 3.9 Teams

| Aspect | Finding |
|--------|---------|
| End rule today | An assertion whose name contains "call in progress" (`meeting-assertion-auto-stop.swift:106-107`) |
| Teams web | Uses the browser rule, not this one, because the call runs in a browser tab |
| Likely miss | A name match on the app's own string, so a Teams rename disables the rule silently. The mic release is not consulted |
| Best end signal | The assertion absent plus the Teams process input released, with a log line naming both |

### 3.10 Webex

| Aspect | Finding |
|--------|---------|
| End rule today | An assertion whose name contains "on a call" (`meeting-assertion-auto-stop.swift:108-109`) |
| Webex web | Uses the browser rule, not this one, because the call runs in a browser tab |
| Likely miss | Same name dependence as Teams, and no mic release |
| Best end signal | The assertion absent plus the Webex process input released |

### 3.11 FaceTime

| Aspect | Finding |
|--------|---------|
| End rule today | None. FaceTime is a dedicated app with no assertion target (`meeting-candidate-resolver.swift:280-291`, `meeting-auto-stop-policy.swift:164-175`) |
| Likely miss | The call ends at the "call ended" screen while the app stays open, and nothing reads the mic |
| Best end signal | The FaceTime process input released. A video call also clears its camera attribution, which corroborates. The app staying open is not an end |

### 3.12 Other audio devices

| Aspect | Finding |
|--------|---------|
| What the operator listed | "device etc": a call on a headset, an external USB interface, or a phone call routed through Continuity |
| What the app sees | A device-level mic signal with no reliable bundle, and a Control Center line that may name a process outside the known set (`meeting-monitor.swift:247-282`) |
| Likely miss | There is no process to track, so a release cannot be attributed, and no assertion exists |
| Best end signal | The input device stops running for any client, plus the silence net. This class is unreliable by default, so it gets the countdown and the net |

### 3.13 Side by side: likely miss and best available end signal

| Source | End signal today | Likely miss | Best available end signal | Class |
|--------|------------------|-------------|---------------------------|-------|
| Slack desktop | None, warn only | No rule reads the Slack process | Slack input release, mic line clear | Reliable |
| Slack in a browser | Browser assertion | Assertion survives in a sibling tab; probe gate stalls | Room URL leaves the windows, browser mic client release | Reliable when a mic client was tracked, otherwise corroborated |
| Meet in a browser | Browser assertion | Leave call and close tab disagree; cache holds 30 seconds | Browser mic client release, assertion clear, URL leaves the meeting page | Reliable when a mic client was tracked, otherwise corroborated |
| Zoom app | Assertion, 15 s online, 8 min offline | Broad assertion type, offline grace, no mic release | Assertion absent plus Zoom input release | Reliable |
| Zoom web | Browser assertion | Same as Meet in a browser, with a different room URL | Room URL leaves the windows, browser mic client release | Reliable when a mic client was tracked, otherwise corroborated |
| Teams app | Assertion name "call in progress" | Name dependence | Assertion absent plus Teams input release | Reliable |
| Teams web | Browser assertion | Same as Meet in a browser, with a different room URL | Room URL leaves the windows, browser mic client release | Reliable when a mic client was tracked, otherwise corroborated |
| Webex app | Assertion name "on a call" | Name dependence | Assertion absent plus Webex input release | Reliable |
| Webex web | Browser assertion | Same as Meet in a browser, with a different room URL | Room URL leaves the windows, browser mic client release | Reliable when a mic client was tracked, otherwise corroborated |
| FaceTime | None, warn only | App stays open at the end screen | FaceTime input release, camera clear | Reliable when input is held, otherwise corroborated |
| Other audio devices | Mic level only | No process to track, no assertion | Input device idle plus silence | Unreliable |

The class is a property of the observed signals, not of the platform name. A source that stops giving its reliable signal falls back to the unreliable path rather than to no path.

### 3.14 Why a later Slack call keeps the first recording alive

| Cause | Source |
|-------|--------|
| A source with no room URL matches any later candidate from the same app, including a new audio session | `meeting-auto-stop-policy.swift:345-351`, pinned by the test "native source survives new helper/session identity, but not another app" at `meeting-auto-stop-policy-tests.swift:508-520` |
| A fresh huddle under 10 seconds after the last audio reuses the resolver's app session identity | `meeting-candidate-resolver.swift:316-321`, `:675-690` |
| A fresh huddle under 30 seconds after the last one reuses the media session identity | `meeting-media-session-tracker.swift:22`, `:56-99` |
| While a recording runs, detection is scoped to the armed source, so a new call is never a new prompt and never a new recording | `meeting-monitor.swift:876-885`, `meeting-prompt-state-machine.swift:80`, `scheduled-meeting-notification-policy.swift:39` |
| The cheap recheck of an already tracked audio process exists but cannot run while recording, because it is gated on discovery mode | `meeting-signal-refresh-policy.swift:39-41`, `:191-204`, `meeting-monitor.swift:576-584` |
| What is left of Slack liveness during a recording is a Control Center line, and a sensor attribution is forced to read as full duplex | `meeting-monitor.swift:818-874`, especially `:858-870` |

The last two rows are the inferred half of the verdict. A stale positive attribution would mean the 20 second grace never started, so the notice may never have shown at all. That is consistent with one 61 minute recording and is not yet measured. Phase 0 and Q1 name the capture that settles it.

### 3.15 Why there is no split

No code path creates a second meeting from a running one. A new call while recording is merged by design: auto-record refuses while recording (`scheduled-meeting-notification-policy.swift:39`), the prompt is suppressed (`meeting-prompt-state-machine.swift:80`), and a recording is one meeting row from start to stop. The one handoff that does exist is the calendar recording switch, which stops one recording and starts another for a scheduled event (`muesli-controller.swift:5153-5192`). It is the pattern to generalise, not a call-boundary feature.
<!-- /ANCHOR:root-cause -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

### In Scope
- One shared end-signal reader for the armed source: the tracked mic client's input state, the assertion target's state, the camera attribution, and the window URL for a browser. It reads only retained objects and never a full CoreAudio enumeration while recording.
- One pure end policy with a rule per source class, and a table of what counts as reliable for each source, kept in code and in the catalog.
- A shared end policy: a reliable signal stops the recording at once with no prompt and one post-stop undo. An unreliable signal gets the 10 second countdown with Keep recording, then a stop, plus the silence safety net.
- A call-boundary split: close and transcribe the finished meeting, start a new one when the next call is a new call, merge only inside a short gap.
- A silence safety net for unreliable sources, configurable, with a notice that can be undone.
- A repair path that splits one stored long recording into separate meetings at detected boundaries or long silences, without losing audio or the transcript.
- A diagnostic command the operator runs before and after a real call, so every source's measurement is a dated row rather than a guess.
- Two notices: the countdown notice for unreliable sources and the post-stop undo for reliable ones. Both are visual work.
- Tests with fake audio-process, attribution, assertion and camera monitors, plus the records the change needs.

### Out of Scope
- Detection at the start of a call, helper attribution, the capture graph and the recording format.
- The Slack huddle window as a signal. The UI is out of process and Q7 asks whether it is worth an experiment.
- Any read of the operator's library, any repair of a real meeting, and any change to the running app during this packet.
- A new permission, a new network endpoint, or a second summary provider.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | One shared end-signal reader reports, for the armed source and only that source: the tracked mic client's input state, the assertion state, the camera state and, for a browser, whether the room URL is still in a window. It never runs a full CoreAudio enumeration while a recording is live |
| REQ-002 | A reliable end signal stops the recording at once, with no prompt and no countdown. The stop is one action, and a post-stop notice offers Undo for a bounded time without ever delaying the stop |
| REQ-003 | An unreliable source stops through the countdown notice: a live 10 second count and Keep recording, then the same stop path. The silence safety net runs beside it |
| REQ-004 | The end signal is classified per source, not per platform name: Slack desktop, Slack in a browser, Meet in a browser, Zoom, Teams, Webex in an app or a browser, FaceTime, and a call on another audio device each have a row and a test with a fake monitor. A source that stops giving its reliable signal falls back to the unreliable path |
| REQ-005 | A new call after a gap closes the finished meeting, transcribes it, and starts a new one; only a gap under the merge floor keeps one recording |
| REQ-006 | A silence safety net stops an unreliable recording after a configurable quiet period on both streams, and its notice can be undone in one click |
| REQ-007 | A stored long recording splits into separate meetings at boundaries or long silences, dry run first, audio kept, transcript moved by clock time |
| REQ-008 | A diagnostic command prints the assertions, the mic clients and the live stream levels for the current source, before and after a tab closes or a call ends, and names no meeting content |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-009 | The notices are rendered for review: the countdown in its counting and final states, the post-stop undo, and one shot that places the countdown beside the existing signal-lost notice |
| REQ-010 | Every new tunable is a stored setting with a readback and a Settings row: end grace, merge floor, split threshold, silence threshold, and the per-source reliability override, revised by the UI review fixes, 2026-12-17: end grace, merge floor, split threshold and silence threshold keep their Settings rows, while the per-source reliability override keeps its stored setting and readback for config and CLI use with its Settings page row dropped under a default taken in the review-fix pass |
| REQ-011 | Tests, catalog, playbook, changelog, markers, feature list, architecture note and the skill references follow the change, and the catalog says which source stops under which rule |
| REQ-012 | The browser path is proven against a real Meet call and a real Slack-in-browser call in the playbook, with the diagnostic output before and after the tab closes. The Slack desktop path is proven the same way |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: A fake Slack source that releases the mic for longer than the grace stops the recording at once, with no prompt, and one that releases it for less than the grace does not.
- **SC-002**: A fake browser source stops on the mic release even while a stale assertion and a stale sensor line both read positive, and the log names which signal won.
- **SC-003**: A fake browser source whose assertion clears but whose mic client is not tracked stops on the countdown path, never on silence alone, and the notice names the reason.
- **SC-004**: A fake audio-device source with no process and no assertion stops only through the silence net, and the countdown shows before it.
- **SC-005**: Three fake huddles separated by more than the split threshold produce three meetings, and the first is transcribed before the second starts.
- **SC-006**: A real long recording, split in dry run, prints the same cut points and the same segment counts as the apply run, and the dry run writes nothing.
- **SC-007**: The diagnostic command prints a dated row for every measured source, once with a call live and once after it ended, the rest carry a named class default, and no row holds meeting content.
- **SC-008**: The gate passes twice from the final tree, the build prints its `ok` line, and no existing auto-stop test changes except the one this packet names.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A per-process CoreAudio read while recording contends with the daemon | Dropped audio in the call being recorded | Recheck only the retained source objects, at the existing evaluation cadence, never a full enumeration; a test pins the call count |
| Risk | A stale Control Center line keeps reading as live | The end is still missed | The tracked process release wins over a sensor positive; both are logged with the decision |
| Risk | A browser leaves the assertion in a sibling tab | A closed Meet tab still does not stop | The mic release and the room URL are independent signals; the class table falls back instead of trusting the assertion alone |
| Risk | A silent stretch in a real meeting stops it early | A meeting is cut in half | Silence is the safety net, not the primary rule; long default, undo in the notice, opt-in |
| Risk | A reliable signal is wrongly classified | A prompt the operator did not want, or no prompt where one was needed | The class is measured per source in Phase 0 and stored as an override; a wrong class costs one setting change |
| Risk | The split duplicates audio on disk | Storage growth on a library with 130 meetings | Each half is a slice of the source; the source file is kept once; dry run prints the size before writing |
| Risk | Slack or a browser changes its signals | The rule silently stops firing | The end decision is logged with every signal and the chosen class, and the playbook scenario reads that log |
| Dependency | Packet 062 capture mode | It edits the same capture session lifecycle in `muesli-controller.swift` | Land 062 first, or confirm it touches no function the split edits; 066 requires the same |
| Dependency | `scripts/fork.sh` `TEST_FILTERS` | A suite not listed never runs in the gate | Add each new suite in the same commit as the test |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default |
|----|----------|----------------|------------------|
| Q1 | Does Slack keep a microphone client open between huddles in one app session? | It decides whether the end is a release, a sensor clear, or both, and whether the stale attribution in 3.14 is the whole story | Capture one diagnostics log across two real huddles, with the operator's yes, before the policy is fixed |
| Q2 | Does an ended auto-recorded call stop, or ask with a countdown first? | The operator answered: stop at once when the end is known. The countdown is only the fallback | Reliable: stop at once. Unreliable: countdown, then stop, with Keep recording |
| Q3 | What gap makes the next call a new meeting? | Too small splits one call in two, too large merges two calls | Merge under 10 seconds, split at 60 seconds, tunable |
| Q4 | Do in-flight recordings need a migration? | A packet that changes a stored row needs a rule for a recording that is live during the update | No migration expected: the split reuses `start_time`, `end_time`, `duration_seconds`, `raw_transcript` and the three audio paths, so the answer is a documented no unless the build needs provenance |
| Q5 | Does a split replace the original meeting row, or add rows and keep the original? | It decides whether the library shows one meeting or four | One transaction, one undo record, the original `.m4a` kept, the row set replaced |
| Q6 | Does the split apply to Zoom and Teams, or Slack first? | A wider default catches more merges and risks more false cuts | Every platform, because the policy is source-neutral; Slack is the tested case |
| Q7 | Does Slack post an IOKit assertion this app could read? | A second independent signal would make the stop the most reliable one in the tree | Measure one huddle; adopt only if the assertion is stable |
| Q8 | Is the silence safety net on by default, and at what length? | A wrong default cuts a real meeting | On for unreliable sources only, 10 minutes, range 5 to 30 |
| Q9 | Why does a closed Google Meet tab not stop the recording when the browser rule exists? | The browser rule is the one the code says works, so the miss points at the signal: the assertion is process-wide, the cache holds a meeting for 30 seconds, the probe gate can stall, and the browser's mic release is never read | Phase 0 measures the assertion list, the mic clients, the room URL and the system audio before and after closing a Meet tab and after leaving the call; the mic release and the room URL become independent signals |
| Q10 | What does "device" cover: a call on a headset, a phone call through Continuity, or an external USB device? | The operator listed "device etc" among the sources that must stop | Treat any source as ending when its process or device releases the mic and the call audio goes silent; classify a source with no process as unreliable, so it gets the countdown and the net |
| Q11 | Is the reliability class a platform fact or a per-call observation? | A browser that holds its mic client is reliable, one that hides it is not, and the class must not be hardcoded per app | Class per source from the measured signals, with a stored override and one log line per decision |
| Q12 | After a reliable stop, does the operator want an Undo notice or nothing? | "Stop with no prompt" is about the decision, not about the record. An undo is the only way back from a wrong end | A short post-stop notice with Undo, never a pre-stop prompt; the stop never waits for it |

### Recorded answers (2026-12-17)

| ID | Recorded answer | Kind | Date |
|----|-----------------|------|------|
| Q1 | Default taken under the overnight directive, 2026-12-17: no live huddle capture was taken. Slack desktop is classified reliable on a tracked input release past the grace with the sensor mic line as corroboration, and the Phase 0 capture stays with the operator in `scratch/manual.md` | Named default | 2026-12-17 |
| Q2 | Operator decision recorded: stop at once when the end is known. Reliable sources stop at once with a post-stop Undo notice, unreliable or corroborated sources show the live 10 second countdown with Keep recording and Stop now and then stop. Commit `63d3cd60` implements this in `MeetingCallEndPolicy` and `MeetingNotificationControllerTests` | Operator decision | 2026-12-17 |
| Q3 | Default taken under the overnight directive, 2026-12-17: merge under 10 seconds and split at 60 seconds, stored as `call_end_merge_floor_seconds` and `call_end_split_threshold_seconds` and tunable in Settings | Named default | 2026-12-17 |
| Q4 | Default taken under the overnight directive, 2026-12-17: no migration. The split reuses `start_time`, `end_time`, `duration_seconds`, `raw_transcript` and the audio path fields | Named default | 2026-12-17 |
| Q5 | Default taken under the overnight directive, 2026-12-17: one transaction and one undo record, the original `.m4a` kept, the original meeting row updated into the first segment and one new row inserted per later segment | Named default | 2026-12-17 |
| Q6 | Default taken under the overnight directive, 2026-12-17: every platform, because the policy is source-neutral, with Slack as the tested case | Named default | 2026-12-17 |
| Q7 | Default taken under the overnight directive, 2026-12-17: no Slack IOKit assertion is adopted without the live huddle measurement. Slack desktop uses the tracked input release with the sensor mic line as corroboration | Named default | 2026-12-17 |
| Q8 | Default taken under the overnight directive, 2026-12-17: on for unreliable sources only, 10 minutes by default, range 5 to 30 minutes, stored as `call_end_silence_threshold_seconds` | Named default | 2026-12-17 |
| Q9 | Default taken under the overnight directive, 2026-12-17: no live capture was taken. The code root cause recorded in section 3 is addressed by reading the tracked browser mic release and the live room presence outside the 30 second cache, with the assertion clearing and silence as fallbacks. The Phase 0 capture stays with the operator in `scratch/manual.md` | Named default | 2026-12-17 |
| Q10 | Default taken under the overnight directive, 2026-12-17: any source with no process is unreliable, so a headset, Continuity phone call or external device gets the countdown and the silence safety net | Named default | 2026-12-17 |
| Q11 | Default taken under the overnight directive, 2026-12-17: the class is per source from observed signals, with the stored `call_end_class_override` setting and one log line per decision naming the class, signal and ignored positive signals, revised by the UI review fixes, 2026-12-17. Default taken under the review-fix pass, 2026-12-17: the Settings page row and search index entry are dropped while the stored setting stays available through config and CLI | Named default | 2026-12-17 |
| Q12 | Default taken under the overnight directive, 2026-12-17: a short post-stop notice with Undo, shown after the stop and never before it, so the stop never waits for it | Named default | 2026-12-17 |

All twelve questions are answered or recorded as defaults taken under the overnight directive, 2026-12-17. Q2 keeps the operator decision already recorded. The six Phase 0 live captures in `plan.md` stay open for the operator in `scratch/manual.md`.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 9. CONTEXT

The report comes with one screenshot, `context/CleanShot 2026-12-14 at 16.11.53.png`: the
Today band with three finished cards and one red live card at "15:09, live 61m". It is
local-only, because it names a real call and a real time; `context/README.md` describes it.

The shot is the evidence for the merged recording and nothing else. This packet claims no
measurement from it, and every test uses a fake source and an invented call. Phase 0 of
`plan.md` names the diagnostics capture that settles whether Slack kept a microphone client
open between the three calls and why a closed Meet tab leaves the browser assertion in place.
The Google Meet report has no screenshot, and Phase 0 does not need one: the diagnostic
output is the evidence.
<!-- /ANCHOR:context -->
