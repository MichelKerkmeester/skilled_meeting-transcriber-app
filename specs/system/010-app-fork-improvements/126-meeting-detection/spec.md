---
title: "Feature Specification: Phase 126: meeting-detection"
description: "The operator picked three symptoms of automatic meeting detection: a recording that keeps running after the call ends, a wrong start prompt, and no start prompt, seen with Google Meet in a browser and Slack huddles. This packet traces start and end detection to the root causes that the code and read-only system probes prove, fixes them, and covers each fix with tests that fail before it."
trigger_phrases:
  - "meeting detection keeps recording"
  - "wrong start prompt"
  - "no start prompt"
  - "meeting end signal reader"
  - "browser meeting candidate"
  - "call end room gone"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 126: meeting-detection

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0, the operator's reported defect |
| **Status** | In Progress: five rounds landed on `w126`. The r126c review found two P1 and six P2 defects in the third-round range, and the operator decision of 2026-12-21 dropped the standalone room-gone end entirely, which resolves the three accessibility tab walk findings by removal. The fourth round fixed the five findings on the kept paths at the root with fail-before and post-fix gate evidence. The fifth round fixed the P1 and the four P2 defects the r126d review found in it. The final tree builds clean and passes the full gate twice, and the no-start-prompt symptom, the closed-tab-while-the-browser-keeps-the-mic case and the live reproduction stay with the operator |
| **Created** | 2026-12-21 |
| **Branch** | `w126` |
| **Parent Spec** | ../spec.md |
| **Phase** | 126 of 010-app-fork-improvements |
| **Predecessor** | 067-call-end-detection |
| **Successor** | None |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, every requirement has a dated verification line, and the closing records name the commits, the gate counts and the operator items that need a live call capture. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the root causes this lane can prove from the code and from read-only system probes, in start detection (`meeting-candidate-resolver.swift`, the prompt path through `meeting-prompt-state-machine.swift` and the call notice in `controller.swift`) and in end detection (`meeting-end-signals.swift`, `meeting-call-end-policy.swift`, the source liveness flow in `meeting-monitor.swift`). It covers three fixes with failing tests, the suite registration, the records and the summary.

It does **not** change the capture pipeline, the recording format, the transcription model, the prompt UI look, the settings definitions, the database schema or any folder. It does not drive the installed app, take a live call capture or read the operator's library, because the lane rules forbid it and packet 067 left the same captures with the operator.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

> Operator report, 2026-12-21 11:12, quoted in `lanes/open-findings.md`: "also automatic meeting detection and meeting close detection desont work properly yet". Through the ask tool the operator picked the symptoms "Keeps recording after call", "Wrong start prompt" and "No start prompt", seen with "Google Meet (browser)" and "Slack huddle".

The same entry notes that the installed build is stale, so part of what the operator saw may already be fixed on the integ head. This packet fixes what the current code provably gets wrong and names the rest as operator items that need a live capture on a fresh install.

### Problem Statement

Three defects in the detection code produced the picked symptoms. A tracked call client that quits or loses its CoreAudio object read as an unavailable signal instead of a released one, so the end never fired. A browser room that leaves every window could not end the call on its own while the browser process keeps input for other tabs, and the room-gone end built for that gap across three rounds was dropped by the operator decision of 2026-12-21 after no review round could prove it safe, so that case stays an open item for the operator live capture. A browser tab that runs input without output, which is dictation or a voice memo and not a call, still resolved into a meeting candidate and prompted.

### Purpose

Make the end signal honest when the source client disappears, stop prompting for browser mic use that is not a call, and keep the room signal a corroborating signal only under the operator decision of 2026-12-21, each proven by a test that fails on the unfixed code.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

No live call capture was taken: the lane rules forbid driving the installed app, and packet 067 recorded the same limit (its Q1 and Q9 defaults, 2026-12-17). Two read-only probes ran on this Mac on 2026-12-21, reading exactly what the detector reads.

```text
$ swiftc detector-probe.swift && ./detector-probe   (CoreAudio process objects + AX document probe)
== CoreAudio process objects ==
pid=1209 bundle=com.tinyspeck.slackmacgap.helper input=false output=false
pid=1210 bundle=com.tinyspeck.slackmacgap.helper input=false output=false
pid=796  bundle=com.tinyspeck.slackmacgap input=false output=false
pid=793  bundle=at.studio.AsideBrowser input=false output=false
pid=69104 bundle=at.studio.AsideBrowser.helper input=false output=false
pid=1421 bundle=com.elgato.WaveLink input=true output=true
pid=45103 bundle=com.skilled.transcriber input=true output=false
== Default input device running somewhere ==
defaultInputDevice=161 isRunningSomewhere=true err=0
== AX document probe per running browser-like app ==
at.studio.AsideBrowser: windows=4 withDocumentURL=4
com.tinyspeck.slackmacgap: windows=1 withDocumentURL=1

$ ./slack-window-probe   (AX document and title shape on the running Slack window)
slack windows=1
window[0] focused=true doc=present host=(no host) containsHuddle=false title=present containsHuddle=false length=50
```

