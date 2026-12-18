---
title: "Goal: Capture mode switch"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/062-capture-mode-switch"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the manual app check and the closing alignment record"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
# Goal: Capture mode switch

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Let one meeting record the call plus the microphone or the room microphone alone, chosen per event before it starts and switchable while it records, with the meeting row and `muesli-cli` carrying what it recorded and `plan.md` exposing the engine hook a UI control builds on.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Runs as an item inside the one `/deep:loop` graph loop owned by `specs/system/010-app-fork-improvements/goal.md`. Open questions take this packet's recommended default. The loop stops for the operator on one-way decisions: a history rewrite or new public repo, the bundle ID change, repo and folder renames, and any deletion of user data. This packet holds no such one-way decision. |
| D2 | Landing is one package after done: commit, push the public repo, mirror to the AI Systems repo and push, and a hidden install after `muesli-cli` shows nothing recording; relaunch hidden with `open -g -j` and stop by recorded pid with `kill -TERM`. The AI Systems mirror history is never rewritten. |
| D3 | Upstream Muesli is never repinned again; this packet holds no repin or upstream merge decision. |
| D4 | The mode and switch ledger are device-local on the meeting row as additive nullable columns, with no iCloud sync and no new dependency or thread; the ledger is stored only when the meeting actually switched. |
| D5 | In person opens no system audio tap and records the microphone alone. A live switch pauses or resumes the tap and never stops it, keeps one system file, advances the system chunk clock over an in-person stretch, maps diarization through the ledger, and leaves the mode and ledger unchanged when a switch is refused. Pause is not a mode change and is not in the ledger. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `MeetingCaptureModeTests` and `MeetingCaptureModeChoicesTests` pass: `MeetingCaptureMode.defaultForEvent(hasMeetingLink:)` returns `call` with a link and `inPerson` without one, `MeetingCaptureModeDefault` overrides both ways, stored values round-trip as `call` and `in_person`, and a per-event choice is remembered until start, consumed, cleared and resolved with manual start kept. Evidence: `app/muesli-native/sources/muesli-core/meeting-capture-mode.swift:13-14,35-37,53-54,75`, `meeting-capture-mode-choices.swift:13-51` and the suites at `app/muesli-native/tests/muesli-tests/meeting-capture-mode-tests.swift:10,79,221` (26 tests), listed at `scripts/fork.sh:142-144`
- [x] In person starts no system tap: `meeting-capture-lifecycle.swift` skips `includeSystemAudio` start and `meeting-session.swift` passes `captureMode`, and a meeting started in person stores `capture_mode = in_person` with no `system_audio_path`. Evidence: `app/muesli-native/sources/muesli-native-app/meeting-capture-lifecycle.swift:59,162-166` and `meeting-session.swift:403`
- [x] `MeetingCaptureModeTraceTests` passes: a live call switched to in person and back keeps both halves as three ordered segments, and a refused switch returns false before any ledger write while a meeting that never switched stores no ledger. Evidence: `meeting-capture-mode-tests.swift:79` suite, `meeting-session.swift:562-589` and `meeting-capture-mode.swift:170-172`
- [x] `muesli-cli meetings --json` reads `MeetingRecord.captureMode` and `captureModeSegments` into the payload, and `plan.md` section 5 names a controller read and set hook (`captureMode(forEventID:hasMeetingLink:)`, `setCaptureMode(_:forEventID:)`, `setActiveMeetingCaptureMode(_:)`) and the `appState` observables. Evidence: `app/muesli-native/sources/muesli-cli/muesli-cli.swift:273,288,322-323,346-347`, `muesli-controller.swift:10084,10104,10134`, `app-state.swift:254-256` and `plan.md` section 5
- [x] `bash scripts/fork.sh build` prints an ok line, both runs of `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` end with `gate exit=0`, and `MeetingCaptureModeTests`, `MeetingCaptureModeTraceTests`, `MeetingCaptureModeChoicesTests` and `MeetingCaptureModeControlTests` are in `TEST_FILTERS` of `scripts/fork.sh`. Evidence: `implementation-summary.md` section 4 records the release ok line and gate runs from the engine and UI hand-backs, at HEAD the four suites are listed at `scripts/fork.sh:142-145`
- [x] `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/062-capture-mode-switch --strict` prints `RESULT: PASSED`. Evidence: recC lane run on 2026-12-18 printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`
- [ ] `specs/system/010-app-fork-improvements/062-capture-mode-switch/implementation-summary.md` records the closing `/local-skilled-alignment` report-only run's report path and all P0 and P1 outcomes. Operator item: no closing alignment report is recorded in the packet and whether that run happened is UNKNOWN
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from this phase's `spec.md`, `acceptance-criteria.md`, `plan.md`, `tasks.md`, `checklist.md` and `research.md`, plus `specs/system/010-app-fork-improvements/wednesday-queue.md` |
| Packet records closed | Done | recC lane, 2026-12-18: the engine and the UI step are at HEAD, `implementation-summary.md` records the panel locations, the suites at `scripts/fork.sh:142-145` and the operator items. The closing alignment report is not recorded and stays an operator item along with the manual app and VoiceOver checks |

### Deviations and findings

| Item | Note |
|------|------|
| Scope note | `spec.md` and `implementation-summary.md` originally described the engine half and placed the UI control out of this packet, while `tasks.md` T030 to T039 and the UI section of `checklist.md` record a UI step built on the hook in the same clone. At recC closure on 2026-12-18 both records name the landed UI step (`meeting-capture-mode-control.swift:182` and its callers) so the packet reads as one whole. The nine criteria in `acceptance-criteria.md` are all Met. |
<!-- /ANCHOR:log -->
