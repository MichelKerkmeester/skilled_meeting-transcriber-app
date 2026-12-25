---
title: "Parakeet Live live caption model"
description: "The Parakeet Live model is the default live caption backend and writes fast English captions during meetings."
trigger_phrases:
  - "parakeet live"
  - "parakeet live caption"
  - "default live caption model"
  - "parakeet-eou-320ms"
version: 1.0.0.0
---

# Parakeet Live live caption model

## 1. OVERVIEW

The Parakeet Live model is the default live caption backend and writes fast English captions during meetings.

A person meets it as the "Parakeet Live" card under the "Live meetings" heading of the "Models" screen. The card carries a "~430 MB" size label and its pane reads "Fast English captions during meetings. This is a preview. Your meeting model creates the transcript you keep." It is the backend the app picks when nothing else is chosen, and the command line accepts it as `parakeet-eou-320ms`.

---

## 2. HOW IT WORKS

`MeetingLiveCaptionBackend.parakeetRealtimeEOU` declares the backend with the raw value `parakeet_realtime_eou`, and `defaultBackend` returns it, so a setup that never chose a live caption backend uses this one. The model store `MeetingLiveCaptionModelStore` holds the label "Parakeet Live", the size label "~430 MB", the model id `ModelSourceTable.parakeetRealtimeEOU320` and the repository `Repo.parakeetEou320`. Its download plan is `ManagedASRModelPlans.parakeetRealtimeEOU320()`.

The "Models" screen draws the card under the "Live meetings" heading with the pane text "Fast English captions during meetings. This is a preview. Your meeting model creates the transcript you keep." When the model is downloaded but not active, the pane offers "Set active" (and the action panel offers the same action), which sets `meetingLiveCaptionBackend` to `parakeet_realtime_eou` and turns on `enableLiveStreamingPartials`. A "Delete" action removes the downloaded files after a confirmation. The model supports English only, which `MeetingModelLanguages.supported(by:)` reports for this backend.

The command line accepts the model as `parakeet-eou-320ms` in `transcriber-cli transcribe --model` and routes it to the streaming transcriber.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 1084: parakeetRealtimeEOU declares the backend, line 1090: defaultBackend returns it |
| `native/sources/native-app/meeting-streaming-partial-session.swift` | Shared | line 14: MeetingLiveCaptionModelStore holds the label, size, model id and repository |
| `native/sources/native-app/models-view.swift` | Handler | line 969: ModelsListEntry draws the "Parakeet Live" card under "Live meetings", line 1334: liveCaptionActions offers Set active and Delete |
| `native/sources/native-app/meeting-model-menu.swift` | Shared | line 86: parakeetRealtimeEOU reports English as the only supported language |
| `native/sources/transcriber-core/managed-asr-model-downloads.swift` | Shared | line 385: parakeetRealtimeEOU320 defines the download plan |
| `native/sources/transcriber-cli/transcribe-command.swift` | Shared | line 28: parakeetEou320ms accepts the CLI value "parakeet-eou-320ms" |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | Checks that the CLI accepts "parakeet-eou-320ms" as a model argument |

---

## 4. SOURCE METADATA

- Group: Transcription models
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcription-models/parakeet-live-backend.md`
- Origin: upstream

Related references:
- [nemotron-backend.md](nemotron-backend.md) - Covers the other streaming live caption backend
- [apple-speech-backend.md](apple-speech-backend.md) - Covers the system managed live caption backend
- [models-page.md](models-page.md) - Describes the model cards and activation controls
