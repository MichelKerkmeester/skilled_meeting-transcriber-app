---
title: "Implementation Summary"
description: "The capture mode switch: a pure mode model and ledger in muesli-core, a gated system tap in the capture lifecycle, a live switch that keeps both halves on the meeting clock, the mode and ledger on the meeting row, the CLI fields, the UI control step built on the hook and four test suites. Landed in the fresh public history 6ebeae95, closed on 2026-12-18 in the recC lane with manual checks in the running app deferred to the operator."
trigger_phrases:
  - "capture mode switch implementation summary"
  - "in person meeting capture summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/062-capture-mode-switch"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the manual app check and the closing alignment record"
    blockers: []
    key_files:
      - "app/muesli-native/sources/muesli-core/meeting-capture-mode.swift"
      - "app/muesli-native/sources/muesli-native-app/meeting-session.swift"
      - "app/muesli-native/sources/muesli-native-app/meeting-capture-mode-control.swift"
      - "app/muesli-native/sources/muesli-native-app/muesli-controller.swift"
---
<!-- SPECKIT_TEMPLATE_SOURCE: implementation-summary | v2.4 -->
# Implementation Summary: Phase 62: capture-mode-switch

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | system/010-app-fork-improvements/062-capture-mode-switch |
| **Level** | 2 |
| **Status** | Closed on 2026-12-18 in the recC lane. Manual checks in the running app deferred to the operator |
| **Branch** | main, built on branch `capture-mode` in `~/muesli-recovery/cm` on `db2ba09` and landed in the fresh public history `6ebeae95` |
| **Scope** | The engine half and the UI step built on the hook (`tasks.md` T030-T039, `checklist.md` UI section), both landed |

### Closure in the recC lane (2026-12-18)

The engine and the UI step are at HEAD under `app/`. The model and ledger sit at `app/muesli-native/sources/muesli-core/meeting-capture-mode.swift:13-14,35-37,51-82,170-172`, the per-event memory at `app/muesli-native/sources/muesli-native-app/meeting-capture-mode-choices.swift:13-51`, the setting at `models.swift:2334` and `muesli-settings-definitions.swift:699`, the tap gate and live switch at `meeting-capture-lifecycle.swift:59,162-166,199` and `meeting-session.swift:403,555,562-589`, the controller hook at `muesli-controller.swift:10084,10104,10134` and the observables at `app-state.swift:254-256`, the CLI fields at `app/muesli-native/sources/muesli-cli/muesli-cli.swift:273,288,322-323,346-347`. The UI step built on that hook is present: `meeting-capture-mode-control.swift:182` with its static copy helpers, the Today band at `meetings-today-overview.swift:590`, Command-K and Command-L at `meeting-detail-chrome.swift:36,199-200`, the live header summary at `meeting-detail-view.swift:2402,2432`, the settings definition at `muesli-settings-definitions.swift:699`, the catalog at `app/feature-catalog/meeting-recording/capture-mode.md`, the playbook MUE-221 at `app/manual-testing-playbook/meeting-recording/capture-mode.md` and the changelog lines in `app/changelog/v0.1.0.0.md:429` and `app/changelog/v0.1.1.0.md:278`. The suites at `app/muesli-native/tests/muesli-tests/meeting-capture-mode-tests.swift` (26 tests, three suites at `:10,79,221`) and `meeting-capture-mode-control-tests.swift` (13 tests at `:15`) are all four listed at `scripts/fork.sh:142-145`.

Operator items left unticked:

1. Run `swift build`, both `gate.sh` runs and `bash scripts/fork.sh build` at current HEAD to prove SC5 here, the recorded evidence came from the clone, not this checkout, and this docs-only lane ran no build or gate.
2. Manual in-app and VoiceOver checks of the control on the installed app, the checklist UI lines were proven by fixture screenshots only (`checklist.md` UI section checked from the hand-back record, not a live pass).
3. Landing per goal D2: prove the push of the original commits to the public repo and the mirror, and the hidden install.
4. Record or run the closing `/local-skilled-alignment` report-only run required by `goal.md`, no report path or P0/P1 outcome is recorded in the packet and whether it happened is UNKNOWN.
5. The manual checks stay unticked in `scratch/user-check.txt`.
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## 2. WHAT WAS BUILT

**The model (`sources/muesli-core/meeting-capture-mode.swift`)**

`MeetingCaptureMode` (`call`, `inPerson`) with its label, `usesSystemAudio`, the link rule
(`defaultForEvent(hasMeetingLink:)`) and `manualStart`. `MeetingCaptureModeDefault` (`automatic`,
`call`, `inPerson`) resolves a meeting that carries no choice of its own.
`MeetingCaptureModeSegment` and `MeetingCaptureModeTrace` record what the meeting recorded and
when, including `meetingTime(forSystemTrack:)`, which puts the system audio file's own clock back
onto the meeting clock.

**The store (`dictation-store.swift`, `storage-models.swift`)**

Two additive columns, `capture_mode` and `capture_mode_segments`, written by
`createLiveMeeting(captureMode:)`, `insertMeeting(captureMode:)`,
`updateMeetingCaptureTrace(id:captureMode:captureModeSegments:)` and
`completeLiveMeeting(captureModeSegments:)`. `MeetingRecord` exposes `captureMode` and
`captureModeSegments`, and `capture_mode` is read through `MeetingCaptureMode.stored(_:)`, so an
older row reads as "unknown" and not as a wrong mode.

**The setting (`models.swift`, `muesli-settings-definitions.swift`)**

`AppConfig.meetingCaptureModeDefault`, decoded with a fallback like its neighbours and defined once
as `menu("meeting_capture_mode", "Default capture mode", ...)` beside the join action menu.

