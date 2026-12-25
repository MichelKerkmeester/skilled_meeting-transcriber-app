---
title: "Qwen3 ASR backend"
description: "The Qwen3 ASR backend loads a Core ML model and transcribes audio with automatic detection or a pinned language."
trigger_phrases:
  - "qwen3 asr backend"
  - "qwen3 asr"
  - "qwen language"
  - "download qwen3 asr"
version: 1.0.0.0
---

# Qwen3 ASR backend

## 1. OVERVIEW

The Qwen3 ASR backend loads a Core ML model and transcribes audio with automatic detection or a pinned language.

A person finds the "Qwen3 ASR" row under the "Transcription · Experimental" heading of the "Models" list, or searches for it. Selecting the row shows its card in the pane; the heading has nothing to open.

---

## 2. HOW IT WORKS

### Loading and warmup

The `loadModels` method on `Qwen3AsrTranscriber` returns at once when a manager is already loaded. Otherwise it asks `ManagedASRModelDownloader.loadValidated` for the `ManagedASRModelPlans.qwen3ASRInt8` plan, creates a `TranscriberQwen3AsrManager`, and runs a silent buffer through it. The warmup moves the first Core ML compilation off the first dictation. A failed warmup clears the manager and rethrows the error.

### Transcription and language

The `transcribe` method requires a loaded manager, resamples the file with `AudioConverter`, and passes the optional ISO code to the manager. A nil value keeps automatic detection. `Qwen3AsrLanguage` supplies that code: `.auto` sends nothing and a pinned case sends its `pinnedCode`. `Qwen3AsrWarmupReadiness.validate` throws `CancellationError` when the load was cancelled or a newer load replaced it.

### Length limit

The model takes at most 30 seconds at once. `DictationAudioWindow` splits a longer dictation into windows of 28 seconds and joins the text, also on "Retry" and when a hosted dictation falls back to this model.

### Installed state and card

`Qwen3AsrModelStore.isModelDownloaded` reports installed state through `ManagedASRModelPlans.qwen3ASRInt8`, so the card and the runtime agree on what counts as ready. `Qwen3AsrModelStore.deleteModelFiles` removes every directory name in `cacheDirectoryNames`. The card's "Language" menu lists "Auto-detect" and the model's languages, and `transcribeWithQwen3` in the transcription runtime passes the choice to `Qwen3AsrTranscriber`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/qwen3-asr-backend.swift` | Shared | line 66: Qwen3AsrTranscriber loads the Core ML model, warms it up and transcribes audio |
| `native/sources/native-app/models.swift` | Shared | BackendOption.qwen3Asr declares the card and Qwen3AsrLanguage declares the automatic and pinned choices |
| `native/sources/transcriber-core/managed-asr-model-downloads.swift` | Shared | ManagedASRModelPlans.qwen3ASRInt8 gives the install plan and the installed check |
| `native/sources/native-app/transcription-runtime.swift` | Shared | transcribeWithQwen3 selects the backend and passes the pinned language code |
| `native/sources/native-app/models-view.swift` | Handler | The "Qwen3 ASR" card shows the "Language" menu and the download controls |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/dictation-audio-window-tests.swift` | Automated test | Checks that a dictation above 30 seconds reaches the model in windows it accepts |
| `native/tests/transcriber-tests/qwen3-vendor-tests.swift` | Automated test | Checks the install directory against the managed plan and the Qwen3AsrLanguage parsing, labels and stored round-trip |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/qwen3-backend.md`
- Origin: upstream

Related references:
- [models-page.md](models-page.md) - The screen that offers the "Qwen3 ASR" card
- [model-downloads.md](model-downloads.md) - Transfers the model files this backend loads
