---
title: "Implementation Plan: Phase 62: capture-mode-switch"
description: "The mode model and its ledger live in transcriber-core, the tap gate in the capture lifecycle, the switch and its clock in the session, the choice and the hook in the controller, and the mode and ledger on the meeting row."
trigger_phrases:
  - "capture mode switch plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 62: capture-mode-switch

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS, Swift Testing |
| **Clone** | `~/transcriber-recovery/cm`, branch `capture-mode`, built on `db2ba09` |
| **Work folder** | `~/transcriber-recovery/cm-work`: `build1.log`, `gate1.log`, `gate2.log` |
| **Cache** | `~/Library/Caches/transcriber-fork-recovery-cm` |
| **Testing** | The gate (`TEST_FILTERS` in `scripts/fork.sh`), `swift build`, `fork.sh build` |

### Overview
The mode is data before it is behaviour: `MeetingCaptureMode`, `MeetingCaptureModeDefault` and
`MeetingCaptureModeTrace` are pure `transcriber-core` types with no audio in them, so the default rule,
the per-event memory and the switch state machine are testable without a device. The session owns
the one place that touches hardware: `MeetingCaptureLifecycle.setSystemAudioActive` pauses or
resumes the tap, and `MeetingSession.setCaptureMode` records the boundary and moves the system
chunk clock. The meeting row carries the result.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The request read against `research.md`, which names the pipeline, the join path and the Today band
- [x] The clock hazard found before writing code: a paused tap does not advance the sample-count tracker

### Definition of Done
- [x] `swift build` in `transcriber-app/native` exits 0
- [x] The gate passes twice from this tree
- [x] `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-cm bash scripts/fork.sh build` prints its ok line
- [x] The three suites are in `TEST_FILTERS`
- [x] The hook for the design step is documented below
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

**Data (`transcriber-core`)**

| Type | Role |
|------|------|
| `MeetingCaptureMode` | `call` or `inPerson`; label, `usesSystemAudio`, `defaultForEvent(hasMeetingLink:)`, `manualStart`, `stored(_:)` |
| `MeetingCaptureModeDefault` | `automatic`, `call`, `inPerson`; `resolve(hasMeetingLink:)` |
| `MeetingCaptureModeSegment` | mode, start, end on the meeting clock |
| `MeetingCaptureModeTrace` | `initialMode`, `segments`, `start(at:)`, `switchTo(_:at:)`, `finish(at:)`, `storedSegments`, `jsonString`, `static jsonString(_:)`, `decode(_:)`, `meetingTime(forSystemTrack:)` |

**Store (`transcriber-core`)**: `meetings.capture_mode` and `meetings.capture_mode_segments`, written by
`createLiveMeeting(captureMode:)`, `insertMeeting(captureMode:)`,
`updateMeetingCaptureTrace(id:captureMode:captureModeSegments:)` while the meeting runs, and
`completeLiveMeeting(captureModeSegments:)` at the end. `MeetingRecord` exposes
`captureMode` and `captureModeSegments`.

**Capture (`transcriber-native-app`)**

- `MeetingCaptureLifecycle` takes `includeSystemAudio:` and adds
  `setSystemAudioActive(_:) async -> Bool`. Both run through the existing operation chains, so a
  switch cannot race the start or the stop.
- `MeetingSession` takes `captureMode:`, keeps the trace, and exposes `captureMode`,
  `captureModeTrace`, `setCaptureMode(_:) async -> Bool`.
- `MeetingChunkTimingTracker.skip(seconds:)` advances the sample clock over a stretch with no frames.

### The switch, step by step

Going in person:

1. `captureLifecycle.setSystemAudioActive(false)` pauses the tap on the driver queue.
2. On the chunk queue: rotate the open system chunk at the boundary, remember the boundary, close the trace segment.

Going live:

1. `captureLifecycle.setSystemAudioActive(true)` resumes the tap, or starts it for a meeting that
   began in person. A refused start leaves everything untouched and the switch reports false.
