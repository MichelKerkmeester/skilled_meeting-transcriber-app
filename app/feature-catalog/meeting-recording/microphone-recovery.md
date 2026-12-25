---
title: "Microphone recovery"
description: "When the microphone track stops delivering samples during a meeting, Skilled Transcriber opens a recovery episode and asks the microphone recorder for a new capture attempt."
trigger_phrases:
  - "microphone recovery"
  - "microphone audio missing"
  - "microphone capture degraded"
  - "no microphone samples"
version: 1.0.0.0
---

# Microphone recovery

## 1. OVERVIEW

When the microphone track stops delivering samples during a meeting, Skilled Transcriber opens a recovery episode and asks the microphone recorder for a new capture attempt.

The person does not start it. A warning on the live meeting page, and under the sidebar's recording row on every other page, names the missing or silent microphone audio. A window too narrow to draw the sidebar shows it at the head of the page.

---

## 2. HOW IT WORKS

### Core behavior

`MeetingMicRecoveryCoordinator` reads each snapshot from the microphone health tracker. A state of `micCallbacksMissing` or `micAllZeroWhileSystemActive` opens one episode, and flaps inside a degraded period stay in the same episode.

The episode reserves an attempt when `attemptCooldown` allows it, up to `maxAttemptsPerEpisode`. Each attempt calls the `recoveryRequest` hook, which the meeting session wires to `requestHealthRecovery` on the microphone recorder. That call starts a handoff to the other capture backend when the system default route is in use. It reports unavailable or busy without a handoff when the recorder is neither running nor failed, or another handoff is under way. During a meeting the episode closes as recovered after `sustainedHealthySeconds` of healthy delivery. When the meeting ends first, `finishMeeting` closes it as recovered if healthy delivery has started and as unrecovered otherwise.

An in-person meeting has no call audio whose arrival could show that the microphone went quiet. `watchMicrophoneArrival` therefore looks once a second whether a new microphone block came. Three looks in a row without one, or six after a start, a pause or a switch to In person, mark the microphone as missing and open the episode. A silent room still delivers blocks and a pause stops the count, so neither raises it.

While a route transition is settling, the dispatch waits and retries. When the input is muted at the source before an episode opens, Skilled Transcriber treats the silence as user intent and skips recovery.

### What the user sees

While the meeting records and the microphone state carries a message, the live meeting page shows an amber notice directly under the recording bar. It takes its room from the notes and transcript panes, so Pause and Stop stay where they are. The text comes from `userMessage` on `MeetingMicHealthState`, for example "Microphone audio is silent. This meeting transcript may miss your side. Check the microphone in System Settings."

On every other page the same words stand under the sidebar's recording row, and the collapsed sidebar shows a warning glyph there that carries the words in its tooltip.

Under 600 points of width times the zoom, a window with a meeting still open draws no sidebar. Every page but the live meeting's own then shows the same amber notice at its head, and the page starts below it. That covers Dictionary or Settings reached by a menu or a key, and the page of another meeting.

The notice has no action. It goes when the microphone is heard again or the meeting stops, and VoiceOver says it once each time it appears or its words change.

When the meeting ends with the episode still degraded, Skilled Transcriber records the `meetingMicrophoneCaptureFailed` diagnostic incident.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-mic-recovery-coordinator.swift` | Shared | line 28: MeetingMicRecoveryTrigger carries the reason and the sample requirement |
| `native/sources/native-app/meeting-session.swift` | Shared | Wires the coordinator to the recorder and the health tracker |
| `native/sources/native-app/meeting-mic-recording.swift` | Shared | requestHealthRecovery starts the handoff to another backend |
| `native/sources/native-app/meeting-mic-health-tracker.swift` | Shared | Classifies the microphone state and the user message |
| `native/sources/native-app/meeting-audio-warning-notice.swift` | Handler | The warning on the meeting page, in the sidebar and at the page head, and what VoiceOver says |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | Places the warning under the recording bar |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | Places the warning under the recording row |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | Places the warning at the head of the page while the window draws no sidebar |
| `native/sources/native-app/app-state.swift` | Handler | Holds the warning and says it when it appears |
| `native/sources/native-app/controller.swift` | Handler | Routes the health snapshot to the active meeting warning |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-mic-recovery-coordinator-tests.swift` | Automated test | Checks the recovery episodes, the attempt cap and the cooldown |
| `native/tests/transcriber-tests/meeting-mic-health-tracker-tests.swift` | Automated test | Checks the microphone health states and the warning messages |
| `native/tests/transcriber-tests/meeting-audio-warning-view-tests.swift` | Automated test | Checks that the page, the sidebar and the page head show the warning while the state holds |
| `native/tests/transcriber-tests/meeting-audio-warning-tests.swift` | Automated test | Checks the VoiceOver rule and, in a run of its own, the room at each zoom |
| `native/tests/transcriber-tests/meeting-microphone-arrival-tests.swift` | Automated test | Stops the microphone of an in-person meeting and checks the notice, the handoff and the quiet cases |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/microphone-recovery.md`
- Origin: upstream

Related references:
- [meeting-microphone.md](meeting-microphone.md) - Meeting microphone capture
- [system-diarization-failure.md](system-diarization-failure.md) - Speaker labeling failure signal
