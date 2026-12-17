---
title: "Research: capture mode switch"
description: "How a meeting records the call and the mic, how a voice note records the mic alone, how the transcript splits You from Others, how the Today band starts a recording, and what the pipeline allows for a mid-recording switch between call and in-person."
trigger_phrases:
  - "capture mode switch research"
  - "in person meeting capture"
  - "mid recording system tap switch"
importance_tier: "normal"
contextType: "research"
---

# Research: capture mode switch

Clone `~/muesli-recovery/cm` at `db2ba09` on branch `capture-mode`, app sources under
`muesli-app/native/muesli-native/sources/`. Every line below was read in that tree.

## 1. How a meeting records the call and the mic

A meeting capture is two drivers under one lifecycle:

- `MeetingCaptureLifecycle.start(timeout:)` (`muesli-native-app/meeting-capture-lifecycle.swift:144`)
  runs mic prepare, then the system audio start, then the mic start, and only then moves the
  phase to `.capturing` (lines 159 to 172 before this change).
- The system driver is `SystemAudioCapturing` (`system-audio-recorder.swift:20`):
  `start`, `pause`, `resume`, `stop`, plus `isRecording` and `isPaused`.
  `MeetingSession` picks the implementation at init: `CoreAudioSystemRecorder` when
  `config.useCoreAudioTap`, otherwise the ScreenCaptureKit `SystemAudioRecorder`
  (`meeting-session.swift:359` to `363`).
- `CoreAudioSystemRecorder.pause()` sets a flag and keeps the tap, the aggregate device and the
  output file open (`core-audio-system-recorder.swift:282`); the sample path drops every buffer
  while the flag is set (`:468`). `resume()` clears the flag (`:287`). A pause therefore stops
  delivery without tearing anything down.
- `stop()` writes the WAV header and returns the file (`core-audio-system-recorder.swift:248`).
  `MeetingSession.stop()` reads that single URL once (`meeting-session.swift` around the
  `stoppedCapture.systemAudio` line) and hands it to diarization, so a stop/start of the tap
  mid-meeting would make a second file the session never reads.
- Mic chunks and system chunks are rotated separately, and each rotation takes its offsets from
  a sample-count tracker (`meeting-chunk-timing-tracker.swift:35`), not from wall time. A stretch
  with no frames does not advance the system clock, which is why a paused tap needs the clock
  advanced by hand when it resumes.

## 2. How a voice note records the mic alone

A dictation is `AppScopedDictationRecorder` (`app-scoped-dictation-recorder.swift:9`, `start()` at
`:252`) over `MicrophoneRecorder` (`microphone-recorder.swift:10`, `start()` at `:132`). Nothing
in that path touches the system tap, so a dictation produces one microphone track and no
`systemAudioPath`. That is the shape an in-person meeting needs.

## 3. How the transcript splits You from Others

- Mic segments become `"You"` (`transcript-formatter.swift:45`); system segments become
  `"Others"` or a diarized name (`:55`, `:59`).
- System audio is diarized after the meeting, on the whole system file
  (`meeting-session.swift:1030`), and those segments label the system turns.
- In-room splitting already exists for the mic channel: `setupMicDiarizationRecorderIfNeeded`
  records a whole-meeting mic track when `config.diarizeMicrophoneAudio` is on
  (`meeting-session.swift:1497`), and `SpeakerAttribution.localDiarization` keeps the room as one
  voice unless at least two speakers pass `minimumLocalSpeakerSeconds`
  (`speaker-attribution.swift:21`, `:35`).
- `TranscriptReconciler.reconcile` (`transcript-reconciler.swift:42`) merges the two channels and
  takes the mic speaker resolver from that local diarization (`:48`, `:186`).

So an in-person meeting needs no new transcript path: with no system audio, the mic channel is
the whole transcript, and the existing in-room speaker work applies when it is enabled.

## 4. The join default and Join & Transcribe

- `MeetingJoinDefaultAction` (`meeting-join-default-action.swift:9`) arms one of Join & Transcribe,
  Join Only, Transcribe Only on the notification panel and on the Today band cards, and falls back
  to Transcribe Only when the event has no join affordance (`:43`).
- `MuesliController.joinAndRecord` (`muesli-controller.swift:9493`) opens the URL and starts the
  recording through `startMeetingRecordingFromEntryPoint` (`:8456`);
  `recordOnly` (`:9519`) starts without opening anything. Both reach
  `startMeetingRecording` (`:8503`), which creates the row, then installs the session
  (`installMeetingCapture`, `:9051`) and runs the capture (`startMeetingCapture`, `:9189`).

## 5. How the Today band starts a recording

- The card's primary action is `primaryAction` (`meetings-view.swift:1034`), which asks
  `eventPrimary` (`:1061`) for the armed action; that reads
  `TodayEventPrimary.resolve` (`meetings-today-overview.swift:213`) over
  `appState.config.meetingJoinDefaultAction`.
- The card and the Command-K panel both call `performJoinAction` (`meetings-view.swift:1376`),
  which routes to `controller.joinAndRecord` (`:1387`) or `controller.recordOnly` (`:1396`).
  `eventActions` (`:1134`) builds the same three actions for the panel.
- Nothing on that path knows whether the event has a meeting link beyond `event.meetingURL`, and
  nothing carries a per-event choice. That is where a capture mode control has to plug in: the
  controller resolution already receives the link fact from `joinAndRecord` and `recordOnly`.

## 6. What the pipeline allows for a mid-recording switch

Implemented, per the safe reading of the request:

- **Going in person**: the tap is paused, not stopped. That is the only switch that keeps one
  system file, one device and one stop path, and it stops call audio from that buffer on.
  The system chunk open at the boundary is rotated on the chunk queue first, so the audio
  captured so far keeps its own offsets.
- **Going live**: the tap resumes, or, for a meeting that started in person, starts then. The stretch
  with no call frames is remembered and the system chunk clock is advanced over it at the next
  chunk rotation (`MeetingChunkTimingTracker.skip`), never before the tap is actually live, so a
  refused switch changes nothing and later call audio keeps its place on the meeting clock.
- **The ledger**: `MeetingCaptureModeTrace` records the opening mode and one segment per switch on
  the meeting clock. It is stored on the meeting row as `capture_mode` plus
  `capture_mode_segments` (JSON), and the system-track diarization is mapped back through it
  (`meeting-session.swift` diarization step) so a speaker label never lands on the wrong minute.

Limits, stated exactly:

1. A meeting that starts in person and switches to live later has no call audio before the
   switch. The tap did not exist, so those minutes are missing by definition, and the ledger says
   so.
2. The tap's pause leaves no frames in the system WAV. The file's own clock therefore runs on
   captured call audio, and every consumer that reads the file by time must use the ledger; the
   two consumers in this tree do (chunk offsets are advanced at the boundary, diarization is
   mapped through the trace).
3. Pause keeps its own existing behaviour. A Pause stretch is not a mode change and is not in the
   ledger.
4. The per-event choice lives in memory until its recording starts, by design: the meeting row
   carries the mode from then on. A quit between choosing and starting forgets the choice and the
   configured default applies.
5. A switch is refused while the capture is not in `.capturing` or `.paused`, and it is refused
   when the tap cannot start (no audio capture permission). The mode then stays as it was, and
   the control reads that same value back.
6. Resuming a finished meeting keeps the ledger of its first session. The resumed session's clock
   starts at zero, so writing its segments would place them on the wrong minutes; the store keeps
   the earlier ledger instead, and the resumed stretch's mode is not appended.
