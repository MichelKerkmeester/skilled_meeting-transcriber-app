---
title: "Hosted dictation fallback"
description: "When a hosted dictation provider fails, the app transcribes the saved recording with a local fallback model instead of losing the dictation."
trigger_phrases:
  - "hosted dictation fallback"
  - "openai dictation failure"
  - "hosted dictation failure"
  - "fallback model"
version: 1.0.0.0
---

# Hosted dictation fallback

## 1. OVERVIEW

When a hosted dictation provider fails, the app transcribes the saved recording with a local fallback model instead of losing the dictation.

A user meets it after choosing OpenAI or Mistral as the hosted dictation provider and a request fails or times out. The same policy also decides whether a failed hosted take is kept for recovery.

---

## 2. HOW IT WORKS

### Provider and capture

In the "Settings" screen the "Provider" row chooses `DictationProvider`: "Local", "OpenAI" or "Mistral". When the choice is hosted, the model row becomes "Fallback model" and lists the compatible models where `supportsHostedDictationFallback` is true. When no compatible model is installed the row shows "No compatible model installed". The shared setting is titled "Hosted dictation fallback model".

Before capture, `beginHostedDictationIfNeeded` builds an `OpenAIHostedDictationSession` or a `MistralHostedDictationSession`, which both accept live audio. Missing credentials stop the start through `HostedDictationActivationPolicy` and its `blockingMessage` result.

### Fallback and Quill

On stop `finishStandardDictationStop` calls `finish` on the hosted session. When the hosted call throws and `HostedDictationFallbackPolicy` allows it through `shouldFallback`, the app transcribes the WAV with `transcribeDictation` on the local model that `resolveHostedDictationFallback` picked before the hosted call. When no installed model qualifies, the hosted error stands. The policy refuses fallback for a cancelled task, a session that is no longer current and a cancellation error. The transcript then follows the normal history and output path with the fallback model recorded. If the local transcription also fails, the app keeps the recording for recovery when privacy mode allows it and `DictationRecoveryPolicy` approves through `shouldPreserve`.

A spoken Quill question follows the same policy with either provider. `QuillQuestionRecognition` writes the question from its recording with a model on this Mac when the hosted call fails. When that fails too, the hosted error is shown.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/hosted-dictation-session.swift` | Shared | line 47: HostedDictationFallbackPolicy decides which hosted failures allow a local fallback |
| `native/sources/native-app/controller.swift` | Handler | `beginHostedDictationIfNeeded` starts the hosted session and `finishStandardDictationStop` runs the local fallback |
| `native/sources/native-app/models.swift` | Shared | `supportsHostedDictationFallback` and `resolveHostedDictationFallback` choose the local model |
| `native/sources/native-app/dictation-provider.swift` | Shared | `DictationProvider` names the provider choices and `isHosted` |
| `native/sources/native-app/settings-view.swift` | Handler | The "Fallback model" row shows the fallback control for a hosted provider |
| `native/sources/native-app/settings-definitions.swift` | Shared | Defines the "Hosted dictation fallback model" control and its unavailable message |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/hosted-dictation-policy-tests.swift` | Automated test | Checks fallback for network errors, cancellation, stale sessions and the activation policy |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/hosted-dictation-fallback.md`
- Origin: upstream

Related references:
- [../transcription-models/mistral-backend.md](../transcription-models/mistral-backend.md) - The Mistral provider
- [failed-dictations.md](failed-dictations.md) - Keeps a recording when transcription fails
- [dictations-history.md](dictations-history.md) - Lists the saved transcript
