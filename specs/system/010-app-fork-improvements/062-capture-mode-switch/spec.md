---
title: "Feature Specification: Phase 62: capture-mode-switch"
description: "A per-meeting capture mode: Live meeting records the call plus the mic with speakers split, In person records the mic alone like a voice note. Chosen per event before it starts and switchable while recording, stored on the meeting, with the engine API a designer builds the control on."
trigger_phrases:
  - "capture mode switch"
  - "phase 62 capture mode"
  - "in person meeting capture"
  - "live meeting versus in person"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 62: capture-mode-switch

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-14 |
| **Branch** | main, built on branch `capture-mode` in the clone `~/muesli-recovery/cm` on `db2ba09` and landed in the fresh public history `6ebeae95` |
| **Parent Spec** | ../spec.md |
| **Phase** | 62 of 62 |
| **Predecessor** | 061-component-library |
| **Successor** | None |
| **Handoff Criteria** | `swift build` exits 0, the gate passes twice from this tree, `fork.sh build` prints its ok line, the three capture-mode suites are in `TEST_FILTERS`, and the email-free engine is on branch `capture-mode` for the UI step |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: this is the engine half of one feature. It adds the pure mode model and its ledger in `muesli-core`, the columns and store methods that carry it, `AppConfig.meetingCaptureModeDefault` and its settings definition, the capture lifecycle's system-tap gate, the session's mode switch, the controller's resolution and hook API, the CLI fields, and three test suites.

It does **not** draw anything. No card control, no pill control, no settings screen work beyond the definition: a designer builds those on the hook API this packet documents in `plan.md` under "UI hook for the designer". It does not touch meeting detection, the auto-stop policy, the summary prompt or the meeting chat.

**Closure note (recC lane, 2026-12-18):** the engine half landed first, and the UI step built on that hook landed later in the same packet (`tasks.md` T030-T039 and the UI section of `checklist.md`, all checked). At HEAD the control exists at `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift:182` with its static copy helpers, the Today band uses it at `meetings-today-overview.swift:590`, Command-K and Command-L at `meeting-detail-chrome.swift:36,199-200`, the live header summary at `meeting-detail-view.swift:2402,2432`, the settings definition at `muesli-settings-definitions.swift:699`, and the catalog and playbook at `app/feature-catalog/meeting-recording/capture-mode.md` and `app/manual-testing-playbook/meeting-recording/capture-mode.md` (MUE-221).

**Dependencies**:

