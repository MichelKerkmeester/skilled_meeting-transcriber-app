---
title: "Decision Record: Mistral transcription and model choice per meeting"
description: "Why the hosted models ask once, why one control holds both choices, and which design choices wait for the operator."
trigger_phrases:
  - "mistral transcription decision record"
  - "model control decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/128-mistral-transcription-and-model-choice"
    last_updated_at: "2026-12-22T04:00:00Z"
    last_updated_by: "w128-lane"
    recent_action: "Recorded the choices that wait for the operator"
    next_safe_action: "Judge the default pending operator choices from the renders"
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
      - "Which default pending operator choices should change"
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
# Decision Record: Mistral transcription and model choice per meeting

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: One consent for every use of Mistral

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, default pending operator |
| **Date** | 2026-12-22 |
| **Deciders** | The lane, for the operator to judge from the renders |

---

<!-- ANCHOR:adr-001-context -->
### Context

Three uses can send audio to Mistral: dictation, live meeting text and the final transcript. The first send must be a clear choice.

### Constraints

- Local models stay the default
- Privacy mode blocks hosted speech
<!-- /ANCHOR:adr-001-context -->

---

<!-- ANCHOR:adr-001-decision -->
### Decision

**We chose**: One question at the first hosted pick, valid for all three uses until Remove.

**How it works**: The question names what leaves the Mac. The answer is stored in the settings file, the key in the vault. Every send checks key, answer and Privacy mode again. Remove clears both, stops what is being sent, a Quill question included, and drops every default and stored pick that used Mistral. Speech that is being recorded then goes on and is written on this Mac. Emptying the key field does the same.
<!-- /ANCHOR:adr-001-decision -->

---

<!-- ANCHOR:adr-001-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **One question** | Clear and quiet | It covers uses not tried yet | 8/10 |
| A question per use | More exact | Three prompts for one decision | 6/10 |

**Why this one**: Each hosted row keeps its Sends audio badge, so the one question does not hide a later send.
<!-- /ANCHOR:adr-001-alternatives -->

---

<!-- ANCHOR:adr-001-consequences -->
### Consequences

**What improves**:
- A person is asked in plain words before the first send

**What it costs**:
- The question does not return for a new use. Mitigation: the badge and the cloud glyph stay visible

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A person forgets the answer | M | Remove in Settings resets it |
<!-- /ANCHOR:adr-001-consequences -->

---

<!-- ANCHOR:adr-001-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for it |
| 2 | **Beyond Local Maxima?** | PASS | The table above names the other option |
| 3 | **Sufficient?** | PASS | Each hosted row keeps its Sends audio badge, so the one question does not hide a later send. |
| 4 | **Fits Goal?** | PASS | It serves REQ-005 to REQ-007 |
| 5 | **Open Horizons?** | PASS | Another hosted model can join the same list |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-001-five-checks -->

---

<!-- ANCHOR:adr-001-impl -->
### Implementation

**What changes**:
- `meeting-model-controller.swift` holds the pick until the answer

**How to roll back**: ask per use by keying the stored answer to the use
<!-- /ANCHOR:adr-001-impl -->
<!-- /ANCHOR:adr-001 -->

---

<!-- ANCHOR:adr-002 -->
## ADR-002: One control for the live and the final model

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, default pending operator |
| **Date** | 2026-12-22 |
| **Deciders** | The lane, for the operator to judge from the renders |

---

<!-- ANCHOR:adr-002-context -->
### Context

The operator wants to choose the model per meeting and the default without opening Settings.

### Constraints

- No native menu or picker
- Other lanes change the same screens
<!-- /ANCHOR:adr-002-context -->

---

<!-- ANCHOR:adr-002-decision -->
### Decision

**We chose**: One small control that names both models and opens the shared action panel.

**How it works**: The closed control reads Live and Final by name. The panel holds a row for each, then Make this the default and Use the default. The final model carries a line that says it applies to the whole recording.
<!-- /ANCHOR:adr-002-decision -->

---