2. On the chunk queue: remember the in-person stretch as a pending clock gap and close the trace segment.
3. At the next chunk rotation, the pending gap advances the system clock before the chunk is cut,
   so the first call chunk after the switch starts where the meeting clock says it does.
4. Reset the system streaming partial session, because its source restarted.

A Pause during an in-person stretch leaves the tap quiet: the paused phase consults the same
`systemAudioActive` flag, so unpausing cannot record call audio the mode says is off.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. PHASES

| Phase | Work | Files |
|-------|------|-------|
| 1 | The mode, its default and its ledger | `transcriber-core/meeting-capture-mode.swift`, tests |
| 2 | The columns, the store methods and the record fields | `transcriber-core/dictation-store.swift`, `storage-models.swift` |
| 3 | The setting | `native-app/models.swift`, `settings-definitions.swift` |
| 4 | The tap gate and the switch | `meeting-capture-lifecycle.swift`, `meeting-session.swift`, `meeting-chunk-timing-tracker.swift` |
| 5 | The event choice, the hook and the persistence | `meeting-capture-mode-choices.swift`, `controller.swift`, `app-state.swift`, `speaker-resume-labels.swift` |
| 6 | The CLI fields, the gate filter, the evidence | `transcriber-cli/cli.swift`, `scripts/fork.sh`, this packet |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:ui-hook -->
## 5. UI HOOK FOR THE DESIGNER

The engine ships no control. Everything a control needs is here:

| Need | API |
|------|-----|
| Read the mode an event would record in | `controller.captureMode(forEventID:hasMeetingLink:)` |
| Choose a mode for an upcoming event | `controller.setCaptureMode(_:forEventID:)`, nil to clear |
| Read the choice for every event, observably | `appState.eventCaptureModes: [String: MeetingCaptureMode]` |
| Read the live meeting's mode, observably | `appState.activeMeetingCaptureMode: MeetingCaptureMode?` |
| Switch the live meeting | `controller.setActiveMeetingCaptureMode(_:)` |
| Read the mode of a stored meeting | `meeting.captureMode`, `meeting.captureModeSegments` |
| Copy for the control | `MeetingCaptureMode.label` and `.detail` |
| Start a recording in an explicit mode | `controller.startMeetingRecordingFromEntryPoint(..., hasMeetingLink:captureMode:)` |

Behaviour the control can rely on: the setter is fire-and-forget and re-reads on the next
`syncAppState()`; a refused switch leaves `appState.activeMeetingCaptureMode` at the old value, so
binding a picker straight to it makes the control snap back without extra code. In person is not a
recording state; `appState.isMeetingRecording` stays true across a switch.
<!-- /ANCHOR:ui-hook -->

---

<!-- ANCHOR:testing -->
## 6. TESTING

- `MeetingCaptureModeTests`: the link rule, both override directions, the tap rule, stored round-trip, manual start.
- `MeetingCaptureModeTraceTests`: mode in force, both halves kept, idempotent start and finish, same-mode and before-start refusals, backwards clock, tidy stored segments, JSON round-trip, and the system-track to meeting-clock map for a switched meeting, a late tap and an unswitched meeting.
- `MeetingCaptureModeChoicesTests`: per-event memory, consume on start, clearing, resolution order, manual start.

Reruns: known timing flakes get the `--rerun` form of `gate.sh`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 7. DEPENDENCIES

- `transcriber-app/native/Package.swift` unchanged.
- `MeetingRecord` gains two fields with defaults, so every existing Codable and test fixture still decodes.
- `transcriber-cli` reads the new columns through `MeetingRecord`; no new CLI command.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 8. ROLLBACK

`git revert` of the engine commit on branch `capture-mode`. The columns are additive and nullable,
so a reverted binary ignores them and a database written by the new build stays readable. No
installed app is touched by this packet; `fork.sh build` only stages a signed copy.
<!-- /ANCHOR:rollback -->
