---
title: "Nemotron streaming backend"
description: "The Nemotron streaming backend turns speech into live text while dictation or a meeting is running."
trigger_phrases:
  - "nemotron streaming backend"
  - "nemotron 3.5"
  - "nemotron 3.5 multilingual"
  - "nemotron language"
  - "live transcript model"
version: 1.0.0.0
---

# Nemotron streaming backend

## 1. OVERVIEW

The Nemotron streaming backend turns speech into live text while dictation or a meeting is running.

Users meet it as the "Nemotron 3.5 Multilingual" card on the "Models" screen and as the "Nemotron language" setting.

---

## 2. HOW IT WORKS

The "Nemotron 3.5 Multilingual" row sits under the "Live meetings" heading of the "Models" list, and selecting it shows its card in the pane. "Set active" makes it the live caption backend and turns on live streaming partials. This backend supplies both the live text and the saved transcript. When the installed revision differs from the repository revision, the row's chip reads "Update" and the pane shows the `ModelsUpdateNoticeLogic` notice saying whether updating switches Dictation to the new build, with an "Update…" button. That button, Return and Command K all open one confirmation first, because the update removes the installed files before the new build downloads. `resolveManifest` asks for the current commit first and downloads the files of that commit, so the recorded revision is always the one that was installed. The large files are checked against their SHA-256 digest. The repository gives no such digest for the small text files, which are checked by size. A download needs that answer and stops with an error without it.

`Nemotron35StreamingTranscriber` loads the preprocessor, encoder, decoder and joint Core ML models. It keeps a stream state and decodes one `chunkSamples` chunk at a time. The meeting engine buffers captured audio, appends each decoded chunk to the running text and sends the text of the open part to the caption handler. At the end of each part of speech it fills the last chunk with silence, reads it and starts empty, so no word that was still held back is written again in the next part. A pause, a break in the source and a change of live model start it empty too. A part that the model only half heard, or heard no words in, takes its text from the recording. The full-file path walks the same chunks and returns the joined text.

The "Language" menu on the card and the "Nemotron language" setting map a choice to a `promptId`. `auto` selects the auto-detect id. When Nemotron is the dictation model, a hands-free session starts a streaming dictation session, and in paste mode words appear in the active app while the user speaks, unless an app formatting rule buffers the session. A held key records first and transcribes on release. A language change calls `setNemotron35PromptId` before the next session starts.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/nemotron35-streaming-backend.swift` | Shared | line 20: Nemotron35StreamingTranscriber loads the Core ML bundle, decodes streaming chunks and transcribes full files |
| `native/sources/transcriber-core/nemotron35-model-store.swift` | Shared | Stores the model files and records the installed revision |
| `native/sources/native-app/meeting-streaming-partial-session.swift` | Shared | Feeds meeting audio to the Nemotron transcriber and publishes the running text |
| `native/sources/native-app/models-view.swift` | Handler | Draws the "Nemotron 3.5 Multilingual" card with the "Language" menu and the update control |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Nemotron language" control for the live transcript |
| `native/sources/native-app/settings-definitions.swift` | Shared | Defines the `nemotron_language` setting |
| `native/sources/native-app/transcription-runtime.swift` | Shared | Holds the selected prompt id and routes full-file dictation to the transcriber |
| `native/sources/native-app/controller.swift` | Handler | Saves the language choice and starts the streaming dictation session |
| `native/sources/native-app/models.swift` | Shared | Defines `BackendOption.nemotron35Multilingual`, `Nemotron35Language` and `MeetingLiveCaptionBackend` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/model-download-coordinator-tests.swift` | Automated test | Covers the commit, the file list and the digests of a Nemotron download |
| `native/tests/transcriber-tests/nemotron-streaming-tests.swift` | Automated test | Covers `Nemotron35StreamingTranscriber` stream state, chunk decoding and file ownership |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/nemotron-backend.md`
- Origin: upstream

Related references:
- [models-page.md](models-page.md) - Describes the model cards and activation controls
- [apple-speech-backend.md](apple-speech-backend.md) - Covers the other live caption backend that also writes the saved transcript
