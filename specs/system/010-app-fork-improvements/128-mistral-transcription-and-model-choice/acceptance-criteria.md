---
title: "Acceptance Criteria: Mistral transcription and model choice per meeting"
description: "The criteria this packet must satisfy before it may be closed. One is open: the live test with the operator's Mistral key."
trigger_phrases:
  - "mistral transcription acceptance criteria"
  - "mistral live test"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/128-mistral-transcription-and-model-choice"
    last_updated_at: "2026-12-22T04:00:00Z"
    last_updated_by: "w128-lane"
    recent_action: "Built everything that needs no key"
    next_safe_action: "Set up the Mistral key, then run playbook MUE-267 together"
    blockers:
      - "The operator's Mistral key is not set up yet"
    key_files:
      - "app/native/sources/transcriber-core/mistral-transcription-client.swift"
      - "app/native/sources/native-app/mistral-realtime-client.swift"
      - "app/native/sources/native-app/meeting-model-choice.swift"
      - "app/native/sources/native-app/meeting-model-menu.swift"
      - "app/native/sources/native-app/meeting-model-controller.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "w128-2026-12-22"
      parent_session_id: null
    completion_pct: 95
    open_questions:
      - "Does the real service accept every documented field"
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Mistral transcription and model choice per meeting

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/128-mistral-transcription-and-model-choice`
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-22
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|-------|-----|---------------------|--------------|--------|--------|-------------|
| AC-001 | REQ-001 | Given the code, When each request is compared with the record in `plan.md`, Then every field and event is documented and each open detail is a question in `spec.md` | `a file request carries the documented fields and hides the file name` at `app/native/tests/transcriber-tests/mistral-transcription-tests.swift:35`, `the socket opens for the model and settings go out before any audio` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:16` | Met | - | - |
| AC-002 | REQ-002 | Given a two-channel recording, When Mistral is the final model, Then each side is sent once, speakers and times land in the transcript and a retry sends no answered side again | `MistralRecordedTranscriptionTests` at `app/native/tests/transcriber-tests/mistral-transcription-tests.swift:189`, `the hosted final pass replaces the live text, names its model and drops the kept recording` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:222`, `MistralCLITests` at `app/native/tests/transcriber-tests/mistral-cli-tests.swift:12`, `an edit made while the pass waits is kept, and nothing is sent` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:261`, `an edit during the pass or before Retry is kept` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:282`, `every copy of a recording lives in the folder that launch empties` at `app/native/tests/transcriber-tests/mistral-transcription-tests.swift:201` | Met | - | - |
| AC-003 | REQ-003 | Given a meeting with live text from Mistral, When the socket drops, Then the recording stays whole, a local model goes on and one line says so | `switching the live model keeps the recording whole, and a drop falls back once` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:350`, `a dictation that fails or stays silent falls back to the model on this Mac` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:98`, render `07t-meeting-recording-models-fallback`, `a chunk takes its text from the session it was cut from` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:277`, `a session the service ends by itself counts as dropped` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:65`, `no word from before a cut, a pause or a break is written again after it` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:304`, `a chunk that is being read at the pause adds nothing after it` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:333`, `a Quill question that Mistral cannot write is written on this Mac` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:153` | Met | - | - |
| AC-004 | REQ-004 | Given each refusal, When it arrives, Then its own message shows, a 402 is asked once and the key appears nowhere | `each refusal has its own message` at `app/native/tests/transcriber-tests/mistral-transcription-tests.swift:95`, `a refused payment is asked once, keeps the live text and offers Retry` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:240`, `the service cannot make the app show or log the key` at `app/native/tests/transcriber-tests/mistral-transcription-tests.swift:145`, render `components/mistral-connection` | Met | - | - |
| AC-005 | REQ-005 | Given a fresh install, When a hosted model is picked, Then one question comes first, and Privacy mode blocks the send | `a hosted setting waits for the yes, once for all three uses` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:82`, `Privacy mode keeps a hosted choice from starting and says so` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:125`, renders `27t-settings-mistral-consent`, `components/meeting-model-consent`, `Privacy mode and Remove stop a pass that is sending` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:306`, `Remove also takes stored picks` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:152`, `a dictation stopped by Privacy mode is written on this Mac` at `app/native/tests/transcriber-tests/mistral-realtime-tests.swift:113`, render `28s-settings-meetings-mistral-consent`, `Privacy mode and Remove stop a Quill question and a dictation that are sending` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:328`, `Remove during a dictation takes the provider back at once` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:354` | Met | - | - |
| AC-006 | REQ-006 | Given each place of the control, When it is opened, Then it names the model and changes it | `app/native/sources/native-app/meeting-model-surfaces.swift:165`, renders `07r-meeting-recording-models`, `07s-meeting-recording-models-menu`, `07u-meeting-recording-models-narrow`, `01r-meetings-models-default`, `01s-meetings-models-next-event`, `components/floating-transcript-models`, `03-meetings-empty` | Met | - | - |
| AC-007 | REQ-007 | Given a pick, a stored choice and a default, When a meeting starts, Then the nearest one wins and a changed default rewrites nothing | `during the meeting wins, then the stored choice, then the default` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:30`, `changing the default leaves a stored choice and a past meeting alone` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:100`, `the choice for the next meeting survives a failed start` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:173` | Met | - | - |
| AC-008 | REQ-009 | Given a model that is not downloaded, not connected or gone, When the list opens or the meeting starts, Then the fixing action shows and the default takes over with a note | `every model stays listed, with the one step that makes it usable` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:214`, `a model that is gone falls back to the default and names both` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:46`, renders `components/meeting-model-menu-final`, `components/meeting-model-menu-live`, `a Mistral row in Settings says that it sends audio` at `app/native/tests/transcriber-tests/meeting-model-controller-tests.swift:195`, renders `28t-settings-meetings-model-menu`, `07v-meeting-recording-models-missing`, `32-models-streaming`, `a live model has one name in the control, in Settings and on the Models page` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:320` | Met | - | - |
| AC-009 | REQ-010 | Given a transcribed meeting, When it opens, Then the header names its model | `a meeting keeps the model that made its transcript` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:162`, render `04r-meeting-model-made-by`, render `04s-meeting-retranscribe-models`, `a page of models starts at the current one, so Return keeps it` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:271`, `a list of switches starts at its first row` at `app/native/tests/transcriber-tests/meeting-model-choice-tests.swift:295` | Met | - | - |
| AC-010 | REQ-011 | Given the final tree, When the build, two gates, the document checks and the screenshot check run, Then all pass | the logs named in `implementation-summary.md`, `app/assets/screenshots/manifest.tsv:1` | Met | - | - |
| AC-011 | REQ-008 | Given the operator's key, When playbook MUE-267 runs step by step, Then the connection reads Connected, both models return the fixture speech with times and two speakers, the dictation is typed and the meeting keeps the lines read while the network was off | `app/manual-testing-playbook/transcription-models/mistral-backend.md` | Unmet | - | - |
<!-- /ANCHOR:criteria -->

### The live test, step by step

- [ ] AC-011 with the operator present:
  1. Create a key in the Mistral console on an account with API usage. Never paste it in a chat or a report.
  2. In Settings, Dictation, Mistral, paste the key, press Return and click **Test connection**.
  3. Type `nl, en` in **Languages you speak**.
  4. Run `transcriber-cli mistral-check ~/Desktop/lantern-orchard.m4a --realtime`.
  5. Dictate one line with **Provider** set to **Mistral**.
  6. Record a short meeting with live text from Voxtral Realtime 3.1, turn Wi-Fi off for two lines and on again.
  7. Choose Voxtral Small 3.1 as the final model, stop, and read the transcript.
  8. Answer the open questions in `spec.md` section 10 from what the service returned.

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

AC-011 is unmet, because it needs the operator's Mistral key and a shared live test.
<!-- /ANCHOR:closure -->
