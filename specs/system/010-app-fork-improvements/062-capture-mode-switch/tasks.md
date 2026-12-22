---
title: "Tasks: Phase 62: capture-mode-switch"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "capture mode switch tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 62: capture-mode-switch

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`C` is the clone `~/transcriber-recovery/cm`. `W` is the work folder `~/transcriber-recovery/cm-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the review and the pipeline: the capture lifecycle, the session's start and stop, the chunk timing tracker and the Today band path. Verify: `research.md` names each file with a line.
- [x] T002 Record the behaviour before the change. Verify: the measured-behavior block in `spec.md` reproduces with `grep`.
- [x] T003 Note the clock hazard: a paused tap does not advance `MeetingChunkTimingTracker`. Verify: `meeting-chunk-timing-tracker.swift` shows `append` only from samples.
- [x] T004 Add the three suite names to `TEST_FILTERS` (`scripts/fork.sh`). Verify: `grep -c MeetingCaptureMode scripts/fork.sh` prints `3`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 The mode, the configured default, the segment and the trace (`transcriber-core/meeting-capture-mode.swift`).
- [x] T011 `capture_mode` and `capture_mode_segments`, the create, complete and live-update methods, the record fields (`transcriber-core/dictation-store.swift`, `storage-models.swift`).
- [x] T012 The setting and its menu definition (`models.swift`, `settings-definitions.swift`).
- [x] T013 `includeSystemAudio:` and `setSystemAudioActive(_:)`, and the `skip(seconds:)` clock advance (`meeting-capture-lifecycle.swift`, `meeting-chunk-timing-tracker.swift`).
- [x] T014 `setCaptureMode(_:)`, the trace, the diarization map and the result fields (`meeting-session.swift`).
- [x] T015 The per-event memory (`meeting-capture-mode-choices.swift`).
- [x] T016 Resolution, the hook API and persistence (`controller.swift`, `app-state.swift`, `speaker-resume-labels.swift`).
- [x] T017 The mode and the ledger in the CLI payload (`transcriber-cli/cli.swift`).
- [x] T018 Three suites (`tests/transcriber-tests/meeting-capture-mode-tests.swift`).

UI step, built on the hook in `plan.md` section 5:

- [x] T030 The control, its copy and the live switch state: two icon segments (`person.2.wave.2`, `person.2`), Command-L, the pending and refused state (`meeting-capture-mode-control.swift`).
- [x] T031 Today band: upcoming and live cards end their time line with the mini control, the footer keeps its action and key cap (`meetings-today-overview.swift`, `meetings-view.swift`).
- [x] T032 Command K and Command-L: "Switch to In person" or "Switch to Live meeting" on a focused card and a live meeting, on the list and the meeting page (`meetings-view.swift`, `meetings-list-layout.swift`, `meeting-detail-chrome.swift`).
- [x] T033 Live meeting page: the control beside Stop, the mode on the recording tag, a refusal in the bar and an amber mark (`meeting-detail-view.swift`, `app-state.swift`, `controller.swift`).
- [x] T034 Floating and notch live transcript: the control beside Pause with matching AppKit hit zones; the pill itself has no meeting buttons, so its panel carries the control (`floating-meeting-transcript-panel.swift`, `floating-indicator-controller.swift`, `notch-indicator-controller.swift`).
- [x] T035 Meeting header: the stored mode and a one-switch ledger in the meta line, every stretch in its tooltip (`meeting-detail-view.swift`, `meeting-detail-chrome.swift`).
- [x] T036 Notification: a Record as section in the chevron menu, because the 344 by 60 card has no room beside its 144 point text column and split button (`meeting-notification-controller.swift`, `controller.swift`).
- [x] T037 Settings: Capture mode under Meetings, Recording, rendered from the existing definition; Shortcuts rows (`settings-view.swift`, `settings-section-list.swift`, `shortcuts-table-layout.swift`).
- [x] T038 Tests and gate filter: `MeetingCaptureModeControlTests` for the control state, the refused-switch readback, resolution, summary, key, actions, panel zones and notification menu (`meeting-capture-mode-control-tests.swift`, `scripts/fork.sh`).
- [x] T039 Docs: catalog entry, playbook MUE-271, Today and floating transcript entries, user guide, Shortcuts page and the pending app changelog.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 SwiftPM build of the package. Verify: `cd transcriber-app/native && nice -n 10 swift build` exits 0.
- [x] T021 Gate twice from this tree into `W/gate1.log` and `W/gate2.log`, with `~/Library/Caches/transcriber-fork-recovery-cm`. Verify: each log's last line reads `gate exit=0`.
- [x] T022 Release build. Verify: `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-cm bash scripts/fork.sh build` prints its ok line.
- [x] T023 Commit on branch `capture-mode`. Verify: `git -C ~/transcriber-recovery/cm log --oneline -1` names this change.
- [x] T040 Screenshots from the fixture harness only (`W/render.sh`, synthetic `CFFIXED_USER_HOME`). Verify: `W/rb-render-full.log` prints `wrote 149 pictures` and `render exit=0`; `W/rb-check_set.log` prints `pngs=149 linked=149` and `RESULT: PASS`.
- [x] T041 UI build, gates and release on the tree rebased onto main `1f54674`. Verify: `W/rb-build1.log` `exit=0`; `W/rb-gate1.log` and `W/rb-gate2.log` end `gate exit=0`; `W/rb-build-release.log` prints the ok line.
- [x] T042 Patch against main. Verify: `scratch/capture-mode.patch` passes `git apply --cached --check` on a temporary index of main and the applied tree equals the clone's `e2f116d`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:summary -->
## Verification Summary

Every gate line, with the command that produced it. Rows are filled from the logs in
`~/transcriber-recovery/cm-work`, never from memory.

| Gate | Command | Expected |
|------|---------|----------|
| Build | `cd transcriber-app/native && nice -n 10 swift build` | exit 0 |
| Gate 1 | `gate.sh ~/transcriber-recovery/cm ~/transcriber-recovery/cm-work/gate1.log ~/Library/Caches/transcriber-fork-recovery-cm` | `gate exit=0` |
| Gate 2 | the same with `gate2.log` | `gate exit=0` |
| Release | `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-cm bash scripts/fork.sh build` | the ok line |

Observed: build `exit=0`; gate 1 `gate exit=0 seconds=364`, `Test run with 2287 tests in 209
suites passed`; gate 2 `gate exit=0 seconds=79`, the same counts; release build
`ok ... stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`.
The three capture-mode suites ran inside both gates alongside the rest of `TEST_FILTERS`.

UI step, after rebasing both commits onto main `1f54674` (engine `ffa0ac2`, UI `367c366`): build
`exit=0` (`rb-build1.log`); gate 1 `gate exit=0 seconds=77` and gate 2 `gate exit=0 seconds=47`,
both `Test run with 2316 tests in 212 suites passed`, with the four capture-mode suites in each;
release build `ok ... stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`
(`rb-build-release.log`); screenshots `wrote 149 pictures`, `check_set.py` `RESULT: PASS`. Before
the rebase, on `db2ba09`, gate 2 failed only in `Dictionary CLI write` and `Dictionary external
change`, which passed in their `--rerun` logs (`ui-gate2-flakes*.log`).
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] The mode is stored on the meeting row and readable through `transcriber-cli meetings`.
- [x] In person opens no system tap and records the mic alone.
- [x] A live switch keeps both halves and records the boundary.
- [x] The default rule, the per-event memory and the switch state machine have tests.
- [x] The hook for the design step is written in `plan.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- `research.md`: the pipeline facts with lines, and the exact limits of a mid-recording switch.
- `plan.md` section 5: the UI hook for the designer.
- `acceptance-criteria.md`: the closure gate.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

