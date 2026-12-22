---
title: "Checklist: capture-mode-switch"
description: "The working checklist for the engine half: what must be true before the capture mode switch is called done, and how each line was proven."
trigger_phrases:
  - "capture mode switch checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: capture-mode-switch

One line per thing that had to be true. A line is only ticked when the command beside it ran and
its output was read.

## Engine

- [x] `MeetingCaptureMode` has `call` and `inPerson`, stored as `call` and `in_person`.
- [x] The default for a calendar event follows its meeting link, and one setting can override it either way.
- [x] A chosen mode is remembered per event id and dropped when that recording starts.
- [x] In person opens no system tap: the lifecycle skips the tap start and `usesSystemAudio` is false.
- [x] Starting a recording passes the resolved mode to `createLiveMeeting` and to the session.
- [x] A live switch pauses or resumes the tap and never stops it, so one system file spans the meeting.
- [x] The system chunk clock is advanced over an in-person stretch, so later call audio keeps its place.
- [x] The meeting row stores `capture_mode` at start and the ledger at the end.
- [x] The CLI detail payload carries `captureMode` and `captureModeSegments`.
- [x] The controller exposes the read, the event setter and the live setter, and mirrors both into `AppState`.

## Tests

- [x] Default rule covered for a link, no link, and both override directions.
- [x] Per-event memory covered: set, consume, clear, resolution order, manual start.
- [x] Switch state machine covered: start, switch, finish, refusals, tidy ledger, JSON round-trip.
- [x] The two clock maps covered: a switched meeting and a tap that starts late.
- [x] The three suites are listed in `TEST_FILTERS`.

## Evidence

- [x] `swift build` exit 0, in `~/transcriber-recovery/cm-work/build1.log`.
- [x] Gate 1 `gate exit=0 seconds=364` and gate 2 `gate exit=0 seconds=79`, both `2287 tests in 209 suites passed`, in `~/transcriber-recovery/cm-work/gate1.log` and `gate2.log`.
- [x] `fork.sh build` prints its ok line, in `~/transcriber-recovery/cm-work/build-release.log`.
- [x] The commit sits on branch `capture-mode` in `~/transcriber-recovery/cm`.

## UI

- [x] Today cards: the mini control sits at the end of the time line, clear of Join & Transcribe; viewed in `02d-meetings-today-capture-mode.png`.
- [x] Command-L is free in the app menu and on both screens; `MeetingCaptureModeControlTests` checks it and the Shortcuts page lists it.
- [x] A refused switch reads the old mode back: covered by `refusedSwitchReadsBackTheOldMode`, drawn in `07c-meeting-recording-capture-refused.png`.
- [x] The live page names its mode on the recording tag, viewed in `07b`, `08` and `09`; the stored mode reads `Live meeting, then In person` in `04k`.
- [x] The floating transcript control lands on its hit zones (`floatingPanelZones`), drawn in `components/dark/capture-mode-control.png`.
- [x] The notification menu carries Record as; a control on the card was refused for room, recorded in `tasks.md` T036.
- [x] Settings shows Capture mode from the existing definition through `settingsControl`, viewed in `28-settings-meetings-full.png`.
- [x] Screens rendered only by the fixture harness; no real screen, audio or running app touched.

## Scope

- [x] The engine commit built no view; the UI commit holds every view change.
- [x] No meeting content, email address or colleague name was written into any changed file.
- [x] No file outside the named sources, the test file, `scripts/fork.sh` and this packet changed.