<!-- ANCHOR:adr-002-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **One control** | Same place and words on every screen | One more step to a model | 8/10 |
| Two dropdowns | One step less | Too wide for the floating transcript | 5/10 |

**Why this one**: It fits the floating transcript and the Up next card, where two dropdowns do not.
<!-- /ANCHOR:adr-002-alternatives -->

---

<!-- ANCHOR:adr-002-consequences -->
### Consequences

**What improves**:
- The same control works before, during and after a meeting

**What it costs**:
- A pick takes two steps. Mitigation: search in the panel

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| The two models are mixed up | M | Each row says what it changes and when |
<!-- /ANCHOR:adr-002-consequences -->

---

<!-- ANCHOR:adr-002-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for it |
| 2 | **Beyond Local Maxima?** | PASS | The table above names the other option |
| 3 | **Sufficient?** | PASS | It fits the floating transcript and the Up next card, where two dropdowns do not. |
| 4 | **Fits Goal?** | PASS | It serves REQ-005 to REQ-007 |
| 5 | **Open Horizons?** | PASS | Another hosted model can join the same list |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-002-five-checks -->

---

<!-- ANCHOR:adr-002-impl -->
### Implementation

**What changes**:
- `design-system/organisms/meeting-model-control.swift` and `meeting-model-menu.swift`

**How to roll back**: remove the calls in the shared screens, and the Settings rows still work
<!-- /ANCHOR:adr-002-impl -->
<!-- /ANCHOR:adr-002 -->

---

<!-- ANCHOR:adr-003 -->
## ADR-003: A meeting without an event starts from the next meeting choice

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, default pending operator |
| **Date** | 2026-12-22 |
| **Deciders** | The lane, for the operator to judge from the renders |

---

<!-- ANCHOR:adr-003-context -->
### Context

A choice before a meeting needs an owner. A calendar meeting has an occurrence, a meeting from the button has none.

### Constraints

- The choice must survive a restart of the app only for an event
- A default must not change silently
<!-- /ANCHOR:adr-003-context -->

---

<!-- ANCHOR:adr-003-decision -->
### Decision

**We chose**: Store the choice with the occurrence, and hold one next meeting choice for a start without an event.

**How it works**: The overview control sets the next meeting, and the choice is used up once a recording runs. An event keeps its own choice whichever way the recording starts, and each occurrence of a series has its own. A pick is also kept with the meeting, for the last 200, so a resumed meeting uses it again.
<!-- /ANCHOR:adr-003-decision -->

---

<!-- ANCHOR:adr-003-alternatives -->
### Alternatives Considered

| Option | Pros | Cons | Score |
|--------|------|------|-------|
| **Event store and one next choice** | Exact owner for each choice | Two scopes in one panel | 8/10 |
| Only a default | Simple | One meeting cannot differ | 3/10 |

**Why this one**: It is the smallest set that lets one meeting differ from the default.
<!-- /ANCHOR:adr-003-alternatives -->

---

<!-- ANCHOR:adr-003-consequences -->
### Consequences

**What improves**:
- One meeting can use another model without touching the default

**What it costs**:
- The overview panel has two groups. Mitigation: headings Next meeting and Default for new meetings

**Risks**:

| Risk | Impact | Mitigation |
|------|--------|------------|
| A stored choice outlives its event | L | Old occurrences are dropped |
<!-- /ANCHOR:adr-003-consequences -->

---

<!-- ANCHOR:adr-003-five-checks -->
### Five Checks Evaluation

| # | Check | Result | Evidence |
|---|-------|--------|----------|
| 1 | **Necessary?** | PASS | The operator asked for it |
| 2 | **Beyond Local Maxima?** | PASS | The table above names the other option |
| 3 | **Sufficient?** | PASS | It is the smallest set that lets one meeting differ from the default. |
| 4 | **Fits Goal?** | PASS | It serves REQ-005 to REQ-007 |
| 5 | **Open Horizons?** | PASS | Another hosted model can join the same list |

**Checks Summary**: 5/5 PASS
<!-- /ANCHOR:adr-003-five-checks -->

