---
title: "Qwen3 ASR: CoreML Transcription"
description: "What the Qwen3-ASR folder of TranscriberCore owns, from mel spectrogram extraction to decoded transcript."
trigger_phrases:
  - "qwen3 asr folder"
  - "qwen3 asr transcription"
  - "qwen3 mel spectrogram"
version: 1.0.0.0
---

# Qwen3 ASR: CoreML Transcription

---

## 1. OVERVIEW

`qwen3-asr/` holds the Qwen3-ASR speech recognizer that compiles inside the TranscriberCore library target. It turns 16 kHz mono audio into a mel spectrogram. A CoreML audio encoder and a CoreML decoder then produce plain text.

`TranscriberQwen3AsrConfig` holds the shapes and the token IDs. `TranscriberQwen3AsrModels` loads the CoreML models, the embedding weights and the vocabulary. `TranscriberQwen3AsrManager` runs one transcription. `TranscriberQwen3StreamingManager` calls that manager for audio that arrives in chunks.

---

## 2. KEY FILES

| File | Responsibility |
|---|---|
| `LICENSE-Apache-2.0` | Apache License 2.0 text. The header of each source file points here for the license terms. |
| `qwen3-asr-config.swift` | `TranscriberQwen3AsrConfig` constants for the audio window, the mel bins, the encoder and decoder shapes, the token IDs and the generation limits. Also declares the `TranscriberQwen3AsrConfig.Language` enum with its `englishName`. |
| `qwen3-asr-manager.swift` | `TranscriberQwen3AsrManager` actor. Owns `loadModels` and the `transcribe` overloads. Runs the audio encoder, the prompt build, the embedding merge and the decoder loop. |
| `qwen3-asr-models.swift` | `TranscriberQwen3AsrModels` loads the CoreML models, the embedding weights and the vocabulary. Also declares `TranscriberQwen3AsrVariant`, `TranscriberQwen3EmbeddingWeights`, `TranscriberQwen3AsrError` and the private `TranscriberQwen3ModelFiles` file names. |
| `qwen3-rope.swift` | `TranscriberQwen3RoPE` precomputes cos and sin tables for decoder positions up to `maxCacheSeqLen`. `fill` copies one position into destination buffers and `computeRange` returns a contiguous range. |
| `qwen3-streaming-manager.swift` | `TranscriberQwen3StreamingManager` actor. Buffers audio, calls `transcribe` on the `chunkSeconds` interval and returns updates. Declares `TranscriberQwen3StreamingConfig` and `TranscriberQwen3StreamingResult`. |
| `whisper-mel-spectrogram.swift` | `TranscriberQwen3WhisperMelSpectrogram` computes the mel spectrogram from samples. Uses a periodic Hann window, a precomputed DFT matrix and an HTK mel filterbank. Reuses its buffers across frames. |

---

## 3. FLOW AND BOUNDARIES

Every transcription follows the same path from samples to text.

```text
audio [Float] at 16 kHz mono
        |
        v
mel extraction        TranscriberQwen3WhisperMelSpectrogram
        |
        v
audio encoding        audioEncoder -> audio features
        |
        v
prompt build          chat template token IDs
        |
        v
embedding merge       TranscriberQwen3EmbeddingWeights
        |
        v
decoder loop          decoderStateful plus TranscriberQwen3RoPE
        |
        v
text assembly         String transcript
```

`TranscriberQwen3AsrManager` owns the steps. It pads each mel window to `melWindowSize` frames, sends it to `audioEncoder` under the `mel_input` input name and reads `audio_features`. `buildPromptTokens` writes the chat template token IDs from `TranscriberQwen3AsrConfig`. `embedAndMerge` looks up embeddings with `TranscriberQwen3EmbeddingWeights` and swaps audio token positions for audio features.

`generate` prefills the decoder with `createPrefillMask` and then steps one token at a time with `createDecodeMask`. Position inputs come from `computeRange` and `fill` on `TranscriberQwen3RoPE`. `argmaxFromLogits` picks each token with `vDSP_maxvi`. `decodeTokens` maps token bytes to a `String` and trims whitespace. New tokens stop at `maxCacheSeqLen` minus the prompt length. A token in `eosTokenIds` also ends the loop.

| Boundary | Rule |
|---|---|
| Imports | The files import `Accelerate`, `CoreML`, `Foundation` and `OSLog` only. No file here imports another folder of the app. |
| Package | The folder compiles inside the TranscriberCore target. The package manifest places this source tree in that target and gives it a ZIPFoundation dependency plus a sqlite3 link. This folder imports neither. |
| Downloads | `download` hands the cache directory to `ManagedASRModelPlans.qwen3ASRInt8` and `ManagedASRModelDownloader.downloadIfNeeded`, which live outside this folder. It rejects the f32 variant with `TranscriberQwen3AsrError.downloadUnavailable`. |
| Hardware | `unsupportedHardware` guards the embedding weights on a build target that is not arm64. |
| Shared state | `TranscriberQwen3WhisperMelSpectrogram` reuses mutable buffers. Its doc comment marks the class as not thread-safe and not `Sendable`. `TranscriberQwen3AsrManager` creates one instance in `init`. |
| Availability | `TranscriberQwen3AsrModels`, `TranscriberQwen3AsrManager` and `TranscriberQwen3StreamingManager` declare `@available(macOS 15, iOS 18, *)`. The package platform is macOS 14.2. |

The `audioSamples` overloads throw `TranscriberQwen3AsrError.audioTooLong` when the sample count passes `maxAudioSeconds`. `transcribe` resolves the `language` argument through `TranscriberQwen3AsrConfig.Language` and keeps automatic detection when the lookup returns nil.

`TranscriberQwen3StreamingManager` is a wrapper. `addAudio` appends to `audioBuffer` and returns a result only after `minAudioSeconds` of audio and `chunkSeconds` since the last call. `finish` transcribes the remaining audio, returns `TranscriberQwen3StreamingResult` with `isFinal` set and calls `reset`.

---

## 4. RELATED

- [transcriber-core README](../README.md): the folder above this one.
- [ARCHITECTURE.md](../../../../ARCHITECTURE.md): how this folder fits the app.
- [maintenance README](../../../../maintenance/README.md): the build command and the test gate command in its section 3.
