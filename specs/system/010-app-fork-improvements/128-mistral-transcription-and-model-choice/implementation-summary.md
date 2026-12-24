---
title: "Implementation Summary"
description: "The two hosted Voxtral 3.1 models can now write dictation, live meeting text and finished transcripts, and one control chooses the model where the meeting is. The live test with a real key is open."
trigger_phrases:
  - "mistral transcription implementation summary"
  - "model choice implementation summary"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/128-mistral-transcription-and-model-choice"
    last_updated_at: "2026-12-22T10:00:00Z"
    last_updated_by: "w128-lane"
    recent_action: "Built, rendered and gated everything that needs no key"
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
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 128-mistral-transcription-and-model-choice |
| **Completed** | Open: waits for the operator's Mistral key and the live test |
| **Level** | 2 |
| **Branch** | `w128` from `1658c8fe` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

You can choose which model writes a meeting while you are in it, before it starts or afterwards. Two hosted Mistral models join the local ones, and nothing goes out until you pick one and agree.

### Mistral as a hosted transcriber

The file model writes finished recordings with speaker labels and times. The realtime model writes dictation and live meeting text. When the connection drops, a local model takes over, the recording goes on and one line says so.

### The model where the meeting is

One control names the live and the final model. It sits in the meeting page, the floating transcript, the meetings overview, the Up next card and the empty state. A choice on an event stays with that occurrence, and a resumed meeting keeps its own.

### What stops a send and what is never replaced

Privacy mode and Remove stop live text, a running dictation, a Quill question and a final pass that is being sent. The meeting, the dictation and the question go on with a model on this Mac. A text that the user edited before the final transcript was ready is never replaced. After a change of live model, half-heard speech takes its text from the recording. A pause cuts the part first, so the live model also writes the first part after it. Nemotron closes each part at its own end, so no word is saved twice. A Quill question that the service cannot write is written on this Mac too.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `app/native/sources/transcriber-core/mistral-transcription-client.swift` | Created | File request, connection check, retry rules |
| `app/native/sources/native-app/mistral-realtime-client.swift` | Created | Socket, dictation session, meeting stream |
| `app/native/sources/native-app/mistral-recorded-transcription.swift` | Created | Final transcript, one request per channel |
| `app/native/sources/native-app/meeting-model-choice.swift` | Created | Choices, precedence and event store |
| `app/native/sources/native-app/meeting-model-menu.swift` | Created | Rows and copy of the control |
| `app/native/sources/native-app/meeting-model-controller.swift` | Created | Picks, consent and the final pass |
| `app/native/sources/transcriber-cli/mistral-command.swift` | Created | CLI model and the live check |
| `app/native/sources/transcriber-core/dictation-store.swift` | Modified | `transcription_model` column |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The requests were compared with the documentation, then built against a stand-in transport and synthetic audio. The renders come from fixtures in a synthetic home. No test, render or check called the real service or read a key. Nothing is pushed or installed.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| One question covers every use of Mistral | Three prompts for one decision hide the point, see ADR-001 |
| One control holds the live and the final model | It fits every screen that needs it, see ADR-002 |
| A choice belongs to an occurrence, or to the next meeting once | One meeting can differ without changing the default, see ADR-003 |
| Live text has no speaker labels | The service replaces the running text with segments when they are on |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `gate.sh` at `ddc48fb2` | 3955 tests in 341 suites, 0 failures, exit 0, lane log `y1.log`. The two gates at the final head are named in the lane summary |
| Focused run at the code of `cd68988f` | 497 tests in 40 suites, 0 failures. It also covers `MeetingStreamingPartialSessionTests`, which the gate filter does not name, lane log `r3f1.log` |
| `bash scripts/app.sh build` | `ok` line with signature, bundle id, no update feed and Shortcuts metadata, exit 0, at the commit named in lane log `build5.log`. The app was not installed |
| `python3 app/scripts/check_set.py app/assets/screenshots` | 370 pictures, 22 of them new in this packet, `RESULT: PASS` |
| `check_readme_images.py --root .` | stale=0, `RESULT: PASS` |
| `convention_check.py app` | `violations=0` |
| `check_catalog_anchors.py` | 266 entries, 1162 anchors, `violations=0` |
| `check_playbook_scenarios.py` | 266 scenarios, `violations=0` |
| Playbook MUE-267 with a real key | Not run. Waits for the operator's key |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The real service was never called.** AC-011 stays open until the operator's key is set up.
2. **The length of one realtime session is not documented.** When the service ends a session, the live text falls back to a local model, and the recording goes on.
3. **The CLI writes no live text.** `mistral-check --realtime` streams a file for the live test only.
4. **An edited meeting without a saved recording gets no final transcript.** The edit stays, and the recording that was kept only for that pass is dropped. Default pending operator.
5. **Nemotron was tested with a stand-in for its Core ML models.** The engine and the meeting code are the real ones. How well the model writes a part that starts empty was not measured on real speech.
<!-- /ANCHOR:limitations -->