- `meeting-session.swift`, `meeting-capture-lifecycle.swift`, `meeting-chunk-timing-tracker.swift` and their existing Pause behaviour.
- `dictation-store.swift` migrations and `MeetingRecord`, shared with `muesli-cli`.
- The follow-up step (a designer's UI) reads `appState.activeMeetingCaptureMode`, `appState.eventCaptureModes` and `controller.setCaptureMode(_:forEventID:)`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Every meeting records the same way: the system audio tap plus the microphone. A meeting that
happens in a room has no call audio to tap, so it records a silent second channel, pays for the
tap's device and permission cost, and carries the "Others" system diarization the room cannot
produce. A call that a person wants recorded while they sit in the room cannot be told apart from
that, and nothing on the meeting record says which kind of meeting it was.

### Purpose
Let one meeting record the call or the room, chosen before it starts and switchable while it
runs, with the meeting itself storing what it recorded.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
## 3. MEASURED BEHAVIOR

Current tree, before this change:

```
$ grep -n "useCoreAudioTap\|CoreAudioSystemRecorder()" sources/muesli-native-app/meeting-session.swift
360:        } else if config.useCoreAudioTap {
361:            self.systemAudioRecorder = CoreAudioSystemRecorder()
```

Every meeting session builds a system recorder, and `MeetingCaptureLifecycle.start` starts it
whether or not the event had a call (`meeting-capture-lifecycle.swift:159`, before this change).
No `meetings` column, `MeetingRecord` field or CLI payload field carries a capture mode:

```
$ grep -c "capture_mode" sources/muesli-core/dictation-store.swift
0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 4. SCOPE

**In scope**

- `sources/muesli-core/meeting-capture-mode.swift`: the mode, the configured default, the segment and the trace.
- `sources/muesli-core/dictation-store.swift` and `storage-models.swift`: `capture_mode` and `capture_mode_segments`, the create, complete and live-update methods, the record fields.
- `sources/muesli-native-app/models.swift`: `meetingCaptureModeDefault`.
- `sources/muesli-native-app/muesli-settings-definitions.swift`: one menu definition.
- `sources/muesli-native-app/meeting-capture-lifecycle.swift`: no tap for in person, and a tap toggle inside a live capture.
- `sources/muesli-native-app/meeting-capture-mode-choices.swift`: the per-event memory.
- `sources/muesli-native-app/meeting-session.swift`, `meeting-chunk-timing-tracker.swift`: the switch, the ledger, the clock skip.
- `sources/muesli-native-app/muesli-controller.swift`, `app-state.swift`, `speaker-resume-labels.swift`: resolution, hook API, persistence.
- `sources/muesli-cli/muesli-cli.swift`: the mode and the ledger in the JSON output.
- `tests/muesli-tests/meeting-capture-mode-tests.swift` and three lines in `scripts/fork.sh`.

**Out of scope**

- Any view. No card control, no pill control, no settings row beyond its definition.
- Changing what a Pause does, or the auto-stop policy.
- Syncing the mode through iCloud. It is a device-local field of the meeting row.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 5. REQUIREMENTS

**Functional**

- FR1: `MeetingCaptureMode` has exactly `call` and `inPerson`, Codable as `call` and `in_person`.
- FR2: the default for an event is `call` when it has a meeting link and `inPerson` when it has none.
- FR3: one setting, `Default capture mode`, chooses Automatic (the link rule), Live meeting or In person for every meeting that carries no choice of its own.
- FR4: a mode chosen for an upcoming event is remembered by event id until that recording starts, and then dropped.
- FR5: starting a recording uses the chosen mode. In person starts no system tap at all, and the meeting transcribes as the mic channel alone.
- FR6: switching a live recording stops or starts call audio from that moment, keeps both parts in the transcript, and records the boundary on the meeting clock.
- FR7: the meeting row stores the opening mode and the segment ledger; `muesli-cli meetings` shows both.
- FR8: the controller exposes read and set for the event choice, and set for the live meeting, plus an observable app-state value.

**Non-functional**

- NFR1: a switch never discards captured audio, and a refused switch leaves the mode as it was.
- NFR2: the ledger is only written when the meeting actually switched, so an ordinary meeting keeps null columns.
- NFR3: the change adds no new dependency and no new thread.

**Constraints**

- The settings definition follows `muesli-settings-definitions.swift`: one `menu` with stable ids and readback through `AppConfig`.
- The store guards every write with `GlobalSearchIndex.stepSourceWrite`, like its neighbours.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 6. SUCCESS CRITERIA

- SC1: `MeetingCaptureMode.defaultForEvent(hasMeetingLink:)` returns call and in person for the two cases, and `MeetingCaptureModeDefault` overrides it in both directions.
- SC2: the three new suites pass inside the gate: `MeetingCaptureModeTests`, `MeetingCaptureModeTraceTests`, `MeetingCaptureModeChoicesTests`.
- SC3: a meeting started in person writes a row with `capture_mode = in_person` and no `system_audio_path`.
- SC4: a call meeting switched to in person and back stores three segments in order and shows them in `muesli-cli meetings --json`.
- SC5: `swift build` exits 0, the gate passes twice, `fork.sh build` prints its ok line.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 7. RISKS

| Risk | Impact | Mitigation |
|------|--------|------------|
| The paused tap leaves no frames, so the system file's clock compresses | Speaker labels or chunk offsets land on the wrong minute | The chunk clock is advanced at each boundary, diarization is mapped through the ledger, and both are tested |
| A meeting that starts in person cannot have call audio before the switch | Missing audio, not wrong audio | The ledger states the switch, and the limit is written in `research.md` |
| The new columns break an older or newer database | Unreadable meetings | Additive columns with the existing `ALTER TABLE` list; reads use `MeetingRecord` defaults; no `SELECT *` in the tree |
| The controller's resolution drops the manual start mode | Menu-bar and hotkey meetings change behaviour | Resolution keeps `MeetingCaptureMode.manualStart` for a start with no event, and a test covers it |
| A designer needs more than the hook | Rework in the UI step | The hook is documented in `plan.md` with its exact names |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS

None. The operator chose call versus in person per meeting, switchable before it starts and while it runs, and left the control itself to the design step.
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:nfr -->
## 9. NON-FUNCTIONAL REQUIREMENTS

- Latency: a mode switch costs one driver pause or resume plus one chunk rotation, both already on the capture path.
- Privacy: in-person meetings open no system audio tap, so no call audio leaves the process.
- Storage: two nullable text columns; the ledger is null for every meeting that never switched.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## 10. EDGE CASES

- An event with no meeting link that starts as a call (a manual override) still works: the tap opens late and the ledger starts with the call segment.
- A second tap on the same mode is a no-op, and the ledger gains no zero-length segment.
- Switching during a Pause is accepted by the phases, and the boundary lands on the meeting clock.
- A meeting stopped while the tap is paused still saves the call audio captured before the switch.
- A switch refused because the tap cannot start shows the old mode and writes no ledger row.
- A meeting that never switches stores `capture_mode` and a null ledger, and the CLI shows the mode alone.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## 11. COMPLEXITY

Level 2: two `muesli-core` files, six app files, one CLI file, one test file and one line of
`scripts/fork.sh`. The risky part is the clock, not the volume of code: the chunk timing tracker
and the diarization map are the two places a mistake would show as misplaced speech, and both have
unit tests that pin the arithmetic.
<!-- /ANCHOR:complexity -->
