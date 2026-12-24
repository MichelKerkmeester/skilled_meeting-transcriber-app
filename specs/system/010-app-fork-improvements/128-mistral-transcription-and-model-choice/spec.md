---
title: "Feature Specification: Mistral transcription and model choice per meeting"
description: "Adds the two hosted Voxtral 3.1 models as optional transcribers beside the local models, and one shared control that chooses the live and the final model before, during and after a meeting. Everything that needs no key is built. The packet stays open for the live test with the operator's key."
trigger_phrases:
  - "mistral transcription"
  - "voxtral small transcribe"
  - "voxtral realtime"
  - "meeting model choice"
  - "transcriber model per meeting"
  - "make this the default model"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Mistral transcription and model choice per meeting

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | In Progress: built and gated, waits for the operator's Mistral key and the shared live test |
| **Created** | 2026-12-21 |
| **Branch** | `w128` |
| **Parent Spec** | ../spec.md |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The app offers only local models for a finished recording and for live meeting text. Mistral released two hosted speech models on 2026-12-21 that the operator wants beside them. The model for a meeting can only be set in Settings, for every meeting at once, so one meeting cannot use another model without changing the default first.

### Purpose
A person can choose a local or a Mistral model where the meeting is, and no audio leaves the Mac until that person picks a hosted model and agrees.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

The base commit `1658c8fe` holds no Mistral transcription code:

```text
$ git grep -il voxtral-small-transcribe 1658c8fe -- app/native | wc -l
       0
$ git grep -l MeetingModelControl 1658c8fe -- app/native | wc -l
       0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `voxtral-small-transcribe-3-1` for finished recordings, Re-transcribe and `transcriber-cli transcribe --model`.
- Add `voxtral-mini-transcribe-realtime-3-1` as a dictation provider and as a live model for meetings, with a local fallback.
- Add one Mistral key in the credential vault, with a connection section in Settings.
- Add one shared model control in the meeting page, the floating transcript, the meetings overview, the Up next card and the empty state.
- Store a choice per calendar occurrence, keep the default separate and record which model made a transcript.
- Add a live check that a person runs by hand, outside the gate.

### Out of Scope
- Any call to the real service - no key is set up yet, and the live test belongs to the operator.
- The Mistral chat models and the Voxtral text to speech model - the request is about transcription.
- Renames of identifiers or folders - packet 116 owns them.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| app/native/sources/transcriber-core/mistral-transcription.swift | Create | Models, languages, limits, errors and the transcript shape |
| app/native/sources/transcriber-core/mistral-transcription-client.swift | Create | The file request, the connection check and the retry rules |
| app/native/sources/native-app/mistral-realtime-client.swift | Create | The realtime socket, the dictation session and the meeting stream |
| app/native/sources/native-app/mistral-recorded-transcription.swift | Create | The final transcript of a recording, one request per channel |
| app/native/sources/native-app/mistral-connection-settings.swift | Create | The Mistral section in Settings |
| app/native/sources/native-app/meeting-model-choice.swift | Create | Final and live choice, precedence and the event store |
| app/native/sources/native-app/meeting-model-menu.swift | Create | The rows of the control and their copy |
| app/native/sources/native-app/meeting-model-controller.swift | Create | The app side of a pick, the consent and the final pass |
| app/native/sources/native-app/meeting-model-surfaces.swift | Create | The control on each screen |
| app/native/sources/native-app/design-system/organisms/meeting-model-control.swift | Create | The shared control |
| app/native/sources/transcriber-cli/mistral-command.swift | Create | The CLI model and the live check |
| app/native/sources/transcriber-core/dictation-store.swift | Modify | The `transcription_model` column |
| app/native/sources/native-app/controller.swift | Modify | Start, stop and resume use the resolved choice |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every request follows the documentation read on 2026-12-22, recorded with its URL in `plan.md` section 3. A detail the pages do not settle is an open item for the live test |
| REQ-002 | A finished recording can be transcribed with `voxtral-small-transcribe-3-1`, with segment times, speaker labels, two to five candidate languages and the dictionary, from the final model choice, Re-transcribe and the CLI |
| REQ-003 | Dictation and live meeting text can use `voxtral-mini-transcribe-realtime-3-1`. A dropped connection loses no audio, never stops a recording and says so once |
| REQ-004 | One key serves all three uses and lives only in the credential vault. Missing key, refused key, 402, 429, no network and an unsupported file each have a clear message, and a 402 is never retried by the app |
| REQ-005 | Local models stay the default. Nothing is sent before a hosted pick, a one-time confirmation and an off Privacy mode |
| REQ-006 | The model control works during a meeting, before it, as the default and in Re-transcribe |
| REQ-007 | Precedence is the choice during the meeting, then the choice stored for it, then the default. A changed default rewrites no stored choice and no past meeting |
| REQ-008 | With a real key, both models return the fixture speech and every documented field is accepted |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-009 | A model that cannot run stays in the list with Download or Connect, limits are named, and a missing model falls back to the default with a visible note |
| REQ-010 | The meeting shows which model made its transcript |
| REQ-011 | Every new state has a render, and the catalog, playbook, design system, README, skills and changelog follow |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The gate passes twice at the same head with zero failures, equal counts and at least 3800 tests.
- **SC-002**: The test `the key lives in the vault and never in the settings file` passes, which reads the saved settings file and finds no key.
- **SC-003**: Playbook scenario MUE-267 passes with the operator's key.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | A Mistral account with API usage | REQ-008 stays open | The operator sets the key up, then MUE-267 runs |
| Risk | The service answers differently from its documentation | Medium | Every refusal shows the sentence Mistral sends, and the live text of the meeting is kept |
| Risk | Meeting audio goes out unnoticed | High | A badge on each hosted row, a one-time question, a cloud glyph on the closed control and Privacy mode |
| Risk | Parallel lanes change the same screens | Medium | New code sits in new files, and shared files carry a few lines |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance
- **NFR-P01**: The realtime model gets audio in pieces of 100 ms and a streaming delay of 480 ms.
- **NFR-P02**: A recording is sent as 16 kHz mono, one request per channel, and a silent channel is not sent.

### Security
- **NFR-S01**: The key is written to the Keychain item of the app only and is cut from every error text.
- **NFR-S02**: Requests use TLS, an ephemeral session and a neutral file name.

### Reliability
- **NFR-R01**: A lost socket keeps the recording whole and moves the live text to a local model.
- **NFR-R02**: A busy service is asked again only after the wait it names.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a silent channel is not sent, and a recording without speech says so.
- Maximum input: a file above the documented 2 GB is refused before the upload.
- Failure path: a refused request keeps the live text and the recording, and shows Retry.
- Resume: a resumed meeting keeps its earlier transcript and moves the new speaker numbers past it.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 21/25 | Twelve new source files and small edits in shared ones |
| Risk | 18/25 | A credential, a network API and the recording path |
| Research | 12/20 | Seven documentation pages, four details they leave open |
| **Total** | **51/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

The documentation leaves these open. MUE-267 answers them:

- Which 46 languages the realtime model accepts. The pages give the number and five excluded codes, not the list.
- How long one realtime session may last. The model page names meetings beyond one hour, while the 65,536 token context and the sample usage point to about 50 minutes.
- What a refused WebSocket handshake looks like for 401, 402 and 429. The app reads the HTTP status when the system reports one.
- Whether 402 and the Free mode header arrive in the shape the app reads.
- Whether the short ids `-3` and `-3-0` in some guide samples still work. The app sends the `-3-1` ids of the model pages.
<!-- /ANCHOR:questions -->
