---
title: "Echo cancellation"
description: "Echo cancellation removes the meeting audio that the speakers play back from the microphone track before it is transcribed and saved."
trigger_phrases:
  - "echo cancellation"
  - "remove speaker echo from the microphone"
  - "acoustic echo cancellation"
  - "neural aec"
version: 1.0.0.0
---

# Echo cancellation

## 1. OVERVIEW

Echo cancellation removes the meeting audio that the speakers play back from the microphone track before it is transcribed and saved.

The user does not switch it on. It runs inside every meeting recording that captures the microphone.

---

## 2. HOW IT WORKS

`MeetingSession` calls `preload` before the audio pipeline starts and calls `resetForStreaming` when a recording begins. Microphone audio arrives on one callback and system audio on another, so `feedSystemSamples` keeps the system audio as a far-end reference and `processStreamingMic` queues microphone frames. A frame waits for the system audio that lines up with it, unless the queue has grown past the wait limit. Each processed frame is cleaned against the reference frame at the estimated delay.

The delay comes from `MeetingAecDelayEstimator`, which compares loudness envelopes of the microphone window and the system window across a set of candidate delays and applies an accepted result. Both streams carry an absolute host-time sample position: `MeetingSession` passes `audio.startFrame` with each microphone block and `screenStart` with each system block, and `feedSystemSamples` and `processStreamingMic` keep those positions instead of starting a timeline at the first callback. `referenceDelaySamples` applies the estimate to the active processor, LocalVQE and DTLN alike. Microphone history stays bounded, so a meeting that starts before system audio arrives does not grow the buffer without end.

`StreamingMicRecorder` takes an optional `usesVoiceProcessing` flag, off by default. When it is on, `startEngineWithTapLocked` calls `setVoiceProcessingEnabled(true)` before it reads the input format and before it installs the tap, because the property cannot change after the tap exists. Only the Automatic input path uses it; a chosen device runs `AudioQueueInputRecorder`, which has no voice-processing unit. The Automatic recorder reads `MUESLI_VOICE_PROCESSING=1` to set the flag for a measurement run, and stays off without it.

`preload` loads `LocalVQEAudioProcessor` first and falls back to the DTLN model when that load fails. The environment value `MUESLI_AEC_PROCESSOR` with `dtln` forces the DTLN model, and `localvqe-strict` keeps the local VQE processor without the fallback. With no loaded processor the raw microphone samples pass through, and a frame whose processing throws also passes through raw. `appendCleanedMicSamplesOnQueue` sends the cleaned samples to the streaming transcript, the microphone chunk recorder and the retained recording writer. `diagnosticsSnapshot` adds the processor state, the reference frame counters, the delay observations and the microphone bleed filter counts to the meeting diagnostics.

### Voice processing verdict

The `usesVoiceProcessing` flag stays off by default and no setting exposes it. As of 2026-12-16 voice processing has no recorded listening verdict: the operator's measurement of before and after microphone bleed counts on the generated audio fixture is still open in `references/history-and-open-items.md` item 20, and the default path does not change until that verdict is read.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-neural-aec.swift` | Shared | line 107: MeetingNeuralAec aligns microphone frames with the host-time anchored system reference and returns the cleaned samples |
| `muesli-native/sources/muesli-native-app/meeting-session.swift` | Handler | line 1624: enqueueRealtimeMicSamples passes the microphone audio and its start frame through the cleaner before the recorders see it |
| `muesli-native/sources/muesli-native-app/streaming-mic-recorder.swift` | Shared | line 98: usesVoiceProcessing gates the optional operating system voice-processing experiment |
| `muesli-native/sources/muesli-native-app/local-vqe-processor.swift` | Shared | line 157: LocalVQEAudioProcessor runs the local VQE model as the preferred processor |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-neural-aec-tests.swift` | Automated test | Names `MeetingNeuralAec`, `MeetingAecDelayEstimator` and `MeetingAecModelBundle` in delay, buffer bound and bundle resolution checks |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/echo-cancellation.md`
- Origin: fork-changed (mic-bleed-transcript)

Related references:
- [meeting-microphone.md](meeting-microphone.md) - Meeting microphone capture
- [speaker-labels.md](speaker-labels.md) - Speaker labels
