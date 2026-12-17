---
title: "Feature Specification: Phase 85: gate-test-diet"
description: "The fork gate's four flaky tests get deterministic fixes, the VAD suite gets an injected clock and timer, the speaker suite gets the capturing notification fake, the overengineered checks go and the build cache is per source tree. It lands before q074 moves the test files."
trigger_phrases:
  - "gate test diet"
  - "phase 85 gate test diet"
  - "fork gate flake fix"
  - "gate test time"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 85: gate-test-diet

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, an operator decision from the gate investigation |
| **Status** | Implemented on 2026-12-16; closing records written; validate.sh --strict fails on stale generated metadata; T002, T007, T015 and T016 stay open |
| **Created** | 2026-12-16 |
| **Branch** | `main` of the fork, no feature branch |
| **Parent Spec** | ../spec.md |
| **Phase** | 85 of 85 |
| **Predecessor** | 084-sidebar-shortcut-renumber |
| **Successor** | None |
| **Handoff Criteria** | The four flaky suites pass, two full gate runs pass at normal priority, the test count delta is stated, `fork.sh build` prints `ok`, the hidden install passes after the no-recording check and this packet validates with `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 85** of the app fork improvements specification. It is an operator decision outside the Wednesday queue order. It lands before q074 (`074-flatten-app-layout`) moves the test files.

**Scope Boundary**: the fork gate's tests, the hook runner's stdin write priority, the dictionary relay seam, the VAD controller's injected clock and timer, the speaker cross-process test fake, `scripts/fork.sh` and the gate runner. It changes no meeting content, no database and no operator setting. The only app behavior change is the stdin write priority in proposal 3.

**Dependencies**:
- The investigation report at `scratch/report.md`
- The injected clock pattern at `tests/muesli-tests/computer-use-settings-tests.swift:663`
- The capturing notification fake at `tests/muesli-tests/speaker-cross-process-tests.swift:225`
- Landing before q074 moves the test files

**Deliverables**:
- Eight implemented proposals, one task each, with deterministic tests and named surviving coverage for every removed check
- Updated tests in the four flaky suites, the speaker cross-process suite and the affected guard suites
- Per-tree build cache in `scripts/fork.sh`, plus the gate split from proposal 5 if it is kept
- Two passing full gate runs at normal priority, `fork.sh build` ok and a hidden install after the no-recording check
- Evidence in `implementation-summary.md` with the test count delta and the proposal 5 decision
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Operator answer, 2026-12-16, to the question which gate fixes become this phase: "All proposals 1 to 8". The question set the order: the phase lands before q074 moves the test files.

The investigation report `scratch/report.md` records 46 failed runs out of 141 historic gate logs with a test-run line (33%). Four tests account for nearly every failed run: two dictionary tests with 39 and 38 failures, and two hook stdin tests with 27 and 27 failures. The VAD suite adds 8 logged failures and about 15 s of real waiting alone. Two builds of 135 s show that base and head trees shared one cache. The report also names source-text checks and count checks that fail on harmless refactors. The investigation ran on Opus medium by the operator's explicit request. That is an exception to D10 for the investigation only. All implementation goes to DeepSeek workers per D10 of `goal.md`.

### Purpose
The gate should fail only for real regressions. Each flake gets a deterministic fix. Real waiting and cold rebuilds go. Overengineered checks go while their real failure modes stay covered by named surviving tests.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Historic gate logs with a test-run line: 141. Failed runs: 46 (33%).
Failures per test, all logs:
  39  the live write environment posts the notice the app's relay listens for
      dictionary-cli-write-tests.swift:1406
  38  without the relay the app's next save drops a word ... and with it the word stays
      dictionary-external-change-tests.swift:74
  27  valid executable receives stdin payload
      meeting-hook-runner-tests.swift:41
  27  payload carries meeting details
      meeting-hook-runner-tests.swift:194
   4  serializes streaming VAD processing to a single in-flight chunk
      streaming-vad-controller-tests.swift:67
   4  a speech end consumes the pending cut so a later speech is not cut at once
      streaming-vad-controller-tests.swift:464
Quiet gate: 3.7 s build, 47.2 s test run, 60 s total.
Two cold builds of 135 s each on the base and head trees.
StreamingVadController suite: 15.0 s alone, almost all in five timer tests.
Baseline at HEAD 5056175: 213 filters, 2,321 tests in 213 suites.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. Hook stdin tests: raise `meetingHookTimeoutSeconds` from 5 s to 60 s in every `meeting-hook-runner-tests.swift` test that is not about the timeout. The timeout tests keep their 1 s value.
2. Dictionary relay: add a subscription seam so the test drives the relay handler directly and asserts synchronously. Let `DictionaryWriteEnvironment.live` take a `Poster` seam and pin the live notice through `RecordingPoster`. Delete `liveEnvironmentPostsTheRelayNotice` at `dictionary-cli-write-tests.swift:1406`. The seam test at `dictionary-external-change-tests.swift:157` already covers the notice name and the immediate delivery flag.
3. App: `meeting-hook-runner.swift:172-189` writes the script's stdin at normal priority instead of `.utility` and keeps the write asynchronous. Add a test.
4. `scripts/fork.sh`: one build cache per source tree so switching trees does not force a cold rebuild.
5. Timing-sensitive suites run in a second serial test run inside the gate as a stopgap until proposals 1, 2 and 6 prove out. Decide from the report whether it is still needed once 1, 2 and 6 land. If it is dropped, record why.
6. `StreamingVadController`: inject a fake clock and timer, following the pattern at `computer-use-settings-tests.swift:663`.
7. Speaker cross-process suite: move onto the existing `CapturingDistributedCenter` fake at `speaker-cross-process-tests.swift:225`, with at most one opt-in live test.
8. Remove the overengineered checks the report names: exact-source-text checks, the hard-coded eight log lines count at `feedback-capture-transcript-tests.swift:785` and the repost-and-count logic. Keep the checks the report says to keep on purpose.

### Out of Scope
- Parallel `--num-workers` process splitting. The report recommends against it before proposals 2.1 to 2.3 land.
- Filter splitting for speed and measuring the AIElementsSwift package time. Not in this phase.
- A full per-test redundancy pass over all 2,321 gate tests. The report did not assess it.
- The kept-on-purpose checks: `ui-polish-convention-tests.swift`, `muesli-neutral-accent-tests.swift`, `fork-query-plan-tests.swift`, and the exclusivity scan and UI-to-catalog completeness check at `computer-use-settings-tests.swift:902, 990`.
- Any change to the meeting library, its database or the operator's settings.

### Files to Change

Path note: `S` is `muesli-app/native/muesli-native/sources/muesli-native-app/`, `C` is `muesli-app/native/muesli-native/sources/muesli-cli/` and `T` is `muesli-app/native/muesli-native/tests/muesli-tests/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `T/meeting-hook-runner-tests.swift` | Modify | Proposal 1 raises the non-timeout test timeout from 5 s to 60 s at lines 57, 109, 136, 162, 213, 260, 305 and 421. Proposal 3 adds the stdin priority test |
| `S/dictionary-external-change-relay.swift` | Modify | Proposal 2 adds the subscription seam at lines 22-31 |
| `C/dictionary-command.swift` | Modify | Proposal 2 lets `DictionaryWriteEnvironment.live` take a `Poster` seam at line 392 |
| `T/dictionary-external-change-tests.swift` | Modify | Proposal 2 drives the relay handler directly and adds the `RecordingPoster` test. Proposal 8 replaces the exact-source-text check at line 123 |
| `T/dictionary-cli-write-tests.swift` | Modify | Proposal 2 deletes `liveEnvironmentPostsTheRelayNotice` at line 1406 |
| `S/meeting-hook-runner.swift` | Modify | Proposal 3 writes stdin at normal priority at lines 172-189 and stays asynchronous |
| `scripts/fork.sh` | Modify | Proposal 4 gives each source tree its own build cache at line 48. Proposal 5 adds the second serial run if kept |
| `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` | Modify | Proposal 5 adds the same second serial run, only if kept |
| `S/streaming-vad-controller.swift` | Modify | Proposal 6 injects the clock and timer at lines 83-191 and 253-269 |
| `T/streaming-vad-controller-tests.swift` | Modify | Proposal 6 steps the fake clock and timer instead of real-time windows |
| `T/speaker-cross-process-tests.swift` | Modify | Proposal 7 uses `CapturingDistributedCenter` and removes the repost-and-count machinery from gate tests |
| `T/meeting-recording-writer-tests.swift` | Modify | Proposal 8 replaces the source-order check at line 107 |
| `T/feedback-capture-transcript-tests.swift` | Modify | Proposal 8 drops `resultLogs.count == 8` at line 785 and keeps the `allSatisfy` guard |
| `T/update-failure-guidance-tests.swift` | Modify | Proposal 8 folds the five `...Source()` helpers at lines 258-320 into one `source(_ file:)` |
| `T/models-tests.swift`, `T/muesli-zoom-tests.swift` | Modify | Proposal 8 removes only raw value literal checks that are not persisted or cross-process contracts |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Proposal 1: raise the non-timeout hook test timeout from 5 s to 60 s. Timeout tests keep 1 s. | `rg -n 'meetingHookTimeoutSeconds = 5' T/meeting-hook-runner-tests.swift` prints nothing and `swift test --filter MeetingHookRunnerTests` passes |
| REQ-002 | Proposal 2: add the relay subscription seam, rewrite the relay save test to call the handler directly and delete `liveEnvironmentPostsTheRelayNotice`. Let `live` take a `Poster` seam and keep the notice name and flag contract. | The seam test and the `RecordingPoster` test pass. `rg -n 'liveEnvironmentPostsTheRelayNotice' T/dictionary-cli-write-tests.swift` prints nothing. No system bus notice is posted in the gate |
| REQ-003 | Proposal 3: the stdin writer runs at normal priority and stays asynchronous. Add a test that covers payload delivery and a hook that never reads stdin. | `rg -n 'qos: \\.utility' S/meeting-hook-runner.swift` prints nothing and `swift test --filter MeetingHookRunnerTests` passes, including the new test |
| REQ-004 | Proposal 4: one build cache per source tree in `scripts/fork.sh`, with `MUESLI_FORK_CACHE` still an override. | A base run and a head run use different cache paths, a second run in the same tree shows no cold rebuild, and `bash scripts/fork.sh build` prints `ok` |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-005 | Proposal 5: second serial test run for timing-sensitive suites as a stopgap. Re-check after proposals 1, 2 and 6 land and keep or drop it with the reason recorded. | The gate log shows the second serial run on the same scratch path with no rebuild, or `implementation-summary.md` records why the stopgap was dropped |
| REQ-006 | Proposal 6: inject the clock and timer into `StreamingVadController` and drive the tests with the fake. | `swift test --filter StreamingVadControllerTests` passes. The two named flaky tests pass. The suite drops about 14 s of real sleep |
| REQ-007 | Proposal 7: the speaker cross-process suite uses `CapturingDistributedCenter`. Remove the repost-and-count machinery from gate tests and keep at most one opt-in live test behind `MUESLI_LIVE_IPC == "1"`. | `swift test --filter SpeakerCrossProcessTests` passes with no system bus posts in the gate. `rg` finds the round counting and reposting gone from gate tests |
| REQ-008 | Proposal 8: remove the exact-source-text checks, the `resultLogs.count == 8` count and the repost-and-count logic. Keep shipped-bug guards and contract raw values. | The named surviving tests pass. `rg -n 'resultLogs.count == 8' T/feedback-capture-transcript-tests.swift` prints nothing. `update-failure-guidance-tests.swift` has one `source(_ file:)` helper and the shipped-bug checks stay |