---

<!-- ANCHOR:adr-003-impl -->
### Implementation

**What changes**:
- `meeting-model-choice.swift` holds the store and the precedence

**How to roll back**: drop the stored choices, and the default applies
<!-- /ANCHOR:adr-003-impl -->
<!-- /ANCHOR:adr-003 -->

---

<!-- ANCHOR:default-pending-operator -->
## Default Pending Operator

No board was approved for this packet. These choices follow the brief and the design system. The operator can change each one after seeing its render.

| Choice | Render |
|--------|--------|
| The control sits in a line under the recording bar, with the effect of a hosted model on the right | `07r-meeting-recording-models`, `07s-meeting-recording-models-menu` |
| A dropped connection shows one amber line in that same place | `07t-meeting-recording-models-fallback` |
| The floating transcript shows the control under its status line | `components/floating-transcript-models` |
| The overview shows the default beside Privacy with a name that gets shorter as the room shrinks. The Up next card gives the control a line of its own, so the model always has its name | `01r-meetings-models-default`, `01s-meetings-models-next-event`, `01d-meetings-narrow`, `01z-meetings-compact-rail-740` |
| Hosted rows carry a cloud glyph and a Sends audio badge | `components/meeting-model-menu-final`, `components/meeting-model-menu-live` |
| The Mistral section sits in Settings, Dictation, under the provider rows | `27r-settings-mistral-not-connected`, `27s-settings-mistral-connected` |
| The meeting header names the model as plain text beside the length | `04r-meeting-model-made-by` |
| In Settings a Mistral choice carries a second line, Sends audio to Mistral, and Connect when there is no key. A local model that is missing offers Download | `28t-settings-meetings-model-menu`, `28r-settings-meetings-mistral`, `27b-settings-dictation-provider-menu` |
| Each model has one short name in every list, control, note and page, such as Voxtral Small 3.1 and Parakeet Live. What a live model writes stands under its name in Settings | `28t-settings-meetings-model-menu`, `07v-meeting-recording-models-missing`, `32-models-streaming` |
| A page of models opens on its current row, so Return in Re-transcribe keeps the model that made the transcript. The question before the pass names the model. A list of switches, such as the tags of a word, opens on its first row | `04s-meeting-retranscribe-models` |
| Nemotron closes each part of speech at its own end, as Apple Speech does, and starts the next one empty. No word is saved twice, and the model no longer hears across two parts | none |
| A Quill question that Mistral or OpenAI cannot write is written by a model on this Mac. When none can, the message names the problem with the service | none |
| A line that does not fit beside the control goes under it in full | `07u-meeting-recording-models-narrow`, `07v-meeting-recording-models-missing` |
| An edit made before the final transcript is ready always stays. No Retry is offered, and a recording that was kept only for that pass is dropped. Re-transcribe can still replace the edit, because it asks first | none |
| A meeting that is resumed drops the final pass its earlier session still had open, because that pass would replace the joined transcript | none |
| Default realtime delay is 480 ms, inside the documented range | none |
<!-- /ANCHOR:default-pending-operator -->

---

<!-- ANCHOR:operator-decisions -->
## Operator Decisions

| ID | Decided | Why | Supersedes | Carried by |
|----|---------|-----|------------|------------|
| Q001 | Support both Mistral models, keep the packet open until the key is set up and tested together, and make the model choice per meeting and the default easier to reach | The operator wants to test the real service together before this closes | none | REQ-002, REQ-003, REQ-006, REQ-008, AC-011 |
<!-- /ANCHOR:operator-decisions -->

---

<!-- ANCHOR:operator-answers-verbatim -->
## Appendix: Verbatim Operator Answers

Each appendix item uses the same id as its operator decision.

### Q001

"Add support for both, keep open end untill insetup the api key under your instructions and weve tested it but donadd support also take opportunity to more easily set transcriver model per meeting on the fly snd default model, maybe also default model before hand from meeting overview or other ux improvements"
<!-- /ANCHOR:operator-answers-verbatim -->