What the probes establish: CoreAudio process objects persist after audio stops with both flags false, so a call end usually reads as a flag change and only reads as an object loss when the process quits or the object is torn down. The accessibility document probe works on this Mac for a Chromium browser and for Slack. WaveLink holds input and output continuously and is not a meeting app, so the full-duplex rule must keep rejecting input-only attribution rather than aggregate directions per app. No probe measured a live huddle or a live Meet call, and no probe output names a meeting, a person or a URL.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:root-cause -->
## 3. ROOT CAUSE, AS FOUND IN THE CODE

### 3.1 End detection: a vanished client reads as unavailable, never as released

`MeetingEndSignalReader.read` in `app/native/sources/native-app/meeting-end-signals.swift` refreshes only the retained process objects and filters them to the armed source. When no retained object matches the source any more, it reports `input = .unknown` and `trackedClientAvailable = false`. `AudioProcessAttributionCollector.refreshTrackedProcesses` drops an object whose pid read fails or whose process quit, so a source client that disappears mid-recording takes this path. The rule then degrades to the unreliable variant (`MeetingCallEndPolicy.defaultRule`), `evaluate(.inputRelease)` returns nil for an unknown input, and `observe` clears `inputReleasedSince` on every unknown read, so even a pending release timer is wiped. The recording keeps running with no end signal left.

### 3.2 End detection: a gone room cannot end a browser call on its own, and the end built for it was dropped

For browser sources the end rule carries `.roomGone` only as the corroborating signal (`MeetingCallEndPolicy.defaultRule`, the `.slackBrowser, .meetBrowser, .zoomWeb, .teamsWeb, .webexWeb` row), so a room that left every window changed nothing while the primary input release never came. The browser process shares one mic client across tabs, so closing the Meet tab or leaving the call page does not release the process input when another tab holds it, and the recording kept running. The first round closed that gap with a standalone room-gone end (`roomGoneEnd` in `meeting-call-end-policy.swift`), the second round made the presence read tab aware so a background meeting tab kept the call alive, and the third round walked the accessibility tab groups first so a denied Automation prompt could not blind the closed-tab end. The r126c review then found that the accessibility walk reports a false gone for windows it never enumerates, that no test executes the production walk, and that the walk costs O(tabs) synchronous IPC every poll with no deadline. After three review rounds could not prove the room-gone end safe, the operator decided on 2026-12-21 to drop it entirely (ADR-001). The fourth round removed `roomGoneEnd`, restored `decide` to the pre-lane policy where the room signal corroborates only, removed the accessibility tab walk, the all-tab ScriptingBridge enumeration, their probes and their tests, and restored `openRoomPresence` to the pre-lane front-document read. A closed call tab whose browser process keeps the mic for other tabs no longer stops the recording, and that case stays an open item for the operator live capture (Q6).

### 3.3 Start detection: browser mic use without a call resolves into a prompt

`MeetingCandidateResolver.bestBrowserAudioProcess` in `app/native/sources/native-app/meeting-candidate-resolver.swift` requires only `isRunningInput` for a browser process. A tab running dictation or a voice memo web app therefore resolves into a URL-less candidate with platform `.unknown`, and the prompt path (`MeetingPromptStateMachine.evaluate` then `presentMeetingDetection` in `controller.swift`) shows "Meeting detected" for it. The dedicated-app rule already requires full duplex on the attributed process for exactly this reason (`bestMeetingAudioProcess`, pinned by "all dedicated apps reject input-only audio attribution"), and the browser rule was the loose end. URL-backed branches are unaffected: a focused meeting URL still resolves before the mic flips, and a meeting URL plus an input process still resolves through `activeInputProcess`.

### 3.4 What this packet does not claim

The probes did not measure a live huddle or a live Meet call, so this packet does not claim which of these defects the operator hit on the stale installed build. The start-path gates that a live capture must still settle are named in section 10: the episode-gated audio enumeration in `MeetingSignalRefreshPolicy`, the single-process full-duplex requirement against Slack's real helper layout, and the browser URL probe against Chrome's accessibility behavior. Per-app aggregation of input and output directions was considered and rejected: the probe shows separate helper processes, and aggregating directions across an app would call a voice memo plus a notification sound a call.

### 3.5 Review round: the quit release never reached the policy in the running service

