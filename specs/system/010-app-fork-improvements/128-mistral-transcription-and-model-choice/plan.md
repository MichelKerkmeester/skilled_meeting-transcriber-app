---
title: "Implementation Plan: Mistral transcription and model choice per meeting"
description: "How the hosted clients, the connection, the shared model control and the precedence are built, with the Mistral API record and its sources."
trigger_phrases:
  - "mistral transcription plan"
  - "mistral audio api record"
  - "voxtral realtime message shapes"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Mistral transcription and model choice per meeting

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift with SwiftUI on macOS |
| **Framework** | URLSession for the file request, URLSessionWebSocketTask for realtime |
| **Storage** | Keychain vault for the key, settings file for choices, SQLite for the transcript model |
| **Testing** | Swift Testing with a stand-in for the transport and synthetic audio |

### Overview
The requests live in the core library, so the app and the CLI share them. The app adds a dictation session, a meeting stream and a final pass beside the local ones. One value type holds the final and the live choice, and one control draws it on every screen.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [x] The gate prints 0 failures twice at the same head
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Shared client, thin app adapters.

### Key Components
- **MistralTranscriptionClient**: builds the file request, reads the answer and maps each refusal.
- **MistralRealtimeClient**: opens the socket, sends settings and audio, and reads text events.
- **MistralRecordedTranscriber**: sends each channel of a recording once and keeps the answer for a retry.
- **MeetingModelChoice**: the final and the live model, the event store and the precedence.
- **MeetingModelControl**: the closed control and its action panel.

### Data Flow
A pick goes to the controller, which asks for consent once, checks the key and Privacy mode, and stores the choice for the running meeting, the event or the default. At the start the controller resolves the choice and names a fallback when the model is gone. At the end the final pass runs with the resolved model and writes its id to `transcription_model`.

### Mistral API record, read on 2026-12-22

Models, from https://docs.mistral.ai/models/voxtral-small-transcribe-3-1 , https://docs.mistral.ai/models/voxtral-mini-transcribe-realtime-3-1 and https://docs.mistral.ai/resources/release-notes/2026-12-21-voxtral-3-1-audio-family :

- Small Transcribe costs $0.004 a minute and covers 54 languages. Realtime costs $0.008 a minute and covers 46. Both are a public preview.

File request, from https://docs.mistral.ai/api/endpoint/audio/transcriptions , https://docs.mistral.ai/studio/audio/speech-to-text/transcribe-files , https://docs.mistral.ai/studio/audio/speech-to-text/diarize-speakers and https://docs.mistral.ai/studio/audio/speech-to-text/bias-context-and-vocabulary :

- `POST https://api.mistral.ai/v1/audio/transcriptions`, bearer key, multipart form.
- Fields: `model`, `file`, `language` or `languages` (two to five), `context_bias` (repeated), `diarize`, `timestamp_granularities` with `segment`.
- Answer: `model`, `text`, `language`, `segments` with `text`, `start`, `end` and `speaker_id`, and `usage`.

Realtime, from https://docs.mistral.ai/studio/audio/speech-to-text/transcribe-in-realtime :

- `wss://api.mistral.ai/v1/audio/transcriptions/realtime?model=voxtral-mini-transcribe-realtime-3-1`, bearer key in the header.
- The service sends `session.created`. The app sends `session.update` with `audio_format` (`pcm_s16le`, 16000), `target_streaming_delay_ms`, `language` or `languages`, and `context_bias`. The service confirms with `session.updated`.
- Audio goes out as `input_audio.append` with base64 data and ends with `input_audio.end`.
- Text arrives as `transcription.text.delta`, which only adds text, and ends with `transcription.done`. A fault arrives as `error` with a message and a code.
- `languages` excludes `hi`, `ur`, `pa`, `mr` and `gu`. The delay is a multiple of 80 from 80 to 1200, or 2400.
- With `diarize` the service sends `transcription.segment` events in place of the deltas, so the app leaves it off for live text.

Limits, from https://docs.mistral.ai/studio/audio/specs-and-limits/limits , https://docs.mistral.ai/studio/audio/specs-and-limits/languages and https://docs.mistral.ai/studio/audio/specs-and-limits/audio-formats :

- A file holds at most 2 GB, and a larger one answers 413.
- Audio and bias words share 65,536 tokens. A request above that answers 400, and nothing is cut.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. Setup reads the documentation, Implementation builds the clients, the connection and the control, and Verification runs the gates, the renders and the live test.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Request fields, error mapping, precedence, menu rows, vault and stored models | `Mistral*Tests`, `MeetingModel*Tests` |
| Integration | A meeting stream across a drop, the final pass and the resume path | `MistralRealtimeTests`, `MeetingModelControllerTests` |
| Render | Every new state from fixtures | `meeting-model-render-shots.swift` |
| Manual | The real service with the operator's key | Playbook MUE-267 |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Mistral key with API usage | External | Red | The live test and closure wait |
| System frameworks | Internal | Green | No new package is used |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a recording, a local transcript or a stored setting is damaged by this change.
- **Procedure**: revert the commits that carry this packet in their `Spec:` trailer. Older settings load without the new fields, and the extra column is ignored by an older build.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | The documentation pages | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation and, for the live test, the key | Close |
<!-- /ANCHOR:phase-deps -->
