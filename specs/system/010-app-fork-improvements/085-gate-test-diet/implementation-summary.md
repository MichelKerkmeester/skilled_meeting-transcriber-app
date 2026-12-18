---
title: "Implementation Summary"
description: "The fork gate's four flaky tests get deterministic seams, real wall-clock waits and system bus posts leave the test suites, overengineered checks are removed with named surviving coverage, each source tree gets its own build cache and the hook stdin writer runs at normal priority. Both full gates passed on the first try with 2320 tests in 213 suites. Closed on 2026-12-18 in the recC lane with regenerated metadata and strict validation passing."
trigger_phrases:
  - "gate test diet implementation summary"
  - "phase 85 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/085-gate-test-diet"
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator checks the two-tree cache logs and a fresh gate at HEAD"
    blockers:
      - "T002 and T007 lack historical baseline-versus-head cache path logs"
      - "T015 install check output is not kept, so the human install stays unticked"
      - "Fresh gate and build at current HEAD are operator items"
    key_files:
      - "scratch/worker-report.md"
      - "scratch/review.md"
      - "scratch/report.md"
      - "scratch/alignment-report.md"
      - "scratch/run.out"
      - "scratch/focused.log"
      - "scratch/build.log"
      - "scratch/gate1.log"
      - "scratch/gate2.log"
      - "scratch/install.log"
      - "scratch/tree-equivalence.txt"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q085-closing-records-2026-12-16"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 085-gate-test-diet |
| **Status** | Closed on 2026-12-18 in the recC lane. Manual checks in the running app and the cache-path evidence gaps are recorded as operator items |
| **Completed** | 2026-12-16 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

### Closure in the recC lane (2026-12-18)