Two independent reviews of the first-round range (`r126-summary.md`, `w126-main-review.md`) found that the remembered-client release worked only in the reader's unit tests, which kept feeding the stale tracked list. `AudioAttributionService.activeInputProcesses` overwrites its stored list with the pruned refresh result, and source liveness never runs a full enumeration (`MeetingMonitoringMode.allowsFullAudioAttribution` is discovery only, `meeting-signal-refresh-policy.swift`), so the poll after a quit arrives with an empty list. The reader's empty-list branch read `.unknown`, `observe` wiped the pending release timer and the rule degraded to unreliable, so the advertised quit-client end never fired in production. The same reviews found the opposite defect in the same path: a transient refresh miss, a recreated CoreAudio object or a failed property read while the process still runs, read as released and armed the release end, so a device switch could stop a live call. The review round fixes both in `MeetingEndSignalReader.read` (`meeting-end-signals.swift`): the remembered-client check runs in every branch, including an empty list, and a vanished remembered client reads released only when every remembered same-app client is confirmed gone through an injectable process liveness probe that defaults to `NSRunningApplication` and `kill(pid, 0)`. A live process that merely lost its CoreAudio object stays unknown. The attribution service itself is unchanged: the reader's own memory plus the pid probe make the pruning harmless for the quit case, and re-enumerating during liveness stays forbidden by the mode policy.

### 3.6 Review round: the room presence read was tab-blind, and the tab-aware read was removed with the room-gone end

`BrowserMeetingActivityCollector.openRoomPresence` read each window's `kAXDocumentAttribute`, which names only the front tab (`browser-meeting-activity-collector.swift`), so a meeting tab sitting in the background of its window read as a gone room. Because the first round made a gone room an independent end (`meeting-call-end-policy.swift` `roomGoneEnd`), switching to another tab during a live call stopped the recording after the grace while the call and the mic continued. The second round made the read tab aware and async through a deadline-bound ScriptingBridge enumeration of every tab of every window. The fourth round removed that enumeration together with the room-gone end under the operator decision of 2026-12-21 and restored the pre-lane front-document read, so a background meeting tab can read as a lost room again, which is harmless while nothing reads a gone room as an end.

### 3.7 Review round decision: the duplex gate keeps the single-process requirement, with evidence

A review found that the single-process full-duplex guard in `bestBrowserAudioProcess` rejects a URL-less browser call whose input and output sit on separate processes, and asked for a fix or an evidence-backed explanation. The review round keeps the guard and records the evidence. Chromium runs its audio service in one sandboxed utility process on macOS that handles both input and output streams (`services/audio/README.md` in the Chromium source: the audio service runs in a separate process on Windows, Mac sandboxed and Linux), so a Chromium call's directions sit on one process and the split layout does not occur for Chrome, Arc, Edge and Brave. WebKit captures getUserMedia audio in the tab's WebContent process through CoreAudio directly, so a Safari tab's directions sit on one process as well. The public WebKit documentation is weaker than the Chromium source, so the residual question stays with the operator capture in Q1 and Q2. The collector also filters output-only processes out of the discovery list (`AudioProcessAttributionCollector.activeInputProcesses` guards `isRunningInput`, `audio-process-attribution-collector.swift`), so the resolver cannot even see a split output process today, and supporting the layout would need a collector change plus direction aggregation, which section 3.4 records as measured and rejected as unsafe. The discovery sensor-fabricated process staying input-only matches REQ-006, and sensor-only evidence cannot distinguish dictation from a call, so no resolution path is added. The residual case, a real call seen only through Control Center attribution, stays with Q3.

### 3.8 Second review round: the accessibility tab walk, removed with the room-gone end

The r126b review of the review-round range found that `openRoomPresence` answered gone only through the ScriptingBridge all-tab enumeration, so an Automation denial, a dismissed consent prompt or a 1.8 second deadline overrun left the room `.unknown` forever and the closed-tab end never fired, which is the keeps-recording symptom for a Meet call in a background tab. The second review round added the accessibility tab-group walk (`axAllTabURLs` in `browser-meeting-activity-collector.swift`) with positive-evidence completeness, a nil `windows` answer reading inconclusive and a shared cancel token checked between Apple Events. The r126c review then found that the walk reports a false gone for windows whose tabs are not exposed as a direct tab group child, that no test executes the production walk, and that it blocks a cooperative thread for O(tabs) synchronous IPC every poll with no deadline. The operator decision of 2026-12-21 removed the walk, the ScriptingBridge enumeration, their probes and their tests together with the room-gone end, which resolves all three findings by removal rather than by repair.

### 3.9 Second review round: a transient miss blinded liveness tracking, and a stale read outlived its session