**The capture (`meeting-capture-lifecycle.swift`, `meeting-session.swift`,
`meeting-chunk-timing-tracker.swift`)**

The lifecycle takes `includeSystemAudio:` and never starts the tap for an in-person meeting. It
adds `setSystemAudioActive(_:) async -> Bool`, which pauses or resumes the tap through the same
operation chain as the start and the stop, and starts it for a meeting that began in person. The
session takes its mode at init, keeps the trace, and exposes `captureMode`, `captureModeTrace` and
`setCaptureMode(_:) async -> Bool`. `MeetingChunkTimingTracker.skip(seconds:)` advances the system
chunk clock over an in-person stretch, and the system diarization is mapped back through the trace,
so a speaker label never lands on the wrong minute.

**The controller and the hook (`meeting-capture-mode-choices.swift`, `muesli-controller.swift`,
`app-state.swift`, `speaker-resume-labels.swift`)**

`MeetingCaptureModeChoices` holds the per-event choice until its recording starts. The controller
resolves the mode at the single start path, persists the trace on every accepted switch and at the
stop, resumes a finished meeting in its stored mode, and exposes
`captureMode(forEventID:hasMeetingLink:)`, `setCaptureMode(_:forEventID:)` and
`setActiveMeetingCaptureMode(_:)`. `AppState` mirrors `eventCaptureModes` and
`activeMeetingCaptureMode`.

**The CLI (`muesli-cli.swift`)**

`MeetingListRow` carries `captureMode`; `MeetingDetailPayload` carries `captureMode` and
`captureModeSegments`.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## 3. HOW IT WAS DELIVERED

| Change | Where |
|--------|-------|
| Mode, default, segment, trace | `muesli-core/meeting-capture-mode.swift` |
| Columns, writes, record fields | `muesli-core/dictation-store.swift`, `storage-models.swift` |
| Setting and its definition | `muesli-native-app/models.swift`, `muesli-settings-definitions.swift` |
| Tap gate, switch, clock skip | `meeting-capture-lifecycle.swift`, `meeting-session.swift`, `meeting-chunk-timing-tracker.swift` |
| Per-event memory | `meeting-capture-mode-choices.swift` |
| Resolution, hook, persistence | `muesli-controller.swift`, `app-state.swift`, `speaker-resume-labels.swift` |
| CLI fields | `muesli-cli/muesli-cli.swift` |
| Tests and gate filter | `tests/muesli-tests/meeting-capture-mode-tests.swift`, `scripts/fork.sh` |
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:verification -->
## 4. VERIFICATION

| Check | Command | Result |
|-------|---------|--------|
| SwiftPM build | `cd muesli-app/native/muesli-native && nice -n 10 swift build` | `exit=0` in `~/muesli-recovery/cm-work/build1.log` |
| Gate 1 | `gate.sh ~/muesli-recovery/cm ~/muesli-recovery/cm-work/gate1.log ~/Library/Caches/muesli-fork-recovery-cm` | `gate exit=0 seconds=364`, `Test run with 2287 tests in 209 suites passed` |
| Gate 2 | the same into `gate2.log` | `gate exit=0 seconds=79`, `Test run with 2287 tests in 209 suites passed` |
| Release build | `MUESLI_FORK_CACHE=~/Library/Caches/muesli-fork-recovery-cm bash scripts/fork.sh build` | `exit=0` and its ok line: `signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` |
| Focused run | `swift test --filter MeetingCaptureMode` | `Test run with 25 tests in 3 suites passed` |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:tests -->
## 5. TESTS

- `MeetingCaptureModeTests` (7 tests): the link rule, both override directions, the tap rule, the stored round-trip, the manual start.
- `MeetingCaptureModeTraceTests` (13 tests): mode in force, both halves kept in order, idempotent start and finish, same-mode and before-start refusals, a backwards clock, a tidy stored ledger, JSON round-trip, an unswitched mapping, a switched meeting and a late tap on the clock map.
- `MeetingCaptureModeChoicesTests` (5 tests): per-event memory, consume on start, clearing, resolution order, manual start.
<!-- /ANCHOR:tests -->

---

<!-- ANCHOR:decisions -->
## 6. DECISIONS

| Decision | Why |
|----------|-----|
| Pause the tap rather than stop it | A stop closes the WAV and a restart makes a second file the session never reads, and it costs a device rebuild. A pause keeps one file and one stop path, and loses no audio. |
| Advance the system chunk clock at the boundary | The tracker counts samples, so an in-person stretch would otherwise slide every later call segment back by its length. |
| Map system diarization through the ledger | The system file has no frames for the in-person stretch, so its own clock is not the meeting clock. |
| Keep the mode in `muesli-core` | The store and `muesli-cli` both read it; a mode that lived in the app target would force the CLI to duplicate the strings. |
| Keep the per-event choice in memory | The request says until the meeting starts, and the meeting row carries the mode from then on. A quit forgets the choice and the configured default applies. |
| Store the ledger only when the meeting switched | A single-mode meeting keeps null columns and the CLI shows the mode alone. |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:limitations -->
## 7. LIMITATIONS

- A meeting that starts in person has no call audio before a switch to live; the tap did not exist yet.
- A paused tap writes no frames, so the system file's clock is call-audio time and every consumer must map it; the two in this tree do.
- Pause is not a mode change and is not in the ledger.
- The UI control, the card and pill affordances and the settings row were built in the later UI step of this same packet on the hook in `plan.md` section 5 (`tasks.md` T030-T039, `checklist.md` UI section): `meeting-capture-mode-control.swift:182` draws the control, the Today band uses it at `meetings-today-overview.swift:590`, and the live header shows the ledger. The manual in-app and VoiceOver checks remain the operator's.
<!-- /ANCHOR:limitations -->
