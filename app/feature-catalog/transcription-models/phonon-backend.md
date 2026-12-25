---
title: "Phonon-2.5 backend"
description: "The Phonon-2.5 backend loads a FluidAudio Core ML model and transcribes dictation and meeting audio in 25 languages on the Mac."
trigger_phrases:
  - "phonon-2.5 backend"
  - "phonon 2.5"
  - "phonon dictation model"
  - "fermion research model"
version: 1.0.0.0
---

# Phonon-2.5 backend

## 1. OVERVIEW

The Phonon-2.5 backend loads a FluidAudio Core ML model and transcribes dictation and meeting audio in 25 languages on the Mac.

A person meets it as the "Phonon-2.5" card on the "Models" screen. The card carries a "~290 MB" size label, a Fermion Research attribution line with a CC BY 4.0 license link and the same "Language" menu as the other FluidAudio models. The command line accepts it as `phonon-2.5`.

---

## 2. HOW IT WORKS

`BackendOption.phonon25` declares the model with the `fluidaudio` backend, the model id `ParakeetRuntimePolicy.phonon25ModelID`, the label "Phonon-2.5", the size label "~290 MB" and the description "Compact multilingual transcription in 25 languages." The "Models" screen lists it in the dictation group alongside MedASR and Cohere Transcribe, each with its own card. `BackendOption.supportsMeetingTranscription` explicitly includes `self == .phonon25`, so the meeting model selector offers it for meeting audio. `MeetingModelLanguages.supported(by:)` groups `.phonon25` with `.parakeetMultilingual` and `.parakeetRedux` for the Parakeet language set and reports unsupported meeting languages.

`FluidAudioModel.plan` maps the model id to `ManagedASRModelPlans.phonon25()`, which downloads the preprocessor, encoder, decoder, joint decision and vocabulary files from the project's mirror and validates them before the model loads. `ParakeetRuntimePolicy.requiresMacOS15` returns true for this model, so `FluidAudioTranscriber` throws `TranscriberError.requiresMacOS15("Phonon-2.5")` on an older macOS before it downloads anything. `ParakeetRuntimePolicy.encoderComputeUnits` picks the CPU and GPU compute units for its dense encoder.

The card's pane shows a "Language" menu that filters the writing script, the same control the other FluidAudio models carry. Under the Size and Status facts the card shows a terms line that names Fermion Research, links to the model page on Hugging Face and states the Core ML conversion under CC BY 4.0, above the "Language" menu and the action buttons. The command line accepts the model as `phonon-2.5` in `transcriber-cli transcribe --model`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 53: phonon25 declares the backend, label, size and description. supportsMeetingTranscription explicitly includes it |
| `native/sources/native-app/meeting-model-menu.swift` | Shared | MeetingModelLanguages.supported(by:) gives Phonon-2.5 the Parakeet meeting language set |
| `native/sources/native-app/models-view.swift` | Handler | line 1049: BackendOption lists the Phonon-2.5 card in the dictation group, line 2568: phonon25 shows the Fermion Research terms line |
| `native/sources/native-app/fluid-audio-backend.swift` | Shared | line 283: ManagedASRModelPlans maps the model to its download plan, line 117: TranscriberError throws requiresMacOS15 on an older macOS |
| `native/sources/transcriber-core/managed-asr-model-downloads.swift` | Shared | line 264: phonon25 defines the download plan and its required files |
| `native/sources/transcriber-core/parakeet-runtime-policy.swift` | Shared | line 44: requiresMacOS15 includes the Phonon-2.5 model id |
| `native/sources/transcriber-cli/transcribe-command.swift` | Shared | line 26: phonon25 accepts the CLI value "phonon-2.5" |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/backend-tests.swift` | Automated test | Suite "FluidAudioTranscriber" checks the runtime policy for each Parakeet and Phonon model |
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | The Phonon routing test checks its distinct identity and meeting transcription support |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/phonon-backend.md`
- Origin: upstream

Related references:
- [parakeet-backend.md](parakeet-backend.md) - Covers the other FluidAudio backends that share the load and decode path
- [models-page.md](models-page.md) - Describes the model cards and activation controls
