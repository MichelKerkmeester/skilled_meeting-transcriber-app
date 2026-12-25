---
title: "Parakeet speech backend"
description: "The Parakeet backend loads a FluidAudio Core ML model and decodes dictation, live caption windows and meeting audio on the Mac."
trigger_phrases:
  - "parakeet speech backend"
  - "parakeet family"
  - "parakeet v3"
  - "use parakeet for dictation"
version: 1.0.0.0
---

# Parakeet speech backend

## 1. OVERVIEW

The Parakeet backend loads a FluidAudio Core ML model and decodes dictation, live caption windows and meeting audio on the Mac.

A person selects the "Parakeet" row of the "Models" list, picks a variant in the pane and then sets it active. Dictation uses that variant until another model is chosen. Meetings use the backend and the model saved in `meetingTranscriptionBackend` and `meetingTranscriptionModel`.

---

## 2. HOW IT WORKS

### FluidAudio variants

The `loadModels` method on `FluidAudioTranscriber` keeps one loaded model per transcriber. Two callers that ask for the same model and the same download setting share one pending preparation, so dictation and a meeting can wait on the same download. A newer selection cancels the pending preparation and wins even when the older one finishes last. `shutdown(ifLoadedModelID:)` leaves an unrelated pending load alone and clears the loaded manager only when the deleted model is the loaded one, which `FluidAudioUnloadPolicy.shouldUnload` decides.

`FluidAudioModel.modelID` maps an `AsrModelVersion` to a catalog entry: `.v2` gives `BackendOption.parakeetEnglish`, `.redux` gives `BackendOption.parakeetRedux` and `.v3` gives `BackendOption.parakeetMultilingual`. `FluidAudioModel.plan` returns the matching `ManagedASRModelPlans` plan, which `ManagedASRModelDownloader.loadValidated` downloads and checks before the model loads. `ParakeetRuntimePolicy.encoderComputeUnits` picks the encoder compute units per model, and `ParakeetRuntimePolicy.requiresMacOS15` rejects a model on an older macOS with `TranscriberError.requiresMacOS15`.

`transcribe` takes a decode permit, so only one decode runs at a time, and the optional language code reaches the joint decoder. `transcribePreview` passes `allowDownload: false`, so a live caption window restores an installed model and never downloads one. In the "Models" screen the "Parakeet" row's pane has a "Variant" menu with "Parakeet Unified", "Parakeet v3", "Parakeet Redux" and "Parakeet v2". Parakeet v3, Parakeet Redux and Parakeet v2 also show a "Language" menu that filters the writing script, and Parakeet v2 ignores the setting.

### Parakeet Unified

Parakeet Unified is a separate default implementation. `ParakeetUnifiedTranscriber` loads `UnifiedAsrManager` with `ManagedASRModelPlans.parakeetUnified()`, then uses its final `transcribe(wavURL:)` for audio files and `transcribePreview` for buffered windows. The `routePrepared` case for `parakeet-unified` in `transcription-runtime.swift` calls this transcriber. `TranscribeModel.parakeetUnified` has raw value `parakeet-unified` and is the CLI default, while `BackendOption.parakeetUnified` supplies the AppConfig dictation default. This path is distinct from `FluidAudioTranscriber` for v2, v3 and Redux.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/fluid-audio-backend.swift` | Shared | line 13: FluidAudioTranscriber loads Parakeet v2, v3 and Redux, shares pending preparation and decodes audio |
| `native/sources/native-app/parakeet-unified-backend.swift` | Shared | ParakeetUnifiedTranscriber loads UnifiedAsrManager and runs final and preview transcription |
| `native/sources/native-app/transcription-runtime.swift` | Handler | The routePrepared case for parakeet-unified calls ParakeetUnifiedTranscriber |
| `native/sources/transcriber-cli/transcribe-command.swift` | Handler | TranscribeModel.parakeetUnified has raw value parakeet-unified and is the CLI default |
| `native/sources/transcriber-core/parakeet-runtime-policy.swift` | Shared | line 8: ParakeetRuntimePolicy sets the encoder compute units, the local component choice and the macOS requirement per model |
| `native/sources/transcriber-core/managed-asr-model-downloads.swift` | Shared | ManagedASRModelDownloader and ManagedASRModelPlans download and validate the files the transcriber loads |
| `native/sources/native-app/models.swift` | Shared | BackendOption declares the Parakeet family, its labels and its compatibility checks |
| `native/sources/native-app/models-view.swift` | Handler | The "Parakeet" row's pane selects a variant and a language |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/fluid-audio-model-load-tests.swift` | Automated test | Suite "FluidAudio load ownership" checks shared preparation, independent cancellation and unload ownership |
| `native/tests/transcriber-tests/backend-tests.swift` | Automated test | Suite "FluidAudioTranscriber" checks the runtime policy for each Parakeet and Phonon model |
| `native/tests/transcriber-tests/buffered-transcription-backend-integration-tests.swift` | Automated test | Checks Parakeet Unified preview and final transcription beside the FluidAudio variants when its opt-in fixture is set |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/parakeet-backend.md`
- Origin: upstream

Related references:
- [models-page.md](models-page.md) - The screen that offers the "Parakeet" row
- [model-downloads.md](model-downloads.md) - Transfers the model files this backend loads
