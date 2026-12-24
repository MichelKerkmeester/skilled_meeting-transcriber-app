---
title: "Live streaming dictation"
description: "With a local streaming model the transcript appears at the cursor while the user speaks, chunk by chunk."
trigger_phrases:
  - "live streaming dictation"
  - "streaming dictation"
  - "nemotron 3.5 multilingual"
  - "live text at the cursor"
version: 1.0.0.0
---

# Live streaming dictation

## 1. OVERVIEW

With a local streaming model the transcript appears at the cursor while the user speaks, chunk by chunk.

The user selects the "Nemotron 3.5 Multilingual" model and starts a hands-free dictation session.

---

## 2. HOW IT WORKS

With the local provider and the "Nemotron 3.5 Multilingual" model, a hands-free dictation session uses `StreamingDictationController`. `start` begins microphone capture at once and creates the recognizer state in the background, so early audio stays queued. The start sound and the recording state come once the microphone runs. If the model has to load again first, the indicator says that the dictation is preparing. The captured samples are sliced into chunks of `chunkSamples` samples, and `drainQueue` transcribes one chunk at a time. `onPartialText` receives the full transcript so far.

The controller types only the new part of each update. `receiveNemotronStreamingPartial` compares the new full text with `previousStreamText`. In paste mode, unless a formatting rule for the target app buffers the session, it sends the delta to `typeText` in `PasteController`, so the text appears at the cursor without touching the clipboard.

`stop` closes capture, drains the queued audio, waits up to `stopStreamStateTimeout` for the recognizer state and returns the final transcript. The recording is deleted only when every chunk became text. `cancel` stops the recorder, deletes the recording and resets the session without a final transcript. When the microphone or the model fails while the person speaks, or the model does not finish the text after Finish, the recording goes to the recordings to recover. `currentPower` reports the microphone level that the recording indicator uses. There is no separate switch for dictation streaming. The selected local model decides the path.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/streaming-dictation-controller.swift` | Handler | line 36: StreamingDictationController records audio, transcribes chunks and reports the accumulated transcript |
| `native/sources/native-app/controller.swift` | Handler | line 16673: receiveNemotronStreamingPartial types the new delta and startNemotronStreamingAsync builds the controller |
| `native/sources/native-app/models.swift` | Shared | Lists nemotron35Multilingual as the streaming backend with the label "Nemotron 3.5 Multilingual" |
| `native/sources/native-app/dictation-provider.swift` | Shared | Restricts the streaming path to the local provider |
| `native/sources/native-app/paste-controller.swift` | Shared | typeText posts the text as keyboard events |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/nemotron-streaming-tests.swift` | Automated test | Covers the streaming controller start, stop, drain and failure paths |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/streaming-dictation.md`
- Origin: upstream

Related references:
- [buffered-live-preview.md](buffered-live-preview.md) - Show committed text while speaking
- [dictation-paste.md](dictation-paste.md) - Place the finished transcript in the target app