The same review found that a transient CoreAudio object loss emptied the attribution service tracked list for the rest of the call: source liveness never runs a full enumeration, the service overwrote its list with the pruned refresh result, and a failed `IsRunningInput` property read emitted `false`, which the reader read as released. A Slack huddle that ended with the app still open then kept recording until the 600 second silence net. The second review round keeps a pruned entry whose process still runs remembered by pid in `AudioAttributionService` and re-acquires its recreated object through a throttled pid-scoped enumeration (`processActivities(pids:)` in `audio-process-attribution-collector.swift`) that also sees clients whose input already stopped, while a dead process leaves tracking so the quit release still fires. A failed input flag read now drops the entry instead of emitting false, so the reader reads unknown through its liveness probe. The review also found that an evaluation awaiting the room read resumed after a stop, mutated the reset reader state and emitted its decision, because cancellation does not abort the ScriptingBridge continuation. `MeetingEndSignalReader` now carries a generation that `reset()` increments, a read that loses its generation or its task returns `.unavailable` without observing, and `evaluateNow` rechecks cancellation, the started flag and the monitoring mode after the read and before every end decision handler call.

### 3.10 Fourth review round: the operator drops the room-gone end and the kept paths are hardened

Where this section changes mechanics named in sections 3.5 to 3.9, this section is the current state. The r126c review of the third-round range (`~/transcriber-recovery/lanes/r126c-summary.md`, range `28be8511..ccb7a01b`) found two P1 and six P2 defects. The operator decision of 2026-12-21 resolved the three accessibility tab walk findings by removing the walk and the room-gone end entirely (section 3.2, ADR-001), and the fourth round fixed the five findings on the kept paths at the root. The re-acquisition no longer waits for a mic evidence episode: the episode gate now applies to full discovery only, so a transient miss at call end re-acquires independently of the mic evidence, and the re-acquire enumeration runs only inside a bounded 30 second recovery window per stale entry instead of on every poll (`meeting-monitor.swift`, `audio-process-attribution-collector.swift`). Liveness and re-acquisition key on `ProcessIdentity`, which pairs the pid with the process start time read through proc_pidinfo, so a pid reused after the original process quit reads as gone instead of alive, and a re-acquired activity merges only when its bundle and start time match the remembered entry. `MeetingEndSignalReader` is now an actor, so the reader state is serialized on one executor and a stop cannot land between the stale-read check and the state update, which replaces the unsynchronized generation token. The default-wiring tests read the real collector paths, an unreadable object id, a live pid enumeration and a real host enumeration, instead of stubbing every production seam.

### 3.11 Fifth review round: the kept paths run in a real recording

Where this section changes mechanics named in section 3.10, this section is the current state. The r126d review of the fourth-round range (`~/transcriber-recovery/lanes/r126d-summary.md`, range `ccb7a01b..da4c52c6`) found one P1 and four P2 defects, and every one held up in the code.

- **Suppression stopped the tracked refresh.** A recording calls `suppressWhileActive`, which sets the global suppression to a distant future, and `MeetingSignalRefreshPolicy.decision` required no suppression for every CoreAudio read. The tracked refresh, the re-acquisition and the recovery window therefore never ran while a meeting recorded. Suppression now gates the full discovery attribution only (`meeting-signal-refresh-policy.swift`). The refresh now runs on every poll of a recording, so a pass that changed nothing no longer wakes the detector.
- **An orphaned test still asserted the dropped end.** It built a rule with the gone room as its primary signal, which no source produces. It now takes the rule the app builds and asserts that the call stays alive.
- **An unread start time proved too much.** It read as alive when the current read failed and as another process when the remembered value was missing. `ProcessIdentity` now reads the kernel answer: no process, or another user's process behind a known start time, is gone. Every other missing value is unverifiable, and then only a different app behind the pid proves the client gone. A tracked refresh fills in a missing start time, and a client remembered without one merges again only when the found process already ran at the loss.
- **The default-wiring tests could pass without an assertion.** They looped over a host list that can be empty. They now drive the real collector over one synthetic audio object and compare the host enumeration with an independent read of the same list.
- **The cleanup could wipe the next session.** `performStop` suspended on the reader reset before it registered its cleanup task. A stop now registers the whole cleanup before it suspends and chains it behind the previous one, a start waits for the chain, and a start, stop or mode change that was overtaken while it waited installs nothing (`meeting-monitor.swift`).
<!-- /ANCHOR:root-cause -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

