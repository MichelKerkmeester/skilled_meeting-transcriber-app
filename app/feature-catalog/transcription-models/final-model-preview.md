---
title: "Preview of the final model live caption backend"
description: "The live model list offers a preview of the final model, which writes live text from the model chosen for the final transcript while a meeting runs."
trigger_phrases:
  - "preview of the final model"
  - "final model live preview"
  - "live caption preview of the final model"
  - "selected_model_buffered"
version: 1.0.0.0
---

# Preview of the final model live caption backend

## 1. OVERVIEW

The live model list offers "Preview of the final model", a live caption backend that writes live text from the model chosen for the final transcript while a meeting runs.

A user meets it as a row of the live model list behind the meeting model control and as a choice of the "Live transcript model" setting in the "Meetings" pane, where the line under its name reads "Experimental preview".

---

## 2. HOW IT WORKS

### The backend

`MeetingLiveCaptionBackend.selectedModelBuffered` declares the backend with the raw value `selected_model_buffered` and the label "Preview of the final model". It is a way to show text and not a model: its `maker` is nil, it has no files of its own, it is not hosted and it writes no final transcript, because `producesFinalTranscript` holds only for the Nemotron and Apple Speech backends.

### Availability

The backend is available only when the final model can preview. `supportsBufferedLiveTranscription` holds for the Parakeet, Whisper and Bodhan families, and the live model list and the Settings choice ask for that support together with a downloaded final model. When the final model cannot preview, the list keeps the row with the blocked reason "The final model on this Mac has no preview" and the Settings choice says "Select a downloaded Parakeet, Whisper, or Bodhan final meeting model first."

### Running the preview

When the backend runs, `MeetingLiveCaptionModelStore.makeEngines` builds a `BufferedMeetingPartialEngine` for the microphone and one for the system audio from the final model's buffered session factory, and a missing factory stops the live captions with an error. The segment finalizer returns the committed segments untouched for this backend, so the preview never replaces what the final model already wrote. The Settings description reads "Previews the selected Parakeet or Whisper model while recording. Completed segments remain authoritative." and, when the final model cannot preview, "Choose Parakeet or Whisper as the final model to enable this preview."

### Hosted fallback

A hosted live model that drops out hands live text to a local one through `MeetingModelResolver.liveFallback`: Parakeet Live when it is downloaded, else the preview of the final model when the final model supports it, else no live text.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 1087: selectedModelBuffered declares the backend with the raw value selected_model_buffered, line 1097: its label is "Preview of the final model" |
| `native/sources/native-app/models.swift` | Shared | line 371: supportsBufferedLiveTranscription names the Parakeet, Whisper and Bodhan families that can preview |
| `native/sources/native-app/models.swift` | Shared | line 3158: selectedModelBuffered returns a nil maker, because the preview is a way to show text and not a model |
| `native/sources/native-app/meeting-model-menu.swift` | Shared | line 359: finalModelHasPreview blocks the row with "The final model on this Mac has no preview" |
| `native/sources/native-app/meeting-model-surfaces.swift` | Shared | line 101: finalModelHasPreview asks for buffered support and a downloaded final model |
| `native/sources/native-app/meeting-streaming-partial-session.swift` | Shared | line 80: selectedModelBuffered builds the buffered engines from the final model's session factory |
| `native/sources/native-app/meeting-model-choice.swift` | Shared | line 406: selectedModelBuffered takes over live text when a hosted model drops out and the final model supports the preview |
| `native/sources/native-app/settings-definitions.swift` | Handler | line 754: selectedModelBuffered stays unavailable without a downloaded Parakeet, Whisper or Bodhan final model |
| `native/sources/native-app/settings-view.swift` | Handler | line 297: selectedModelBuffered draws the description line under the live transcript setting |
| `native/sources/native-app/meeting-session.swift` | Shared | line 988: selectedModelBuffered keeps the committed segments authoritative |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/buffered-live-transcription-policy-tests.swift` | Automated test | Checks that a stored choice of the preview resolves back to it and writes no final transcript |
| `native/tests/transcriber-tests/model-maker-tests.swift` | Automated test | Checks that every live caption backend but the preview names a maker |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/final-model-preview.md`
- Origin: upstream

Related references:
- [parakeet-live-backend.md](parakeet-live-backend.md) - Covers the default live caption backend the fallback prefers
- [meeting-model-choice.md](../meeting-recording/meeting-model-choice.md) - Describes the control whose live model list holds this row
- [buffered-live-preview.md](../dictation/buffered-live-preview.md) - Covers the buffered preview the dictation screen offers
