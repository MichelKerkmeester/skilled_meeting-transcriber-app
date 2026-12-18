---
title: "Tasks: Phase 85: gate-test-diet"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "gate test diet tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 85: gate-test-diet

<!-- SPECKIT_LEVEL: 1 -->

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

`S` is `muesli-app/native/muesli-native/sources/muesli-native-app/`. `C` is `muesli-app/native/muesli-native/sources/muesli-cli/`. `T` is `muesli-app/native/muesli-native/tests/muesli-tests/`. `R` is `specs/system/010-app-fork-improvements/085-gate-test-diet/scratch/report.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `C/`, `T/`, `scripts/fork.sh`, `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`). Verify: each file and line resolves in this tree and `awk` counts 213 filters in `scripts/fork.sh`. Evidence: `scratch/worker-report.md` T001 verified all 16 target files with `rg`, recorded the drifted line offsets and counted 213 `TEST_FILTERS` entries with `awk`.
- [ ] T002 Record the baseline test count and the cache path each source tree uses. Verify: the first gate log prints the baseline count, and a base run and a head run name different cache paths or the shared path is recorded as a refuted inference. Left open: the baseline 2321 tests in 213 suites is recorded in `implementation-summary.md` from the report and the previous landing, but the first gate log prints 2320 after the change, and `scratch/` keeps no base-versus-head cache path logs.
- [x] T003 Confirm the operator decision and worker route. Verify: `spec.md` quotes the decision of 2026-12-16 and every implementation brief names a DeepSeek worker via cli-opencode on opencode-go per D10. Evidence: `spec.md` section 2 quotes "All proposals 1 to 8"; `scratch/worker-report.md` T003 records the DeepSeek V4.1 Flash worker route per D10.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Proposal 1: raise the test timeout in `T/meeting-hook-runner-tests.swift` from 5 s to 60 s at lines 57, 109, 136, 162, 213, 260, 305 and 421. Keep the 1 s value at lines 83, 343 and 387 for the timeout tests. Verify: `rg -n 'meetingHookTimeoutSeconds = 5' T/meeting-hook-runner-tests.swift` prints nothing and `swift test --filter MeetingHookRunnerTests` passes. Evidence: `scratch/worker-report.md` T004, the grep returns no matches, and `scratch/focused.log` shows the MeetingHookRunner suite passed in the 91-test focused run.
- [x] T005 Proposal 2: add the subscription seam to `S/dictionary-external-change-relay.swift` at lines 22-31. Rewrite `relayKeepsCommandLineWordsThroughAnAppSave` at `T/dictionary-external-change-tests.swift:74` to call the captured handler directly and assert synchronously. Add a `Poster` seam to `DictionaryWriteEnvironment.live` at `C/dictionary-command.swift:392` and the test `liveWriteEnvironmentPostsThroughThePosterSeam` through `RecordingPoster`. Delete `liveEnvironmentPostsTheRelayNotice` at `T/dictionary-cli-write-tests.swift:1406`. Keep `noticeIsPostedForImmediateDelivery` at `T/dictionary-external-change-tests.swift:157`. Add at most one opt-in live bus test behind `MUESLI_LIVE_IPC == "1"`. Verify: `rg -n 'liveEnvironmentPostsTheRelayNotice' T/dictionary-cli-write-tests.swift` prints nothing and `swift test --filter 'DictionaryExternalChangeTests|DictionaryCLIWriteTests'` passes. Evidence: `scratch/worker-report.md` T005 and `scratch/review.md` item 1; the grep returns no matches; `scratch/focused.log` shows Dictionary CLI write and Dictionary external change suites passed.
- [x] T006 Proposal 3: change the stdin writer in `S/meeting-hook-runner.swift` at lines 172-189 from `DispatchQueue.global(qos: .utility)` to normal priority, using `.userInitiated` or a dedicated `Thread`, and keep it asynchronous. Add a test in `T/meeting-hook-runner-tests.swift` that a stdin-reading hook gets the payload and a hook that never reads stdin does not block the caller. Verify: `rg -n 'qos: \.utility' S/meeting-hook-runner.swift` prints nothing and `swift test --filter MeetingHookRunnerTests` passes, including the new test. Evidence: `scratch/worker-report.md` T006; the grep returns no matches; `scratch/focused.log` shows the MeetingHookRunner suite passed including the new stdin test.
- [ ] T007 Proposal 4: in `scripts/fork.sh` at lines 48-52 give each source tree its own `CACHE` and `BUILD_SRC` so base and head keep separate caches. Keep `MUESLI_FORK_CACHE` as an override. Pass the same per-tree cache to `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` where needed. Verify: a base run and a head run log different cache paths, a second run in the same tree shows no cold rebuild, and `bash scripts/fork.sh build` ends with `ok`. Left open: `scratch/run.out` and `scratch/build.log` show `build ok` and `build exit=0`, and `scratch/review.md` item 4 confirms `bash -n` passes on both scripts and the cache formulas match, but `scratch/` has no base-versus-head cache path logs or warm second-run log; the recorded runs used explicit cache paths.
- [x] T008 Proposal 5: add a second serial `swift test --filter` run for the timing-sensitive suites in `scripts/fork.sh` and `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`, on the same `spm/test` scratch path after the main run with no rebuild. Re-check after T004, T005 and T009 land. Drop it if those fixes make it unnecessary and record why in `implementation-summary.md`. Verify: the gate log shows the main run and the second serial run, or `implementation-summary.md` states the reason the stopgap was dropped. Evidence: `implementation-summary.md` Key Decisions records the drop reason from `scratch/worker-report.md` T008 and `scratch/review.md` item 1; both gates passed on the first try (`scratch/run.out`).
- [x] T009 Proposal 6: inject the clock and timer into `S/streaming-vad-controller.swift` at lines 83-191 and 253-269, following the pattern at `T/computer-use-settings-tests.swift:663`. Update `T/streaming-vad-controller-tests.swift` to fire the fake timer and step time explicitly, replacing the wall-clock windows and deadlines at lines 87, 120 and 156. Verify: `swift test --filter StreamingVadControllerTests` passes, `serializes streaming VAD processing to a single in-flight chunk` and `a speech end consumes the pending cut so a later speech is not cut at once` pass, and the suite time drops from about 15.0 s by about 14 s. Evidence: `scratch/worker-report.md` T009 and `scratch/review.md` items 1 and 3; `scratch/focused.log` shows suite StreamingVadController passed in 0.002 s and both named tests passed after 0.001 s each.
- [x] T010 Proposal 7: move `T/speaker-cross-process-tests.swift` at lines 92-160 onto `CapturingDistributedCenter` at line 225. Remove round counting, reposting and quiet drain from the gate tests. Keep at most one opt-in live test behind `MUESLI_LIVE_IPC == "1"`. Verify: `swift test --filter SpeakerCrossProcessTests` passes, no system bus notice is posted in the gate, and `rg -n 'postUntilDelivered|drainQuietRounds|roundsPerPost' T/speaker-cross-process-tests.swift` finds only the guarded opt-in test or prints nothing. Evidence: `scratch/worker-report.md` T010 and `scratch/review.md` items 1 and 3; the grep returns no matches; `scratch/focused.log` shows Speaker cross process passed, and `scratch/gate1.log` shows the opt-in live test skipped.
- [x] T011 Proposal 8: remove the overengineered checks the report names. Replace `startBuildsTheRelay` at `T/dictionary-external-change-tests.swift:123` with the `makeDictionaryRelay` factory seam and recorded-call test `startupBuildsRelayThroughRecordedFactory`, or record the accepted tripwire. Replace or delete the source-order check `sessionRetainsCleanedMicAndFlushesBeforeFinalization` at `T/meeting-recording-writer-tests.swift:107` after reading `recording mixes delayed cleaned mic and retains partial AEC frames across pause and stop` at line 130. Drop `resultLogs.count == 8` at `T/feedback-capture-transcript-tests.swift:785` and keep the `allSatisfy` guard. Fold the five `...Source()` helpers at `T/update-failure-guidance-tests.swift:258-320` into one `source(_ file:)` and keep only shipped-bug guards. Check each raw value literal at `T/models-tests.swift:3934-3937`, `T/dictionary-external-change-tests.swift:77` and `T/muesli-zoom-tests.swift:54` and keep every persisted or cross-process contract. Verify: `rg -n 'resultLogs.count == 8' T/feedback-capture-transcript-tests.swift` prints nothing, one `source(_ file:)` helper remains in `T/update-failure-guidance-tests.swift`, every named surviving test passes and the removed test count is recorded for the delta. Evidence: `scratch/worker-report.md` T011 and `scratch/review.md` item 1; this closing session's greps return no matches for `resultLogs.count == 8` and one `func source(` helper remains; `implementation-summary.md` records the raw value decisions and test delta; focused and both gate runs passed.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T012 Run the four flaky suites together. Verify: `swift test --filter 'DictionaryCLIWriteTests|DictionaryExternalChangeTests|MeetingHookRunnerTests|StreamingVadControllerTests'` passes. Evidence: `scratch/run-compile-fail.out` records the first compile failure at 21:36; `scratch/tree-equivalence.txt` records the message-only amendment; `scratch/run.out` records 21:41 focused rc=0, and `scratch/focused.log` shows 91 tests in 5 suites passed, including all four suites plus Speaker cross process.
- [x] T013 Build the app (`scripts/fork.sh build`). Verify: the last line reads `ok`. Evidence: `scratch/run.out` records 21:49 build ok; `scratch/build.log` ends with the ok line and `build exit=0`.
- [x] T014 Run the full gate twice at normal priority (`specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`). Verify: both logs end `gate exit=0` with no priority tweak, and `implementation-summary.md` states the test count delta against the baseline. Evidence: `scratch/gate1.log` and `scratch/gate2.log` each show `Test run with 2320 tests in 213 suites passed` and `gate exit=0`; `scratch/run.out` records first-try passes at load=10.72 and load=7.08; `implementation-summary.md` states the delta.
- [ ] T015 Install hidden after the no-recording check, because proposal 3 changes the app. Verify: the no-recording check passes first, the install prints the dated backup and undo line, and the installed app check passes. Operator item: `scratch/install.log` records backups stamped `2026-12-16-2215`, the undo line, `codesign-ok`, `binary-matches-stage` and a `muesli-cli info` answer, but the separate no-recording check output is not present in this checkout (scratch is git-ignored and absent), so the human install step stays unticked and is listed in `implementation-summary.md`.
- [x] T016 Record the result in `implementation-summary.md`, including the test count delta, the proposal 5 keep or drop decision, each raw value decision and the per-tree cache evidence. Run `validate.sh --strict` on `085-gate-test-diet`. Verify: `validate.sh --strict` prints `RESULT: PASSED`. Evidence: on 2026-12-18 in the recC lane the generated `graph-metadata.json` and `description.json` were regenerated from the current packet docs with the graph migration tool and `validate.sh --strict` printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`. The earlier FAILED was stale generated metadata only, and the per-tree cache evidence gap stays recorded in the summary.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` Left open: T002 and T007 stay open for the missing historical baseline-versus-head cache-path logs, and T015 stays open as an operator item for the unkept install check output.
- [x] No `[B]` blocked tasks remaining Evidence: no task in this file carries `[B]`.
- [ ] Manual verification passed Left open: no manual verification step is defined for this packet, all proof is the automated focused, build, gate and install logs, and the operator items are listed in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
