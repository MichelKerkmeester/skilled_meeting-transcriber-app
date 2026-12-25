---
title: "Identify in-room speakers"
description: "With the option on, a meeting recording diarizes the microphone track so the transcript can name each person in the room."
trigger_phrases:
  - "identify in-room speakers"
  - "diarize the microphone"
  - "local speaker labels"
  - "in-person meeting speakers"
version: 1.0.0.0
---

# Identify in-room speakers

## 1. OVERVIEW

With the option on, a meeting recording diarizes the microphone track so the transcript can name each person in the room.

The user turns it on with the "Identify in-room speakers" toggle in Settings. It applies to meetings that record the microphone while several people sit in the same room.

---

## 2. HOW IT WORKS

The toggle is declared as `diarize_microphone` and writes `diarizeMicrophoneAudio`. When the flag is set, `setupMicDiarizationRecorderIfNeeded` opens a `PCMChunkRecorder` for a whole-meeting copy of the cleaned microphone audio, and `appendCleanedMicSamplesOnQueue` appends every cleaned block to it. When the flag is off, no such track exists.

After capture stops, a session with that track reports the `diarizingSpeakers` stage, which the status item shows as "Identifying Speakers". `diarizeRecordedAudioWithPrints` reads the track window by window through `RecordedAudioDiarizationSession` and returns the `TimedSpeakerSegment` values. It also returns one voice print per local speaker. The session keeps the segments as `micDiarizationSegments` and the prints as `micSpeakerPrints`, and passes only the segments into the transcript reconciliation. With voice memory on, the stop naming pass (`SpeakerStopNaming.captureThenName`) writes nothing. It only previews in the summary transcript the names these prints would produce. Once the meeting row has been saved, `captureSpeakerIdentity` calls `SpeakerIdentityCapture.capture`, which stores each print as the voice sample of its `Local speaker` label and its name assignments, so a matched name can sit on that label.

A failed diarization run keeps the single microphone speaker and writes the reason to stderr. The same happens when the diarizer is unavailable, because `diarizeRecordedAudio` throws `DiarizerError` in that case. When several voices remain, `TranscriptFormatter` labels the microphone lines "Local speaker 1" and onward. The meeting diagnostics record the segment count, the speaker counts and the error when meeting diagnostics are enabled.

An In person capture resolves `MeetingMicDiarizationResolution` with microphone diarization on for that meeting only, even when the stored global toggle is off. The stored global setting is unchanged, and the diagnostics record `micDiarizationDefaultApplied` when the per-meeting default was applied. Live meetings keep the stored toggle as it is.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 2199: diarizeMicrophoneAudio holds the setting and is decoded from `diarize_microphone_audio` |
| `native/sources/native-app/settings-definitions.swift` | Handler | line 149: settingsDefinitions declares the "Identify in-room speakers" toggle |
| `native/sources/native-app/meeting-session.swift` | Handler | line 192: MeetingMicDiarizationResolution turns microphone diarization on for an In person capture without changing the stored toggle |
| `native/sources/native-app/meeting-session.swift` | Handler | line 2078: setupMicDiarizationRecorderIfNeeded opens the whole-meeting microphone track |
| `native/sources/native-app/meeting-session.swift` | Handler | line 1471: diarizeRecordedAudioWithPrints returns the local speaker prints the session keeps as `micSpeakerPrints` |
| `native/sources/native-app/transcription-runtime.swift` | Shared | line 1944: diarizeRecordedAudio runs the diarizer over a recorded file and returns the speaker segments, and diarizeRecordedAudioWithPrints also returns one voice print per speaker |
| `native/sources/native-app/meeting-recording-transcriber.swift` | Shared | line 147: RecordedAudioDiarizationSession feeds the diarizer one audio window at a time |
| `native/sources/native-app/pcm-chunk-recorder.swift` | Shared | line 8: PCMChunkRecorder writes the whole-meeting microphone track to disk |
| `native/sources/native-app/transcript-formatter.swift` | Shared | Puts the "Local speaker" labels on the microphone lines |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-microphone-delivery-tests.swift` | Automated test | Turns `diarizeMicrophoneAudio` on and reads `testingMicDiarizationFileURL` while capture runs |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks the default of `diarizeMicrophoneAudio` and its round trip through the stored key |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/diarize-microphone.md`
- Origin: fork-changed (speaker-identification)

Related references:
- [speaker-labels.md](speaker-labels.md) - Speaker labels
- [meeting-microphone.md](meeting-microphone.md) - Meeting microphone capture
- [voice-samples.md](../meetings-library/voice-samples.md) - Keep a voice sample for each speaker