### What Must Not Be Lost

| Removed or changed check | Real failure mode | Named surviving test |
|--------------------------|-------------------|----------------------|
| `liveEnvironmentPostsTheRelayNotice` at `T/dictionary-cli-write-tests.swift:1406` | The live write environment does not post the notice the app relay listens for, or posts it without immediate delivery | `noticeIsPostedForImmediateDelivery` at `T/dictionary-external-change-tests.swift:157` keeps the notice name and the `deliverImmediately: true` flag. New test `liveWriteEnvironmentPostsThroughThePosterSeam` through `RecordingPoster` keeps the link from `live.postNotice` to `DictionaryChanges.postAcrossProcesses` at `C/dictionary-command.swift:392` |
| `relayKeepsCommandLineWordsThroughAnAppSave` at `T/dictionary-external-change-tests.swift:74` | An app save overwrites a word the command line wrote | The same test name, rewritten to call the registered handler directly through the relay seam. It asserts synchronously with no deadline |
| `startBuildsTheRelay` at `T/dictionary-external-change-tests.swift:123` | App startup never builds the relay on the controller's own config file | New recorded-call test `startupBuildsRelayThroughRecordedFactory` on a `makeDictionaryRelay` factory called from `start()`, as the report proposes. If `start()` cannot be observed without building windows, record the accepted tripwire in `implementation-summary.md` instead of losing the guard silently |
| `sessionRetainsCleanedMicAndFlushesBeforeFinalization` at `T/meeting-recording-writer-tests.swift:107` | Raw mic reaches the recording, or pause and stop finalize before the cleaned stream flushes | New behavioral test on a fake writer, or the existing test right after it, `recording mixes delayed cleaned mic and retains partial AEC frames across pause and stop` at `T/meeting-recording-writer-tests.swift:130`, after it is read and confirmed to cover the order |
| `resultLogs.count == 8` at `T/feedback-capture-transcript-tests.swift:785` | Transcript text appears in result logs | The same test `transcriptionResultLogsDoNotIncludeText` keeps its `allSatisfy` guard |
| Five `...Source()` helpers at `T/update-failure-guidance-tests.swift:258-320` | A shipped update-failure bug returns | One `source(_ file:)` helper keeps the shipped-bug guard tests, among them `Sparkle focus handling activates without manually ordering app windows` and `Sparkle delegate cannot leave the About UI checking forever` |
| Raw value literals at `T/models-tests.swift:3934-3937`, `T/dictionary-external-change-tests.swift:77` and `T/muesli-zoom-tests.swift:54` | A persisted or cross-process raw value changes without notice | Keep every value that is a persisted or cross-process contract. The notice name at `T/dictionary-external-change-tests.swift:77` stays under `noticeIsPostedForImmediateDelivery`. Delete only values that are not contracts and record each decision in `implementation-summary.md` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Two full gate runs at normal priority end `gate exit=0`, and `implementation-summary.md` states the test count delta against the baseline.
- **SC-002**: The four flaky suites `DictionaryCLIWriteTests`, `DictionaryExternalChangeTests`, `MeetingHookRunnerTests` and `StreamingVadControllerTests` pass, and `bash scripts/fork.sh build` prints `ok`.
- **SC-003**: The hidden install passes after the no-recording check, because proposal 3 changes the app.
- **SC-004**: `validate.sh --strict` on `085-gate-test-diet` prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | q074 (`074-flatten-app-layout`) moves the test files | Edits to test paths conflict or go stale | Land 085 before q074, as the operator decided |
| Dependency | Report line numbers were read at HEAD 5056175 | A later edit shifts a line | Confirm each path and line with `rg` before the first edit |
| Risk | `.utility` starvation is inferred, not reproduced | Proposal 3 may not remove the real timeout cause | Proposal 1 raises the test timeout and stands on its own. Log `meeting-hook.log` in any failing run |
| Risk | The second serial run is a stopgap under machine load | It may not fix flakes caused by load | Re-check after proposals 1, 2 and 6 land and drop it with the reason recorded if it adds nothing |
| Risk | Removing source-text checks can lose a guard | A real wiring failure goes uncaught | Each row in What Must Not Be Lost names the surviving test or the recorded tripwire |
| Risk | The per-tree cache gain is inferred from two 135 s builds | The gain may not appear | Confirm which cache each run used before claiming the saved time |
| Risk | Proposal 3 changes app code | A bad stdin write could block the caller on a full pipe | Keep the write asynchronous and cover a hook that never reads stdin |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None. The operator decided on 2026-12-16 to implement all eight proposals as one phase before q074 moves the test files.
<!-- /ANCHOR:questions -->

---