### In Scope
- Fix the end signal reader so a source client observed running input that disappears reads as released with the tracked client still available (`meeting-end-signals.swift`).
- Drop the standalone room-gone end under the operator decision of 2026-12-21, restore the room signal to corroborating only, and remove the accessibility tab walk, the all-tab ScriptingBridge enumeration and their probes and tests (`meeting-call-end-policy.swift`, `browser-meeting-activity-collector.swift`).
- Fix the candidate resolver so a URL-less browser audio candidate requires full duplex on the attributed process, and keep the sensor-fabricated liveness process duplex while an armed source is tracked (`meeting-candidate-resolver.swift`, `meeting-monitor.swift`).
- Harden the kept paths from the r126c review: episode-independent re-acquisition inside a bounded recovery window, process identity keying, an actor-serialized reader and default-wiring tests (`meeting-monitor.swift`, `audio-process-attribution-collector.swift`, `meeting-end-signals.swift`).
- Fix the r126d review: tracked refresh under prompt suppression, what an unread start time proves, cleanup ordering, and tests that assert (`meeting-signal-refresh-policy.swift`, `audio-process-attribution-collector.swift`, `meeting-end-signals.swift`, `meeting-monitor.swift`).
- Cover each fix with tests that fail on the unfixed code, register the new suites in `scripts/gate-config.sh`, and update the pinned resolver fixtures that encoded the input-only browser behavior.
- Record the trace, the probes, the verification and the operator items in this packet and the lane summary.

