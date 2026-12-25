---
title: "On-device cleanup model"
description: "An on-device cleanup model is a pinned set of files that the app checks by size and SHA-256 before it loads the weights."
trigger_phrases:
  - "on-device cleanup model"
  - "local cleanup model"
  - "download a cleanup model"
  - "cleanup model files"
version: 1.0.0.0
---

# On-device cleanup model

## 1. OVERVIEW

An on-device cleanup model is a pinned set of files that the app checks by size and SHA-256 before it loads the weights.

A user meets it as the "Cleanup model" row under an on-device "Cleanup source" in the "Dictation cleanup" section of the "Dictation" settings pane and as a card in the "Cleanup" category of the "Models" screen.

---

## 2. HOW IT WORKS

`ManagedCleanupModel` stores the repository id, a fixed revision and the file list. Each entry becomes a `ModelDownloadFile` with an expected byte count and a SHA-256 digest. `ModelSourceTable.fileURL` builds the remote URL of each entry: a repository under `skilled-transcriber/`, which covers Cleanup Lite and Pro Cleanup (Qwen 3.5), downloads from the project's GitHub release mirror, and any other repository, such as S1-mini, Qwen Basic Cleanup and the Gemma 4 cleanup model, downloads from huggingface.co with a URL built from the repository id, the revision and the file name. The initializer requires a non-empty artifact list and takes the first artifact as the model file, exposed as `modelFilename`. `sizeLabel` and `downloadSizeLabel` produce the size strings the interface shows.

`manifest` builds the download request for the listed files. `isPresent` accepts a folder only when every listed path is a regular file of the expected size. `validate(modelURL:)` repeats that type and size check and then hashes each file, so a wrong size, a wrong file type or a different digest stops the load.

The app carries the archived GGUF descriptors `qwen08` and `qwen` in `managed-cleanup-model.swift`, the releases in `cleanup-model-release.swift`, the Gemma 4 descriptors in `gemma-native-audio-models.swift` and the archived MLX descriptors `qwen08MLX` and `qwenMLX` in `qwen-cleanup-mlx-artifacts.swift`. The local post-processor calls `validate(modelURL:)` on the matching descriptor before it builds the `LLM`. S1-mini and Qwen Basic Cleanup have a descriptor of their own, so a download asks for one fixed revision and `pinnedBuilds` names the files that may load. The first published S1-mini build is on that list too, because the app followed the newest build before it pinned one. A file that matches no build is refused, and the dictation keeps its raw words. `artifact` turns a release from the catalog into the same descriptor shape, so an installed release and the pinned constant are checked alike.

`PostProcessorOption.all` offers Cleanup Lite, Pro Cleanup (Qwen 3.5), S1-mini and Qwen Basic Cleanup, and `Gemma4LiteRTModel` adds the Gemma 4 models with Pro Cleanup (Gemma 4). A stored choice of a retired model, listed in `PostProcessorOption.retiredIDs`, loads as Cleanup Lite and leaves cleanup on or off as it was. While the chosen model is not downloaded, `PostProcessorOption.runtimeOption` uses the first downloaded model that works with the dictation model, so S1-mini is never the fallback for Bodhan. When none is left, the app shows "Local cleanup needs a model" once per launch for that choice. On its one cleanup pass, RetiredFeatureCleanup.removeRetiredModel deletes the retired LFM 2.5 model when its install record names its repository, and also deletes an already renamed .removing folder without requiring that record so an interrupted removal can finish.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/managed-cleanup-model.swift` | Shared | line 10: ManagedCleanupModel pins the repository files and validates a local copy |
| `native/sources/native-app/qwen-cleanup-mlx-artifacts.swift` | Shared | lines 10 and 18: ManagedCleanupModel.qwen08MLX and ManagedCleanupModel.qwenMLX, the archived MLX descriptors that CleanupModelRelease.qwen08V12 and qwen2BV12 are built from (cleanup-model-release.swift:294-297) for the unmarkedLegacy slots (cleanup-model-release.swift:136-137) that CleanupModelInstallation.installedRelease identifies on disk via artifact.isPresent(at:) (cleanup-model-release.swift:160) |
| `native/sources/native-app/qwen3-post-processor.swift` | Shared | line 511: loadBot validates the descriptor before it creates the LLM |
| `native/sources/native-app/cleanup-model-release.swift` | Shared | line 61: artifact maps a catalog release onto a ManagedCleanupModel |
| `native/sources/transcriber-core/retired-feature-cleanup.swift` | Shared | RetiredFeatureCleanup deletes the files of the retired cleanup model on the first launch |
| `native/sources/native-app/settings-view.swift` | Handler | Draws the "Cleanup model" row or the "View cleanup models" button when no model fits |
| `native/sources/native-app/settings-definitions.swift` | Shared | line 88: cleanupModelDefinitions builds the choices for the `cleanup_on_device_model` setting |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cleanup-v2-tests.swift` | Automated test | Calls `ManagedCleanupModel.qwen08.validate` on a downloaded copy when `TRANSCRIBER_QWEN08_VERIFY_FILE` and `TRANSCRIBER_V12_GOLDEN_ROOT` are set |
| `native/tests/transcriber-tests/pinned-cleanup-model-tests.swift` | Automated test | Checks that every offered cleanup model is pinned with size and digest and that a damaged file is refused |
| `native/tests/transcriber-tests/llm-generation-limit-tests.swift` | Automated test | Calls `ManagedCleanupModel.qwen.validate` on a downloaded copy when `TRANSCRIBER_V12_GOLDEN_ROOT` is set |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks that a stored choice of a retired model loads as Cleanup Lite and keeps cleanup on or off, and that the fallback skips a model the dictation model cannot use |
| `native/tests/transcriber-tests/retired-feature-cleanup-tests.swift` | Automated test | Checks deletion when the record names the retired model and when an interrupted removal left a .removing folder |

---

## 4. SOURCE METADATA

- Group: Transcript cleanup
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcript-cleanup/on-device-cleanup-model.md`
- Origin: upstream

Related references:
- [cleanup-source.md](cleanup-source.md) - Supplies the newer releases of these files
- [cleanup-thinking.md](cleanup-thinking.md) - Sets the thinking level the hosted cleanup models use
