---
title: "Granite Speech backend"
description: "The Granite Speech backend loads IBM's Granite Speech 4.1 model through MLX and transcribes audio on the GPU."
trigger_phrases:
  - "granite speech backend"
  - "granite speech 4.1"
  - "mlx speech model"
  - "download granite speech"
version: 1.0.0.0
---

# Granite Speech backend

## 1. OVERVIEW

The Granite Speech backend loads IBM's Granite Speech 4.1 model through MLX and transcribes audio on the GPU.

A person finds the "Granite Speech 4.1" row under the "Transcription · Experimental" heading of the "Models" list, or searches for it. Selecting the row shows its card in the pane; the heading has nothing to open.

---

## 2. HOW IT WORKS

### Loading and download

`MLXSpeechTranscriber.loadModels` returns at once when the same model is already loaded. Otherwise it asks `ManagedASRModelDownloader.loadValidated` for the `ManagedASRModelPlans.graniteSpeech41` plan and materializes the files with `GraniteSpeechModel.fromModelDirectory`. A warm model stays in one actor, and a load for the other MLX model replaces it.

The model downloads about 4.6 GB into `~/.cache/transcriber/models/mlx-speech/granite-speech-4.1-2b`. `MLXSpeechModel.isDownloaded` checks that plan, and `deleteModelFiles` removes the folder. The card shows the "~4.6 GB" size label and offers "Download".

### Language and output limits

Granite is strongest on English, with French, German, Spanish, Portuguese and Japanese, so the card lists no language menu. `granite.generate(audio:punctuate:)` asks for punctuation, and the measured English sample still came back in lower case without it.

The model stops at 4,096 tokens without an error. A dictation up to eight minutes goes to it whole. `DictationAudioWindow` splits a longer one into windows and joins the text. When the model still reaches its limit, the dictation fails with `MLXSpeechError.outputLimitReached`, so the recording is kept.

### The shader library

MLX aborts the process without its shader library, so `MLXShaderLibrary.prepare` runs before MLX loads and throws `MLXSpeechError.shaderLibraryMissing` when none is found. `locate` reads `TRANSCRIBER_MLX_METALLIB`, then the app bundle, then `mlx.metallib` in `~/.cache/transcriber/models/mlx-speech/` through `userShaderLibraryURL`, and `prepare` sets `GPU.metallib` once. This fork's build ships no library because the Metal Toolchain is not installed, so both MLX models refuse until a library is provided, either by a rebuild with the toolchain or by an `mlx.metallib` that `locate` finds.

### Transcription and BackendOption wiring

`MLXSpeechTranscriber.transcribe` loads the model when it is not the loaded one, resamples the file to 16 kHz through `loadAudioArray` and calls `granite.generate(audio:punctuate:)`. `transcribeWithMLXSpeech` sends the model with a nil language, so Granite ignores a language choice. The transcriber returns the text alone, and `transcribeWithMLXSpeech` wraps it in one segment, which the recording replay times by its window.

`BackendOption.graniteSpeech41` declares the "Granite Speech 4.1" card and lists it in `experimental`. `supportsMeetingTranscription` accepts the `mlx-speech` backend, so a re-transcription and the Final transcript menu accept the model. `NativeFileTranscriptionModel.graniteSpeech41` names the stable `granite-speech-4.1` value of `transcriber-cli transcribe`, and `TranscribeModel.graniteSpeech41` parses it.

### Measured on this Mac

Measured on this Mac with the Homebrew MLX shader library: Granite transcribed an English sample word for word, in lower case without punctuation, and a French sample.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/mlx-speech-backend.swift` | Shared | line 12: MLXSpeechModel names Granite Speech 4.1 and Voxtral Mini and maps each to its plan |
| `native/sources/native-app/mlx-speech-backend.swift` | Shared | line 64: MLXShaderLibrary finds the Metal shader library or refuses before MLX loads |
| `native/sources/native-app/mlx-speech-backend.swift` | Shared | line 147: MLXSpeechTranscriber holds one MLX model and transcribes audio on the GPU |
| `native/sources/transcriber-core/managed-asr-model-downloads.swift` | Shared | line 348: graniteSpeech41 downloads the pinned Granite Speech files into the MLX speech folder |
| `native/sources/native-app/models.swift` | Shared | line 11: BackendOption.graniteSpeech41 declares the "Granite Speech 4.1" row in the `experimental` list, shown under the "Transcription · Experimental" heading |
| `native/sources/native-app/models.swift` | Shared | line 355: supportsMeetingTranscription accepts the `mlx-speech` backend |
| `native/sources/native-app/transcription-runtime.swift` | Shared | line 2513: transcribeWithMLXSpeech sends the model and a nil language to MLXSpeechTranscriber |
| `native/sources/native-app/models-view.swift` | Handler | line 3198: deleteModelFiles removes the Granite Speech 4.1 cache folder |
| `native/sources/native-app/native-file-transcriber.swift` | Shared | line 21: graniteSpeech41 maps `granite-speech-4.1` to the MLX speech backend |
| `native/sources/transcriber-cli/transcribe-command.swift` | Handler | line 31: graniteSpeech41 accepts `--model granite-speech-4.1` |
| `native/Package.swift` | Shared | line 29: mlx-audio-swift is pinned by revision 6fd938669e45412f5c35e011e7086ecd20397dbd, the v0.1.7 release named in the line-28 comment, the last that accepts the pinned mlx-swift 0.32.3 (line 27) and swift-transformers 1.3.2 (line 26) |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/mlx-speech-backend-tests.swift` | Automated test | Checks the pinned repositories and cache folders, the environment override, the candidate order, the missing library refusal and the model metadata |
| `native/tests/transcriber-tests/dictation-audio-window-tests.swift` | Automated test | Checks that a long dictation reaches the model in windows it can hold and that a full output limit is an error |
| `native/tests/transcriber-tests/mlx-speech-wiring-tests.swift` | Automated test | Checks that both cards join the catalog, support meeting transcription and map the native file models |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks that every backend is known and that the MLX models support meeting transcription |
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | Checks the `--model` values of `transcriber-cli transcribe` and the native file models on macOS 14 |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/granite-speech-backend.md`
- Origin: fork-added (mlx-speech-models)

Related references:
- [models-page.md](models-page.md) - The screen that offers the "Granite Speech 4.1" card
- [model-downloads.md](model-downloads.md) - Transfers the model files this backend loads
- [../command-line/transcribe.md](../command-line/transcribe.md) - Transcribes an audio file with `--model granite-speech-4.1`