All eight proposals are at HEAD under `app/`: the non-timeout hook test configs use 60 s at `app/muesli-native/tests/muesli-tests/meeting-hook-runner-tests.swift` with `meetingHookTimeoutSeconds = 5` gone. The dictionary relay seam sits in `app/muesli-native/sources/muesli-native-app/dictionary-external-change-relay.swift` with the `Poster` seam at `app/muesli-native/sources/muesli-cli/dictionary-command.swift:396-397`. The stdin writer in `app/muesli-native/sources/muesli-native-app/meeting-hook-runner.swift:176` uses `.userInitiated`, with the new test at `meeting-hook-runner-tests.swift:371`. The per-tree cache sits at `scripts/fork.sh:44-46` with the same default in `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh:26-37`. The injected VAD clock and timer sit at `app/muesli-native/sources/muesli-native-app/streaming-vad-controller.swift:12,22,109,141,151-152` and the speaker tests use `CapturingDistributedCenter` at `app/muesli-native/tests/muesli-tests/speaker-cross-process-tests.swift:113`. The count check at `app/muesli-native/tests/muesli-tests/feedback-capture-transcript-tests.swift:783-787` is now a non-empty `allSatisfy` guard, and `app/muesli-native/tests/muesli-tests/update-failure-guidance-tests.swift:317` holds the single `source(_ file:)` helper. The generated graph metadata and description were regenerated from the current packet docs on 2026-12-18 and `validate.sh --strict` printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`. The records now agree: T016 is ticked with the passing validator evidence, T015 is unticked as an operator item, and the baseline count is reconciled as 2321 before the change to 2320 after it, a net minus one from two tests added and three deleted.

Operator items left unticked:

1. T015: the hidden install of 2026-12-16-2215 is recorded in `scratch/install.log`, but the separate no-recording check output is not kept in this checkout (scratch is git-ignored and absent), so the human install step stays unticked and its record is the operator's.
2. T002 and T007 evidence: the historical baseline-versus-head cache path logs and warm second-run log were never kept. The code formula is verified at `scripts/fork.sh:44-46` and `gate.sh:26-37` with the `MUESLI_FORK_CACHE` override, and a fresh two-tree cache check remains the operator's evidence item.
3. Run the full gate twice and `bash scripts/fork.sh build` at current HEAD. The recorded results are historical at head `57b00d0`, and this docs-only lane ran no build or gate.
4. No manual app check is defined for this packet, and the level 1 packet has no `checklist.md` or `acceptance-criteria.md`.

---

<!-- ANCHOR:what-built -->
## What Was Built

All eight proposals of `scratch/report.md` were implemented except proposal 5, which was dropped with the reason recorded below. The work landed in two commits on fork `origin/main`: `28f1723 test(muesli): make the gate flaky tests deterministic` (16 files, 711 insertions and 610 deletions) and `3672ef0 fix(muesli): mark the deliverOnMain work closure escaping` (2 lines in `streaming-vad-controller.swift`). The first focused run failed to compile at 21:36 (`scratch/run-compile-fail.out`), and the compile fix in `3672ef0` cleared it. The logs ran at `head=57b00d0`; `scratch/tree-equivalence.txt` records that `57b00d0` was amended to `3672ef0` for the message only and that tree `f15ef2352f80ae59b5a66c814f5b29a6ba5d123f` is identical.

### Proposals 1 to 8

- **Proposal 1**: every non-timeout `meetingHookTimeoutSeconds` in `meeting-hook-runner-tests.swift` rose from 5 s to 60 s. The timeout tests keep 1 s. `rg -n 'meetingHookTimeoutSeconds = 5'` prints nothing.
- **Proposal 2**: `dictionary-external-change-relay.swift` gained a subscription seam and `dictionary-command.swift` gained `live(through:)` with a `Poster` seam. The bus-dependent dictionary relay tests call the captured handler synchronously, `liveWriteEnvironmentPostsThroughThePosterSeam` pins the live notice through `RecordingPoster`, `noticeIsPostedForImmediateDelivery` keeps the notice name and `deliverImmediately: true`, and `liveEnvironmentPostsTheRelayNotice` is deleted. No dictionary notice is posted on the system bus in the gate.
- **Proposal 3**: `meeting-hook-runner.swift` writes stdin on a `.userInitiated` queue, still asynchronous. The new test `stdinWriteDeliversPayloadWithoutBlockingTheCaller` covers a hook that reads the payload and a hook that never reads a 300,000-byte payload. `rg -n 'qos: \.utility'` prints nothing.
- **Proposal 4**: `scripts/fork.sh` gives each source tree its own cache at `${HOME}/Library/Caches/muesli-fork/<tree>`, where `<tree>` is the sanitized tree folder name plus the first 12 hex characters of the SHA-256 of the tree's absolute path. `MUESLI_FORK_CACHE` still replaces the whole path. `gate.sh` computes the same default and honours the same override. Review item 4 confirms `bash -n` passes on both scripts and the two formulas match.
- **Proposal 5**: dropped. The second serial `swift test` pass was not added to `fork.sh` or `gate.sh`. Proposals 1, 2, 6 and 7 remove the wall-clock windows, distributed-bus waits and timer sleeps that the stopgap covered; the main gate already runs every suite once, and a second launch would add about 15 s of duplicate coverage with no flaky suite left to isolate (`scratch/worker-report.md` T008, `scratch/review.md` item 1). Both final gate runs passed on the first try at load 10.72 and 7.08 (`scratch/run.out`), so the drop was not revisited.
- **Proposal 6**: `StreamingVadController` takes an injected `now`, `VadRotationTimer` and `deliverOnMain` executor, with production defaults unchanged (`Date.init`, `MainRunLoopVadRotationTimer()`, `DispatchQueue.main.async`). All 11 VAD tests use the fake clock, manual timer and inline delivery; `focused.log` shows the suite passed in 0.002 s and both named flaky tests passed after 0.001 s each.
- **Proposal 7**: the speaker cross-process gate tests use `CapturingDistributedCenter` and assert synchronously; round counting, reposting and quiet drain are gone. `childProcessWriteAnnouncesTheChange` is the single opt-in live test, gated by `MUESLI_LIVE_IPC == "1"`, and the gate logs show it skipped.
- **Proposal 8**: deleted `startBuildsTheRelay` and `sessionRetainsCleanedMicAndFlushesBeforeFinalization`, dropped `resultLogs.count == 8` in favour of a non-empty `allSatisfy` guard, folded six source-reading helpers into one `source(_ file:)` helper (one match remains in `update-failure-guidance-tests.swift`), and removed raw value checks that are not contracts. Surviving coverage is named in `spec.md` section 4 and `scratch/worker-report.md` T011.

### Test count delta

Baseline before the change: 2321 tests in 213 suites at the previous landings (`scratch/report.md` at HEAD 5056175 and the 076 gate logs). After the change: 2320 tests in 213 suites in both gate runs (`scratch/gate1.log`, `scratch/gate2.log`). The net change is minus one test, accounted for exactly from `git show 28f1723` and `scratch/worker-report.md` T016:

- Added (2): `liveWriteEnvironmentPostsThroughThePosterSeam` in `dictionary-external-change-tests.swift` and `stdinWriteDeliversPayloadWithoutBlockingTheCaller` in `meeting-hook-runner-tests.swift`.
- Deleted (3): `liveEnvironmentPostsTheRelayNotice` in `dictionary-cli-write-tests.swift`, `startBuildsTheRelay` in `dictionary-external-change-tests.swift` and `sessionRetainsCleanedMicAndFlushesBeforeFinalization` in `meeting-recording-writer-tests.swift`.
- Plus 2 minus 3 equals minus 1. `DictationStateTests.rawValues`, deleted from `models-tests.swift`, is outside the gate because `ModelsTests` is not in `TEST_FILTERS` (`scripts/fork.sh` grep and `muesli-app/fork/README.md`), and the speaker live test was gated, not deleted.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `muesli-app/native/muesli-native/sources/muesli-native-app/dictionary-external-change-relay.swift` | Modified | Relay subscription seam |
| `muesli-app/native/muesli-native/sources/muesli-cli/dictionary-command.swift` | Modified | `live(through:)` Poster seam |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-hook-runner.swift` | Modified | Stdin write at `.userInitiated`, still asynchronous |
| `muesli-app/native/muesli-native/sources/muesli-native-app/streaming-vad-controller.swift` | Modified | Injected clock, timer and main executor; escape fix in `3672ef0` |
| `muesli-app/native/muesli-native/tests/muesli-tests/dictionary-cli-write-tests.swift` | Modified | Deleted `liveEnvironmentPostsTheRelayNotice` |
| `muesli-app/native/muesli-native/tests/muesli-tests/dictionary-external-change-tests.swift` | Modified | Synchronous relay tests, Poster seam test, deleted startup tripwire |
| `muesli-app/native/muesli-native/tests/muesli-tests/feedback-capture-transcript-tests.swift` | Modified | Dropped count check, non-empty `allSatisfy` guard |
| `muesli-app/native/muesli-native/tests/muesli-tests/meeting-hook-runner-tests.swift` | Modified | 60 s non-timeout configs, new stdin priority test |
| `muesli-app/native/muesli-native/tests/muesli-tests/meeting-recording-writer-tests.swift` | Modified | Deleted source-order check |
| `muesli-app/native/muesli-native/tests/muesli-tests/models-tests.swift` | Modified | Deleted `DictationStateTests` |
| `muesli-app/native/muesli-native/tests/muesli-tests/muesli-zoom-tests.swift` | Modified | Kept persisted key, removed in-process notification name |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-cross-process-tests.swift` | Modified | Capturing center and single opt-in live test |
| `muesli-app/native/muesli-native/tests/muesli-tests/streaming-vad-controller-tests.swift` | Modified | Fake clock and manual timer |
| `muesli-app/native/muesli-native/tests/muesli-tests/update-failure-guidance-tests.swift` | Modified | One `source(_ file:)` helper |
| `scripts/fork.sh` | Modified | Per-tree cache with `MUESLI_FORK_CACHE` override |
| `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` | Modified | Same per-tree cache default and override |
| `muesli-app/fork/README.md` | Modified | Review P2 item 2: per-tree cache default and override in build docs, inline gate command and table |
| `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/node-check.sh` | Modified | Review P2 item 2: `MAIN_STAGE_BIN` follows the same per-tree cache rule and override |
| `specs/system/010-app-fork-improvements/085-gate-test-diet/` | Modified | Closing records, task boxes and spec status |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

A DeepSeek worker implemented the changes per D10 and reported in `scratch/worker-report.md` (`2b621e3` in its clone; landed as `28f1723`). The orchestrator ran the focused suites, build, gates and hidden install. The first focused run failed compile in `scratch/run-compile-fail.out`; the compile fix is `3672ef0`. The second focused run at 21:41 passed 91 tests in 5 suites (`scratch/run.out`, `scratch/focused.log`). The build at 21:49 printed its ok line and `build exit=0` (`scratch/run.out`, `scratch/build.log`). Gate 1 and gate 2 both passed on the first try with 2320 tests in 213 suites, load 10.72 and 7.08 (`scratch/run.out`, `scratch/gate1.log`, `scratch/gate2.log`). The hidden install ran after the no-recording check per the dispatch record and `scratch/install.log` records the dated backups `2026-12-16-2215`, the undo line, `codesign-ok`, `binary-matches-stage` and a `muesli-cli info` answer.

The review in `scratch/review.md` returned LAND with P0 none and P1 none. Its three P2 items were handled as recorded under Key Decisions. The closing alignment report `scratch/alignment-report.md` covers `3672ef0` against `943ee16` and reports P0 0, P1 0 and one P2: `S13-env-tokens` failed with exit 2 because `.env.example` does not exist.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Drop proposal 5 (second serial test run) | Proposals 1, 2, 6 and 7 remove the wall-clock, bus and timer waits it covered; a second run would add about 15 s with no flaky suite left to isolate, and both final gates passed on the first try (`scratch/worker-report.md` T008, `scratch/review.md`) |
| Accept the `startBuildsTheRelay` tripwire | `start()` builds status bar, preferences and history windows, arms hotkeys and touches real support and audio state, so a unit test cannot observe it without a `makeDictionaryRelay` factory in `muesli-controller.swift`, which is not in Files to Change. Production wiring stays at `muesli-controller.swift:1371-1374` and is covered by review (`scratch/worker-report.md` T011, allowed by `spec.md` section 4) |
| Keep `DictionaryChanges.crossProcessDidChange.rawValue == "com.muesli.dictionaryChanged"` | Cross-process contract; moved under `noticeIsPostedForImmediateDelivery` |
| Keep `MuesliZoom.preferenceKey == "dashboard.zoom.v1"` | Persisted UserDefaults contract |
| Delete `MuesliZoom.didChangeNotification.rawValue == "MuesliZoomDidChange"` | In-process NotificationCenter name only, not persisted and not cross-process |
| Delete `DictationState` raw values with `DictationStateTests.rawValues` | Transient in-memory app state with no UserDefaults, disk, database or CLI encoding; the separate idle-state behavioral test in `qol-tests.swift` remains |
| Accept review P2 item 3 | The new hook test keeps a 1 s hook timeout, 5 s dispatch semaphore and 2 s PID file poll (`meeting-hook-runner-tests.swift:408,414,415`, helper at `:513-518`). It matches the existing timeout-test pattern and is not a regression, though not fully deterministic |
| Fix review P2 item 2 in this closing edit | `muesli-app/fork/README.md` now names the per-tree cache default and `MUESLI_FORK_CACHE` override, and `node-check.sh` computes `MAIN_STAGE_BIN` with the same rule; `bash -n` passes |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Baseline and counts | Baseline 2321 tests in 213 suites before the change. After: 2320 tests in 213 suites. Net minus one: two tests added and three deleted, plus the out-of-gate `DictationStateTests.rawValues` deletion |
| Landing | `28f1723` and `3672ef0` on fork `origin/main`; `scratch/tree-equivalence.txt` records `57b00d0` amended to `3672ef0` with identical tree `f15ef2352f80ae59b5a66c814f5b29a6ba5d123f` |
| Focused suites (`scratch/run.out`, `scratch/focused.log`) | First run failed compile at 21:36 (`scratch/run-compile-fail.out`). After `3672ef0`, focused run at 21:41 `rc=0`, 91 tests in 5 suites passed: Dictionary CLI write, Dictionary external change, StreamingVadController, MeetingHookRunner, Speaker cross process. VAD suite took 0.002 s and both named flakes passed after 0.001 s each |
| `fork.sh build` (`scratch/run.out`, `scratch/build.log`) | 21:49 ok line ending `Shortcuts metadata`, `build exit=0`, header `head=57b00d0` |
| Gate runs (`scratch/gate1.log`, `scratch/gate2.log`, `scratch/run.out`) | Both passed on the first try with 2320 tests in 213 suites, `gate exit=0 seconds=63` and `seconds=67`, load 10.72 and 7.08, no priority tweak recorded |
| Hidden install (`scratch/install.log`) | Backups stamped `2026-12-16-2215`, undo line printed, `codesign-ok`, `binary-matches-stage`, `muesli-cli info` returned the installed paths |
| Review (`scratch/review.md`) | LAND, P0 0, P1 0, three P2. Item 1 closing records written in this edit; item 2 cache docs and `node-check.sh` updated in this edit; item 3 accepted |
| Closing alignment (`scratch/alignment-report.md`) | Target `3672ef0`, base `943ee16`, findings P0 0, P1 0, P2 1 (`S13-env-tokens`, no `.env.example`), report-only run |
| Static greps and syntax (this closing edit) | `meetingHookTimeoutSeconds = 5`, `qos: .utility`, `liveEnvironmentPostsTheRelayNotice`, `resultLogs.count == 8` and the round-counting names return no matches; one `func source(` helper remains; `bash -n` passes on `node-check.sh` |
| `validate.sh --strict` on this packet | `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED` on 2026-12-18 after the recC lane regenerated `graph-metadata.json` and `description.json` from the current packet docs. The earlier `RESULT: FAILED` with Errors 2, Warnings 1 was stale generated metadata only: `SOURCE_FINGERPRINT_MISMATCH` and description drift from the doc edits |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:evidence -->
## Evidence Paths

- `scratch/report.md`: the investigation and baseline counts
- `scratch/worker-report.md`: per-task worker report, raw value decisions and test delta estimate
- `scratch/run-compile-fail.out`: first focused run compile failure at 21:36
- `scratch/tree-equivalence.txt`: `57b00d0` to `3672ef0` message-only amendment and identical tree
- `scratch/run.out`: focused, build and gate summary lines and load figures
- `scratch/focused.log`: focused run, 91 tests in 5 suites, VAD suite time and named flake timings
- `scratch/build.log`: build, ok line and `build exit=0`
- `scratch/gate1.log`: full gate run 1, 2320 tests in 213 suites, `gate exit=0`
- `scratch/gate2.log`: full gate run 2, 2320 tests in 213 suites, `gate exit=0`
- `scratch/review.md`: review verdict and three P2 items
- `scratch/install.log`: hidden install, backups, undo line, codesign, binary match, `muesli-cli info`
- `scratch/alignment-report.md`: closing alignment report on `3672ef0`
<!-- /ANCHOR:evidence -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Per-tree cache run logs are missing.** `fork.sh` and `gate.sh` carry the per-tree default and override, `bash -n` passes and review item 4 confirms the formulas match, and the build passed (`scratch/build.log`). But `scratch/` has no base-versus-head cache path logs and no warm second-run log, and the build and gate logs show explicit cache paths (`~/Library/Caches/muesli-fork` for the build, `muesli-fork-recovery-ct` for the gate runs). T002 and T007 stay open for that reason.
2. **The no-recording check is not logged in `scratch/`.** The dispatch record says the hidden install ran after the no-recording check, and `scratch/install.log` proves the install, backups, codesign, binary match and `muesli-cli info` answer. No separate no-recording check output is kept in `scratch/`, so T015 stays open.
3. **The first focused run failed compile.** `scratch/run-compile-fail.out` records the SwiftCompile escaping error. `3672ef0` fixed it and the later focused, build and gate runs passed at the amended tree recorded in `scratch/tree-equivalence.txt`.
4. **The new hook test keeps wall-clock deadlines.** At `meeting-hook-runner-tests.swift:408,414,415` it uses a 1 s hook timeout, 5 s semaphore and 2 s PID poll. Review P2 item 3 accepted this as matching the existing timeout-test pattern; it is not fully deterministic under heavy load.
5. **Closing alignment has one P2 tool failure.** `S13-env-tokens` fails with exit 2 because the fork has no `.env.example`. It is a tooling and docs gap, not a finding against this change.
6. **Packet validation is green after the recC closure.** On 2026-12-18 the generated graph metadata and description were regenerated from the current packet docs with the graph migration tool and `validate.sh --strict` printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`. The earlier `RESULT: FAILED` was stale generated metadata only. T016 is ticked with this evidence.
7. **Open boxes.** T002 and T007 stay open in `tasks.md` for the missing historical cache-path logs, and T015 stays open as an operator item for the unkept install check output. The level 1 packet has no `checklist.md` or `acceptance-criteria.md` file.
<!-- /ANCHOR:limitations -->

---