### Out of Scope
- Live call captures and any drive of the installed app - the lane rules forbid it and the captures stay with the operator.
- The prompt UI look - no visual change is needed; the existing notice keeps its design-system tokens.
- Per-app aggregation of audio directions, the Slack huddle window as a start signal, and Safari WebContent attribution - each needs a live measurement first, and the first was measured and rejected as unsafe.
- The capture pipeline, recording format, transcription, summary, settings definitions, database schema and folders.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| app/native/sources/native-app/browser-meeting-activity-collector.swift | Modify | Round 4: the accessibility tab walk, the all-tab ScriptingBridge enumeration and their probes are removed and `openRoomPresence` is restored to the pre-lane front-document read, with a comment naming why a background-tab miss is harmless while the room signal corroborates only |
| app/native/sources/native-app/audio-process-attribution-collector.swift | Modify | Round 3: keep a transiently lost client remembered by pid in a stale set outside the tracked set, re-acquire it through a throttled pid-scoped enumeration, and drop the entry on a failed input flag read. Round 4: `ProcessIdentity` pairs the pid with the process start time read through proc_pidinfo, and each activity carries its start time |
| app/native/sources/native-app/meeting-end-signals.swift | Modify | Remember source clients observed running input, read a confirmed quit as released in every branch including the pruned empty list, and keep a transient object loss unknown. Round 3: discard a read that lost its generation to a reset. Round 4: the reader is an actor, so its state is serialized on one executor, and liveness keys on `ProcessIdentity` |
| app/native/sources/native-app/meeting-call-end-policy.swift | Modify | Round 1 added the room-gone independent end. Round 4 removed it under the operator decision of 2026-12-21, so the file is byte-identical to the pre-lane tree and the room signal corroborates only |
| app/native/sources/native-app/meeting-candidate-resolver.swift | Modify | Require full duplex for URL-less browser audio candidates |
| app/native/sources/native-app/meeting-monitor.swift | Modify | Keep the sensor-fabricated liveness process duplex while an armed source is tracked. Round 3: recheck cancellation, started state and the monitoring mode after every read and before every end decision. Round 4: the episode gate applies to full discovery only, the re-acquire enumeration runs inside a bounded 30 second recovery window per stale entry, and a re-acquired activity merges only on bundle and start time match |
| app/native/tests/transcriber-tests/meeting-end-signals-tests.swift | Create | New suite for the reader fixes. Round 3: the stale read after reset test. Round 4: the suspended-probe reset from a separate task, the identity handoff to the liveness probe and the default refresh wiring read |
| app/native/tests/transcriber-tests/meeting-end-signals-integration-tests.swift | Create | Integration suite driving the attribution service, the reader and the policy through a quit. Round 3: the transient miss, prune and real end recovery test. Round 4: the re-acquire without mic evidence, the bounded recovery window expiry, the mismatched identity refusal and the real host enumeration wiring test |
| app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift | Modify | Round 1 appended the room-gone tests. Round 4 removed them with the room-gone end and kept the assertion-clear guard |
| app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift | Modify | Browser duplex tests and fixture updates |
| app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift | Modify | Round 3 added the pure all-tab parsing tests, deadline and cancel tests, and the accessibility and ScriptingBridge composition tests. Round 4 removed them with the tab walk, so the file is byte-identical to the pre-lane tree |
| app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift | Create | Round 3: the stale entry, re-acquisition and failed input read tests through the injectable property seams. Round 4: the process start time read, the reused-pid liveness, the start time comparison and the default collector wiring tests |
| app/native/sources/native-app/meeting-signal-refresh-policy.swift | Modify | Round 5: prompt suppression gates the full discovery attribution only |
| app/native/tests/transcriber-tests/meeting-signal-refresh-policy-tests.swift | Modify | Round 5: source liveness with suppression on |
| app/native/tests/transcriber-tests/meeting-detection-service-tests.swift | Create | Round 5: the service driven through its own evaluation while suppressed, and overlapping start, stop and mode changes |
| scripts/gate-config.sh | Modify | Register MeetingEndSignalReaderTests and MeetingEndSignalReaderIntegrationTests. Round 3: register BrowserMeetingActivityCollectorTests and AudioProcessAttributionCollectorTests. Round 5: register MeetingSignalRefreshPolicyTests, MeetingMonitoringModePolicyTests, AudioAttributionServiceTests and MeetingDetectionServiceTests |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set
```text
app/native/sources/native-app/meeting-end-signals.swift
app/native/sources/native-app/meeting-call-end-policy.swift
app/native/sources/native-app/browser-meeting-activity-collector.swift
app/native/sources/native-app/audio-process-attribution-collector.swift
app/native/sources/native-app/meeting-candidate-resolver.swift
app/native/sources/native-app/meeting-monitor.swift
app/native/tests/transcriber-tests/meeting-end-signals-tests.swift
app/native/tests/transcriber-tests/meeting-end-signals-integration-tests.swift
app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift
app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift
app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift
app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift
app/native/sources/native-app/meeting-signal-refresh-policy.swift
app/native/tests/transcriber-tests/meeting-signal-refresh-policy-tests.swift
app/native/tests/transcriber-tests/meeting-detection-service-tests.swift
scripts/gate-config.sh
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | A source client observed running input whose process quits reads as `input = .released` with `trackedClientAvailable = true` even after the service prunes its object, a live process that loses its object still reads unknown, and a client that never ran input still reads unknown, proven by `MeetingEndSignalReaderTests` and `MeetingEndSignalReaderIntegrationTests` |
| REQ-002 | A release timer already running survives the service pruning the client object afterwards, and a transient object loss with a live process never arms a release, proven by `MeetingEndSignalReaderTests` |
| REQ-003 | A quit client past the grace ends the call through `MeetingCallEndPolicy.decide` with the reliable rule and the stop-now action, proven by `MeetingEndSignalReaderTests` |
| REQ-004 | A room gone from every tab past the grace ends a browser call while the browser process keeps input, with `input_running` named in the ignored positive signals, a room gone within the grace does not, and a meeting tab in the background keeps the call alive, proven by `MeetingCallEndPolicyTests`. Superseded by ADR-001, the operator decision of 2026-12-21 that dropped the standalone room-gone end |
| REQ-005 | An unreliable browser rule ends on a gone room through the countdown path, and an assertion clear is not an alternative end while the tracked input runs, proven by `MeetingCallEndPolicyTests`. The room-gone half is superseded by ADR-001, the assertion-clear guard is kept |
| REQ-006 | A browser tab running input without output resolves into no candidate without a meeting URL, with a meeting URL it still resolves, and with input and output it still resolves without a URL, proven by `MeetingCandidateResolverTests` |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | The new suite `MeetingEndSignalReaderTests` is registered in `scripts/gate-config.sh` in the same commit as the tests |
| REQ-008 | The build prints its ok line and both gate runs pass with zero failures and equal counts at or above 3800 tests |
| REQ-009 | The feature catalog, the manual testing playbook and the changelog match the changed behavior, and their checkers pass |
| REQ-010 | The operator items that need a live capture on a fresh install are named in the lane summary and in section 10 |
| REQ-011 | The quit-client release reaches the end policy through the running attribution service after the service prunes the vanished client out of its tracked list, proven by `MeetingEndSignalReaderIntegrationTests` |
| REQ-012 | A transient refresh miss with a live process reads unknown and never arms the release end, proven by `MeetingEndSignalReaderIntegrationTests` and `MeetingEndSignalReaderTests` |
| REQ-013 | A meeting tab that is not the front tab of its window keeps the call alive while its input runs, and a room gone from every tab still ends the call, proven by `MeetingCallEndPolicyTests`. Superseded by ADR-001, the operator decision of 2026-12-21 that dropped the standalone room-gone end and restored the front-document presence read |
| REQ-014 | The MUE-063 precondition allows the Chrome, Arc and Slack steps and their pass criteria to be reached on the documented operator setup |
| REQ-015 | A closed meeting tab ends the call while its input keeps running even when the ScriptingBridge probe is denied or inconclusive, because the accessibility tab walk answers the room state without an Automation grant, proven by `closedTabEndsCallWhenScriptingBridgeProbeDenied` and the collector composition tests in `BrowserMeetingActivityCollectorTests`. Superseded by ADR-001, the operator decision of 2026-12-21 that removed the accessibility tab walk with the room-gone end |
| REQ-016 | A nil windows answer from the ScriptingBridge enumeration reads inconclusive, never a complete empty browser, proven by the `allTabProbeResult` parsing tests in `BrowserMeetingActivityCollectorTests`. Superseded by ADR-001, the enumeration and its parsing tests were removed with the room-gone end |
| REQ-017 | The all-tab deadline cancels the in-flight tab walk through a shared token checked between Apple Events, and a late completion after the deadline is discarded, proven by the `allTabURLsWithDeadline` tests in `BrowserMeetingActivityCollectorTests`. Superseded by ADR-001, the tab walk and its deadline tests were removed with the room-gone end |
| REQ-018 | A transient object loss with a live process keeps the client remembered by pid and re-acquired through a throttled pid-scoped enumeration, so a real call end with the app still open still fires, proven by `transientMissThenPruneThenRealEndFires` in `MeetingEndSignalReaderIntegrationTests` |
| REQ-019 | A failed input flag read drops the tracked entry instead of emitting false, so it reads unknown through the reader liveness probe rather than a false release, proven by `AudioProcessAttributionCollectorTests` |
| REQ-020 | A read that loses its generation to a reset returns unavailable without mutating the fresh reader state, and the monitor rechecks cancellation and the monitoring mode before every end decision, proven by `readInterruptedByResetReturnsUnavailable` in `MeetingEndSignalReaderTests`. Round 4 replaced the generation token with an actor-serialized reader under REQ-024 |
| REQ-021 | The standalone room-gone end is removed, the room signal corroborates only, and the accessibility tab walk, the all-tab ScriptingBridge enumeration, their probes and their tests are removed, proven by the pre-lane policy and collector tests passing on the final tree, under ADR-001, the operator decision of 2026-12-21 |
| REQ-022 | A transiently lost client is re-acquired independently of the mic evidence episode and only inside a bounded 30 second recovery window per stale entry, proven by `callEndWithoutMicEvidenceStillReacquires` and `staleEntryExpiresOutsideRecoveryWindow` in `MeetingEndSignalReaderIntegrationTests` |
| REQ-023 | Liveness and re-acquisition key on the process start time read through proc_pidinfo, so a pid reused after the original process quit reads as gone and a re-acquired activity merges only on bundle and start time match, proven by `defaultLivenessTellsReusedPIDApart`, `processStartTimeReadSucceedsForLivePID`, `startTimeComparison`, `rememberedClientHandsIdentityToLivenessProbe` and `reacquireRefusesMismatchedIdentity` |
| REQ-024 | The reader state is serialized on its own actor, so a reset from a separate task invalidates an in-flight read, proven by `resetFromSeparateTaskInvalidatesInFlightRead` in `MeetingEndSignalReaderTests` |
| REQ-025 | The default wiring reads the real collector paths instead of stubbed seams, proven by `defaultRefreshWiringReadsUnreadableObjectAsUnknown`, `defaultCollectorDropsUnreadableObject`, `pidScopedEnumerationResolvesSyntheticObject`, `defaultCollectorEnumeratesHost` and `defaultServiceWiringRunsTheCollector` |
| REQ-026 | The tracked refresh and the re-acquisition run while a recording suppresses the start prompt, and suppression still stops the full discovery scan, proven by `suppressionGatesDiscoveryOnly` and by `trackedRefreshRunsWhileSuppressed`, which goes through the service evaluation and the policy |
| REQ-027 | A quit client never reads as alive because a start time is unreadable, and a live client remembered without a start time can be merged again, proven by `reapedPIDReadsGone`, `unreapedPIDReadsGone`, `foreignProcessBehindRememberedPIDReadsGone`, `unverifiableIdentityFallsBackToBundle`, `refreshFillsMissingStartTime`, `laterStartTimeReplacesUnreadIdentity` and `reacquireWithoutRememberedStartTime` |
| REQ-028 | A stop, start or mode change that lands inside the cleanup of another one neither loses the new session nor installs a stale loop, proven by `startWaitsForStopCleanup`, `overtakenModeChangeInstallsNothing` and `startInstallsTheModeThatIsCurrentWhenItResumes` |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- **SC-001**: `MeetingEndSignalReaderTests` fails on the unfixed tree for the quit-client and release-timer tests and passes after the fix.
- **SC-002**: The room-gone tests in `MeetingCallEndPolicyTests` failed on the unfixed tree and passed after the first-round fix, and were removed with the room-gone end under ADR-001 in round 4, while the assertion-clear guard passes on both trees.
- **SC-003**: The browser duplex tests in `MeetingCandidateResolverTests` fail on the unfixed tree for the input-only cases and pass after the fix, with the URL-backed guards passing on both.
- **SC-004**: Both gate runs from the final tree pass with zero failures and equal counts at or above 3800 tests, and the build prints its ok line.
- **SC-005**: `validate.sh --strict` prints `RESULT: PASSED` for this packet.
- **SC-006**: `MeetingEndSignalReaderIntegrationTests` fails on the pre-review tree inside the fail-before gate (`gate-failbefore-round2.log`, 8 issues across the 2 tests) and passes after the review-round fixes.
- **SC-007**: The tab-aware presence tests in `MeetingCallEndPolicyTests` pinned the background meeting tab alive, the room gone from every tab ended, and the inconclusive read unknown in rounds 2 and 3, and were removed with the tab walk under ADR-001 in round 4.
- **SC-008**: The round-4 tests fail with the fix reverted and pass after: the episode-gate and recovery-window tests fail with the old gate reverted, the identity merge test fails with the merge guard reverted, and the actor reset test passes five consecutive runs.
- **SC-009**: The round-5 tests fail with each fix reverted (`gate-round5-failbefore-gate.log`, `-identity.log`, `-collector.log`, `-lifecycle.log`, `-reader.log`) and pass after.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Packet 067-call-end-detection | It owns the end rule table and the reader this packet edits | Keep the rule table shape and extend `decide` only for the room signal |
| Risk | A vanished client reads as released on a transient HAL failure | A false end during a live call | The reader reads released only when the process is really gone, proven by the liveness probe tests and the integration suite |
| Risk | A gone room ends a call while the user only switched tabs | A stop the operator did not want | Resolved by removal under ADR-001: the room signal corroborates only and never ends a call on its own, so a background-tab miss in the front-document read is harmless |
| Risk | The duplex requirement misses a real browser call whose directions split across processes | No prompt for that call | URL-backed branches are unchanged, and the split-layout case needs a live measurement before any widening |
| Risk | Parallel lanes edit the same detection files | Rebase conflicts | Keep commits small and touch only the named files |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: The reader still refreshes only retained process objects and never runs a full CoreAudio enumeration while recording, pinned by the existing tracked-recheck test.
- **NFR-P02**: The reader remembering vanished clients adds one set lookup per evaluation, under 1 ms.

### Security
- **NFR-S01**: No new permission, network call or data read; the probes printed bundle ids and booleans only, never URLs, titles or meeting content.

### Reliability
- **NFR-R01**: An unavailable observation still never counts as an end for a client that never ran input, pinned by `neverRunningClientStaysUnknown`.
- **NFR-R02**: `.unknown` still never counts as an end, pinned by the existing `unavailableSignalIsUnknown` test.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: an empty tracked process list with no remembered client reads unknown, exactly as before.
- Maximum input: a source app with several helper processes remembers each running client and reads released only when none of them runs input any more.
- Failure path: a transient HAL read failure drops a client for one read while its process runs, the read stays unknown and never arms a release, pinned by `transientDropWithLiveProcessStaysUnknown` and `transientObjectLossWithLiveProcessStaysUnknown`.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 8/25 | Four source files, three test files, one gate registration, no new component |
| Risk | 10/25 | End-decision behavior changes for quit clients and gone rooms, each behind a grace and an undo |
| Research | 12/20 | Full trace of start and end paths plus two read-only system probes, no live capture possible |
| **Total** | **30/100** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Q1: Does the operator's Slack huddle run input and output on one process or split across the main process and helpers? A live diagnostics capture on a fresh install settles it, and per-app aggregation stays rejected until then.
- Q2: Does Chrome on the operator's Mac expose the tab document URL through accessibility, and does the Meet tab sit in the front window? A live capture settles which start-path gate misses.
- Q3: Does the audio attribution episode ever starve discovery on the operator's setup, for example a call on a non-default input device while the sensor stream is down? A live capture with the detector log settles it.
- Q4: Which of the three picked symptoms still reproduce on a fresh install of the integ head? The findings entry names the installed build as stale, so the operator confirms after installing.
- Q5: Closed on 2026-12-21 by ADR-001. The per-browser accessibility tab layout question died with the accessibility tab walk, which the operator decision removed together with the room-gone end.
- Q6: Does a closed call tab whose browser process keeps the mic for other tabs need to stop the recording, and if so through which signal? The operator decision of 2026-12-21 dropped the standalone room-gone end after three review rounds could not prove it safe, so this case no longer stops the recording and stays an open item. The operator live capture on a fresh install settles whether the mic client release covers the real closed-tab cases or a new signal is needed.
<!-- /ANCHOR:questions -->

---
