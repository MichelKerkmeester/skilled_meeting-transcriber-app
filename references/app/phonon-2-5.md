---
title: "Skilled Transcriber Phonon-2.5"
description: "What Phonon-2.5 is, its pinned weights, cache, compute policy and warmup contract, and its licence and logo attribution."
trigger_phrases:
  - "phonon 2.5"
  - "phonon model"
  - "Skilled Transcriber phonon"
  - "phonon transcription"
  - "phonon cache"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Phonon-2.5

Open this when a user asks about Phonon-2.5, its download, its pinned revision or why it needs macOS 15.

---

## 1. OVERVIEW

### Purpose

Collects the pinned Phonon-2.5 artifacts, execution policy and preparation contract so a session states the model's facts without restating the CLI.

### When to Use

- Explaining what Phonon-2.5 is and which tasks it serves.
- Checking its revision, components, cache path or compute policy.
- Answering a question about its licence, logo attribution or macOS requirement.

### Boundaries

- **Model scope:** Phonon-2.5 is an optional batch transcription model; it does not change the default model or add a new inference runtime.
- **CLI:** The command lives in [`cli-capabilities.md`](../cli-capabilities.md) §3 and §4.

### Key Sources

- [`parakeet-runtime-policy.swift`](../../app/muesli-native/sources/muesli-core/parakeet-runtime-policy.swift): model id, compute policy and macOS 15 requirement.
- [`managed-asr-model-downloads.swift`](../../app/muesli-native/sources/muesli-core/managed-asr-model-downloads.swift): `phonon25` plan and its five required components.
- [`Phonon-2.5-NOTICE.txt`](../../app/muesli-native/sources/muesli-native-app/resources/licenses/Phonon-2.5-NOTICE.txt): conversion and source attribution.
- [`models-view.swift`](../../app/muesli-native/sources/muesli-native-app/models-view.swift): the Models card, logo and licence links.

Taken from `app/docs/phonon-2.5.md` on 2026-12-04.

---

## 2. WEIGHTS AND EXECUTION

Phonon-2.5 is a batch transcription option for dictation, meetings and CLI files. It uses the existing FluidAudio 0.17.3 backend and requires macOS 15 or later. It does not change the default model or add a new inference runtime.

- **Source:** FermionResearch/Phonon-2.5 revision `2673618ad8636c8dfd20fe57e94d1f67f75bdeaa`.
- **Distribution:** Muesli-HQ/phonon-2.5-coreml revision `a042ef89966d289df295709b58ffdabb50bd2510`.
- **Full component directory:** 289,793,778 bytes, approximately 290 MB.
- **Compute:** Dense LUT3 encoder runs with `.cpuAndGPU`; decoder and joint keep FluidAudio defaults.
- **Components:** Own encoder, decoder and joint weights; only the shared preprocessor is reused.
- **Downloader:** The managed downloader selects the five required components at the pinned revision. The model repository also supplies SHA-256 checksums and licence and NOTICE files.
- **Cache:** `~/Library/Application Support/FluidAudio/Models/phonon-2.5-gpu`.

`AsrModels.loadLocal(version: .v3)` selects the compatible tensor and decoder contract, not stock Parakeet weights. Runtime reuse and unloading use the distinct **model ID**, because Phonon and Parakeet v3 share that contract but use different weights. App and CLI share `ParakeetRuntimePolicy` for compute selection and preparation.

Before publishing readiness, the GPU model transcribes one second of in-memory silence with a disposable decoder state. The result is discarded. This runs once per model load, consumes first-inference setup during preparation and propagates errors or cancellation before the manager is cached or a ready event is emitted. Switching models or dictation providers cancels the previous selection's preparation. FluidAudio also cancels superseded loads and checks request ownership before publishing a manager or readiness, including when Core ML finishes after cancellation. Concurrent callers for the same model share preparation; cancelling one caller leaves the others running. Deleting a model invalidates its matching pending load while preserving unrelated loaded or preparing models. Model-library downloads validate in disposable runtimes, independently of active selection. Transfers can run in parallel. Core ML loading and GPU warmup are serialized across library requests, with the temporary runtime released before the next preparation. Queued cancellation and preparation errors release the slot without polling.

---

## 3. ATTRIBUTION

Phonon has its own model card, separate from the Parakeet family; voice selection continues to derive choices from the existing catalog. The Fermion logo is the unmodified [official brand asset](https://www.fermionresearch.com/images/brand/newlogo.svg) from Fermion Research, used to identify the model provider. The logo remains the property of Fermion Research and is not relicensed under the project's Apache-2.0 licence. The conversion is attributed to Muesli-HQ in the bundled notice, and the model is distributed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

---

## 4. RELATED RESOURCES

- [`medasr.md`](./medasr.md): the other optional local ASR model with its own terms.
- [`cli-capabilities.md`](../cli-capabilities.md): the `transcribe --model phonon-2.5` command and model list.
- [`system-map.md`](../system-map.md): the transcription setup.
- [`feature-catalog.md`](../../app/feature-catalog/feature-catalog.md): the models page feature entry.