Evidence is a command whose output was read, not a claim. Every row below names the log or the
command that produced it.
<!-- /ANCHOR:protocol -->

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] The tree was clean at `db2ba09` and on branch `capture-mode`.
- [x] No meeting content, email address or colleague name appears in any changed file.
<!-- /ANCHOR:pre-impl -->

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] New types are `Sendable` and live where their consumers can read them.
- [x] Store writes go through `GlobalSearchIndex.stepSourceWrite`.
- [x] Comments carry the reason, not a packet id.
<!-- /ANCHOR:code-quality -->

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] `MeetingCaptureModeTests`, `MeetingCaptureModeTraceTests`, `MeetingCaptureModeChoicesTests` pass in the gate.
- [x] The two clock tests pin the switched-meeting and late-tap arithmetic.
<!-- /ANCHOR:testing -->

<!-- ANCHOR:security -->
## Security

- [x] In person opens no system audio tap.
- [x] The mode is device-local and adds nothing to the sync payload.
<!-- /ANCHOR:security -->

<!-- ANCHOR:docs -->
## Documentation

- [x] `research.md` holds the findings and the limits.
- [x] `plan.md` holds the hook the design step builds on.
<!-- /ANCHOR:docs -->

<!-- ANCHOR:file-org -->
## File Organization

- [x] One new `transcriber-core` file, one new app file, one new test file; every other edit is in an existing file.
<!-- /ANCHOR:file-org -->
