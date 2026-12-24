---
title: "Tasks: Phase 126: meeting-detection"
description: "Level 2 task list for the meeting detection fixes, with explicit verification tasks and the verification checklist."
trigger_phrases:
  - "meeting detection fix tasks"
  - "meeting detection implementation tasks"
  - "meeting detection verification checklist"
  - "meeting detection tasks"
importance_tier: "normal"
contextType: "general"
---
# Tasks: Phase 126: meeting-detection

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->

**Spec**: ./spec.md | **Plan**: ./plan.md | **Level**: 2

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

<!-- /ANCHOR:notation -->
---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Trace the live start path and the live end path in the app sources (`app/native/sources/native-app/`). Verify: the trace names `MeetingCandidateResolver.resolve`, `MeetingEndSignalReader.read` and `MeetingCallEndPolicy.decide` as the live paths and `meeting-detector.swift` as dead code in the app sources.
- [x] T002 Run the two read-only probes, CoreAudio process objects and the accessibility document probe (`~/transcriber-recovery/lanes/w126-run/detector-probe.swift`). Verify: the probe prints process flags and window counts and no URL, title or meeting content.
- [x] T003 Write the reader suite with six tests (`app/native/tests/transcriber-tests/meeting-end-signals-tests.swift`). Verify: `swift test --filter MeetingEndSignalReaderTests` runs 6 tests.
- [x] T004 Append the four room-gone tests (`app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift`). Verify: the suite lists the four new test names.
- [x] T005 Append the four browser duplex tests (`app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift`). Verify: the suite lists the four new test names.
- [x] T006 Register `MeetingEndSignalReaderTests` (`scripts/gate-config.sh`). Verify: `bash scripts/gate-config.sh` fails closed on no suite and the filter count includes the new suite.
- [x] T007 Run the full gate cold on the tests-only tree (`~/transcriber-recovery/lanes/w126-run/gate-failbefore2.log`). Verify: the log prints `Test run with 3897 tests` and exactly 20 issues, all inside the 8 target tests.

<!-- /ANCHOR:phase-1 -->
---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### End signal reader
- [x] T008 Remember source clients observed running input and read their disappearance as released (`app/native/sources/native-app/meeting-end-signals.swift`). Verify: `quitClientReadsReleased` and `quitBrowserClientReadsReleased` pass.
- [x] T009 Clear the remembered clients in `reset()` and keep never-observed clients reading unknown (`app/native/sources/native-app/meeting-end-signals.swift`). Verify: `neverRunningClientStaysUnknown` passes.
- [x] T010 Verify the reader suite (`app/native/tests/transcriber-tests/meeting-end-signals-tests.swift`). Verify: `swift test --filter MeetingEndSignalReaderTests` exits 0 with 6 tests passed.

### End policy room gone
- [x] T011 Add the room-gone end path in `decide` (`app/native/sources/native-app/meeting-call-end-policy.swift`). Verify: `roomGoneEndsBrowserCallWhileInputPersists` passes and names `input_running` in the ignored positives.
- [x] T012 Verify the policy suite (`app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift`). Verify: the four room-gone tests pass and `roomGoneWithinGraceKeepsCallAlive` and `assertionClearIsNotAnAlternativeEnd` still pass.

### Candidate resolver duplex
- [x] T013 Require `isRunningOutput` for URL-less browser candidates (`app/native/sources/native-app/meeting-candidate-resolver.swift`). Verify: `browserInputOnlyWithoutURLDoesNotResolve` passes.
- [x] T014 Make the sensor-fabricated liveness process duplex while an armed source is tracked (`app/native/sources/native-app/meeting-monitor.swift`). Verify: the monitor still compiles and the resolver suite passes.
- [x] T015 Update the five pinned resolver fixtures from input-only to duplex (`app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift`). Verify: the five renamed-behavior tests pass with duplex fixtures.
- [x] T016 Verify the resolver suite (`app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift`). Verify: `swift test --filter MeetingCandidateResolverTests` exits 0.

<!-- /ANCHOR:phase-2 -->
---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

### Build and gate
- [x] T017 Build through the repo entry point (`scripts/app.sh build`, log `~/transcriber-recovery/lanes/w126-run/build.log`). Verify: the log prints the `ok` line with signature, bundle id, no update feed, LocalVQE, maintenance settings, markers and Shortcuts metadata, and `build exit=0`.
- [x] T018 Run the full gate twice from the final tree (`~/transcriber-recovery/lanes/w126-run/gate-after1b.log`, `gate-after2.log`). Verify: both logs print `Test run with 3897 tests in 335 suites passed` and `gate exit=0`.
- [x] T019 Run the document and screenshot checkers (`scripts/checks/`, `app/scripts/check_set.py`). Verify: catalog `violations=0`, playbook `violations=0`, README images `RESULT: PASS`, screenshot set `RESULT: PASS`.

### Records
- [x] T020 Fill `acceptance-criteria.md` and `implementation-summary.md` with the verification evidence (this packet). Verify: every requirement row names its evidence and date.
- [x] T021 Validate the packet strict (`validate.sh <packet> --strict` from the Skilled checkout). Verify: the output prints `RESULT: PASSED` on the final docs (`~/transcriber-recovery/lanes/w126-run/validate-final.log`).
- [x] T022 Commit the changes on `w126` in small focused commits with the Spec trailer (this repo). Verify: `git log` shows the scoped subjects and the trailer, and nothing was pushed.
- [ ] T023 Write the lane summary (`~/transcriber-recovery/lanes/wave1221/w126-summary.md`). Verify: the last line is the LANE status line and the operator items are named. Open at packet close: the summary names the head sha, so it is written after this packet lands.

<!-- /ANCHOR:phase-3 -->
---

<!-- ANCHOR:phase-4 -->
## Phase 4: Review fix round

Two independent reviews of the first-round range (`~/transcriber-recovery/lanes/r126-summary.md`, `~/transcriber-recovery/lanes/w126-main-review.md`) found one P0, one P1 and three P2 findings. Each was verified in the code before any change.

- [x] T024 Fix the P0 quit-client release so it reaches the policy through the running attribution service (`app/native/sources/native-app/meeting-end-signals.swift`). Verify: `quitClientReachesPolicyThroughService` drives `AudioAttributionService`, the reader and the policy through the quit, the pruning refresh and the following polls and asserts stopNow past the grace.
- [x] T025 Fix the P2 transient miss so a vanished client reads released only when its process is really gone (`app/native/sources/native-app/meeting-end-signals.swift`, injectable liveness probe defaulting to `NSRunningApplication` and `kill(pid, 0)`). Verify: `transientObjectLossWithLiveProcessStaysUnknown` and `transientDropWithLiveProcessStaysUnknown` pass.
- [x] T026 Run the fail-before gate on the pre-review tree with the new integration suite (`~/transcriber-recovery/lanes/w126-run/gate-failbefore-round2.log`). Verify: the log prints `Test run with 3899 tests in 336 suites failed` with 8 issues, all inside the 2 new integration tests.
- [x] T027 Fix the P1 tab-blind room presence read (`app/native/sources/native-app/browser-meeting-activity-collector.swift`, async all-tab enumeration with unknown instead of gone when inconclusive). Verify: `backgroundMeetingTabKeepsCallAlive`, `roomGoneFromEveryTabEndsCallThroughReader`, `inconclusiveAllTabReadStaysUnknown`, `partialAllTabReadKeepsMatchAndStaysUnknownOtherwise` and `frontDocumentMatchSkipsAllTabRead` pass.
- [x] T028 Resolve the P2 duplex-gate finding with recorded evidence instead of a code change (spec.md section 3.7). Verify: the section names the Chromium audio service process evidence, the collector's input-only filter and the rejected aggregation, and Q1 to Q3 stay with the operator capture.
- [x] T029 Fix the P2 MUE-063 precondition so the new steps and pass criteria are reachable (`app/manual-testing-playbook/meeting-detection/detection-notification.md`). Verify: the precondition names Google Meet only and the failure triage names the browser or Slack of the failing step.
- [x] T030 Rebuild, run the full gate twice, re-run the checkers and strict validation, and rewrite the lane summary. Verify: `build-round2.log` prints the ok line and `build exit=0`, both gates print `Test run with 3904 tests in 336 suites passed` with equal counts and exit 0 (`gate-round2-after1.log`, `gate-round2-after2.log`), every checker is green, `validate.sh --strict` prints `RESULT: PASSED` (`validate-round2.log`), and the summary last line names the head sha.

<!-- /ANCHOR:phase-4 -->
---

<!-- ANCHOR:phase-5 -->
## Phase 5: Second review fix round (r126b)

The r126b review of the review-round range (`~/transcriber-recovery/lanes/r126b-summary.md`, range `eb114b06..28be8511`) found two P1 and four P2 findings. Each was verified in the code before any change.

- [x] T031 Fix the P1 closed-tab end blind when the ScriptingBridge probe is inconclusive (`app/native/sources/native-app/browser-meeting-activity-collector.swift`, accessibility tab-group walk first, positive-evidence completeness, ScriptingBridge fallback). Verify: `closedTabEndsCallWhenScriptingBridgeProbeDenied` and the collector composition tests in `BrowserMeetingActivityCollectorTests` pass, fail-before in `gate-round3-failbefore-ax.log` (6 issues).
- [x] T032 Fix the P2 nil windows read as complete-empty (`app/native/sources/native-app/browser-meeting-activity-collector.swift`, always `.inconclusive`). Verify: the `allTabProbeResult` parsing tests in `BrowserMeetingActivityCollectorTests` cover nil windows with and without a delegate error.
- [x] T033 Fix the P2 O(tabs) AppleEvents and the deadline that does not cancel (`app/native/sources/native-app/browser-meeting-activity-collector.swift`, shared cancel token checked between Apple Events, in-loop error checks, pure `allTabProbeResult` and `allTabURLsWithDeadline`). Verify: the `allTabURLsWithDeadline` tests in `BrowserMeetingActivityCollectorTests` cover deadline and cancel.
- [x] T034 Fix the P1 transient miss that permanently blinds tracking and the failed IsRunningInput read that reads as released (`app/native/sources/native-app/audio-process-attribution-collector.swift`, `app/native/sources/native-app/meeting-monitor.swift`, stale-process set outside the tracked set, throttled pid-scoped re-acquisition, failed input read drops the entry). Verify: `transientMissThenPruneThenRealEndFires` in `MeetingEndSignalReaderIntegrationTests` and `AudioProcessAttributionCollectorTests` pass, fail-before in `gate-round3-failbefore-reacquire.log` (7 issues).
- [x] T035 Fix the P2 async stale-evaluation race (`app/native/sources/native-app/meeting-end-signals.swift`, `app/native/sources/native-app/meeting-monitor.swift`, reader generation token, monitor rechecks after read and before every end decision). Verify: `readInterruptedByResetReturnsUnavailable` in `MeetingEndSignalReaderTests` passes, fail-before in `gate-round3-failbefore-generation.log` (2 issues).
- [x] T036 Replace the tests that mock away the production paths with pure parsing tests, deadline and cancel tests, injectable collector seams and composition tests (`app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift`, `app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift`). Verify: both suites are registered in `scripts/gate-config.sh` and pass in `gate-round3-narrow6.log` (77 tests in 5 suites).
- [x] T037 Rebuild, run the full gate twice, re-run the checkers and strict validation, and rewrite the lane summary. Verify: `build-round3.log` prints the ok line and `build exit=0`, both gates print `Test run with N tests in M suites passed` with equal counts at or above 3800 and exit 0 (`gate-round3-after1.log`, `gate-round3-after2.log`), every checker is green, `validate.sh --strict` prints `RESULT: PASSED` (`validate-round3.log`), and the summary last line is the LANE blocked line.

<!-- /ANCHOR:phase-5 -->
---

<!-- ANCHOR:phase-6 -->
## Phase 6: Fourth review round (r126c) and the operator decision

The r126c review of the third-round range (`~/transcriber-recovery/lanes/r126c-summary.md`, range `28be8511..ccb7a01b`) found two P1 and six P2 findings. The operator decision of 2026-12-21 (ADR-001) dropped the standalone room-gone end, which resolves the three accessibility tab walk findings by removal. Each kept-path fix was verified in the code before any change.

- [x] T038 Remove the standalone room-gone end, the accessibility tab walk, the all-tab ScriptingBridge enumeration and their probes and tests under ADR-001 (`app/native/sources/native-app/meeting-call-end-policy.swift`, `app/native/sources/native-app/browser-meeting-activity-collector.swift`, `app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift`, `app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift`). Verify: the policy file and the collector test file are byte-identical to the pre-lane tree `1cdab970`, the collector keeps only a comment change, and the kept suites pass in `gate-round4-targeted.log` (163 tests in 10 suites).
- [x] T039 Fix the P2 episode-gated re-acquisition so the episode gate applies to full discovery only and a transient miss at call end re-acquires independently of the mic evidence (`app/native/sources/native-app/meeting-monitor.swift`). Verify: `callEndWithoutMicEvidenceStillReacquires` in `MeetingEndSignalReaderIntegrationTests` passes and fails with the old gate reverted.
- [x] T040 Fix the P2 re-acquire enumeration cost with a bounded 30 second recovery window per stale entry (`app/native/sources/native-app/meeting-monitor.swift`, `StaleEntry` with `staleSince` and the `staleRecoveryWindow` init parameter). Verify: `staleEntryExpiresOutsideRecoveryWindow` passes and fails with the window removed.
- [x] T041 Fix the P2 pid-only keying with `ProcessIdentity`, which pairs the pid with the proc_pidinfo start time, and merge a re-acquired activity only on bundle and start time match (`app/native/sources/native-app/audio-process-attribution-collector.swift`, `app/native/sources/native-app/meeting-monitor.swift`, `app/native/sources/native-app/meeting-end-signals.swift`). Verify: `defaultLivenessTellsReusedPIDApart`, `processStartTimeReadSucceedsForLivePID`, `sameStartTimeComparison`, `rememberedClientHandsIdentityToLivenessProbe` and `reacquireRefusesMismatchedIdentity` pass, and the merge test fails with the merge guard reverted.
- [x] T042 Fix the P2 unsynchronized generation token by making `MeetingEndSignalReader` an actor (`app/native/sources/native-app/meeting-end-signals.swift`, `app/native/sources/native-app/meeting-monitor.swift`). Verify: `resetFromSeparateTaskInvalidatesInFlightRead` passes five consecutive runs and replaces the inline-reset test.
- [x] T043 Fix the P2 stubbed default paths with default-wiring tests that read the real collector seams (`app/native/tests/transcriber-tests/meeting-end-signals-tests.swift`, `app/native/tests/transcriber-tests/meeting-end-signals-integration-tests.swift`, `app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift`). Verify: `defaultRefreshWiringReadsUnreadableObjectAsUnknown`, `defaultCollectorDropsUnreadableObject`, `defaultPIDScopedEnumerationResolvesLivePID` and `defaultServiceWiringCompletesRealEnumeration` pass in `gate-round4-targeted.log`.
- [x] T044 Rebuild, run the full gate twice, re-run the checkers and strict validation, and rewrite the lane summary. Verify: `build-round4.log` prints the ok line and `build exit=0`, both gates print `Test run with 3930 tests in 338 suites passed` with equal counts at or above 3800 and exit 0 (`gate-round4-after1.log`, `gate-round4-after2.log`), every checker is green, `validate.sh --strict` prints `RESULT: PASSED` (`validate-round4.log`), and the summary last line is the LANE blocked line.

<!-- /ANCHOR:phase-6 -->
---

<!-- ANCHOR:phase-7 -->
## Phase 7: Fifth review round (r126d)

The r126d review of the fourth-round range (`~/transcriber-recovery/lanes/r126d-summary.md`, range `ccb7a01b..da4c52c6`) found one P1 and four P2 findings. All five held up in the code. Where a test named in Phase 6 was replaced, the name here is the current one.

- [x] T045 Fix the P1 tracked refresh that prompt suppression stopped for the whole recording (`app/native/sources/native-app/meeting-signal-refresh-policy.swift`). Verify: `suppressionGatesDiscoveryOnly` and `trackedRefreshRunsWhileSuppressed` fail on the old gate (`gate-round5-failbefore-gate.log`, 8 issues) and pass after.
- [x] T046 Fix the P2 orphaned room-gone test and the catalog line (`app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift`, `app/feature-catalog/meeting-detection/call-end-detection.md`). Verify: `closedBrowserTabOnlyCorroborates` takes the rule the app builds and expects an alive call, and no test or catalog line names a room-gone end.
- [x] T047 Fix the P2 unreadable start time in both directions (`app/native/sources/native-app/audio-process-attribution-collector.swift`, `app/native/sources/native-app/meeting-monitor.swift`, `app/native/sources/native-app/meeting-end-signals.swift`). Verify: `reapedPIDReadsGone`, `unreapedPIDReadsGone`, `foreignProcessBehindRememberedPIDReadsGone`, `unverifiableIdentityFallsBackToBundle`, `refreshFillsMissingStartTime`, `laterStartTimeReplacesUnreadIdentity` and `reacquireWithoutRememberedStartTime` pass, and reverting the fixes fails them (`gate-round5-failbefore-identity.log`, 10 issues, and `gate-round5-failbefore-reader.log`, 4 issues), except `reapedPIDReadsGone`, which guards behavior that already held.
- [x] T048 Fix the P2 default-wiring tests that could pass without an assertion (`app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift`, `app/native/tests/transcriber-tests/meeting-end-signals-integration-tests.swift`). Verify: `pidScopedEnumerationResolvesSyntheticObject`, `defaultCollectorEnumeratesHost` and `defaultServiceWiringRunsTheCollector` fail with a wrong property selector and an inverted pid filter (`gate-round5-failbefore-collector.log`, 10 issues).
- [x] T049 Fix the P2 cleanup ordering (`app/native/sources/native-app/meeting-monitor.swift`). Verify: `startWaitsForStopCleanup`, `overtakenModeChangeInstallsNothing` and `startInstallsTheModeThatIsCurrentWhenItResumes` fail on the old transitions (`gate-round5-failbefore-lifecycle.log`, 5 issues) and pass after.
- [x] T050 Build, run the full gate twice, re-run the checkers and strict validation. Verify: `build-round5.log` prints the ok line and `exit=0`, both gates print `Test run with 3954 tests in 342 suites passed` (`gate-round5-code2-1.log`, `gate-round5-code2-2.log`), every checker is green and `validate.sh --strict` prints `RESULT: PASSED` (`validate-round5.log`).
- [x] T051 Take the round-5 tests off the wall clock after a full gate failed in `startWaitsForStopCleanup` (`gate-round5-code-2.log`, 3 issues). Verify: the lane suites pass six times in a row (`gate-round5-stress.log`), the reworked tests still fail on the old gate and the old transitions, and both full gates pass (`gate-round5-code2-1.log`, `gate-round5-code2-2.log`).

<!-- /ANCHOR:phase-7 -->
---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All implementation tasks marked `[x]` (T001 to T051, except T023)
- [x] No `[B]` blocked tasks remaining
- [x] All new tests passing on the fixed tree
- [x] Fail-before evidence captured for each fix
- [x] Build ok line captured
- [x] Two gate runs passing with equal counts at or above 3800 tests
- [x] Strict validation prints `RESULT: PASSED`

<!-- /ANCHOR:completion -->
---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
- **Summary**: See `implementation-summary.md`
- **Predecessor**: See `../067-call-end-detection/spec.md`

<!-- /ANCHOR:cross-refs -->
---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

<!-- /ANCHOR:protocol -->
---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified and available

<!-- /ANCHOR:pre-impl -->
---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Code compiles in the gate and the release build
- [x] CHK-011 [P0] No new convention violations in the changed files (`convention_check.py` reports none in them)
- [x] CHK-012 [P1] Error handling implemented (unknown reads never end a call, grace absorbs transient drops)
- [x] CHK-013 [P1] Code follows project patterns (private helpers, durable-why comments, no packet ids in comments)

<!-- /ANCHOR:code-quality -->
---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met or named open with a reason
- [ ] CHK-021 [P0] Manual testing complete (operator run on a fresh install, playbook MUE-063 and MUE-254)
- [x] CHK-022 [P1] Edge cases tested (never-observed client, transient drop, within-grace room, assertion clear)
- [x] CHK-023 [P1] Error scenarios validated (quit client, object loss, gone room, input-only tab)

<!-- /ANCHOR:testing -->
---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No hardcoded secrets (no key, token or credential in any changed file)
- [x] CHK-031 [P0] Input validation implemented (signals stay unknown when unobservable)
- [x] CHK-032 [P1] Privacy preserved (probes and logs print bundle ids and booleans, never URLs, titles or meeting content)

<!-- /ANCHOR:security -->
---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec/plan/tasks synchronized
- [x] CHK-041 [P1] Code comments adequate (durable why, no packet or finding ids)
- [x] CHK-042 [P1] Catalog, playbook and skill references updated (`check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`)

<!-- /ANCHOR:docs -->
---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Temp files outside the repo only (probes and logs live in `~/transcriber-recovery/lanes/w126-run/`)
- [x] CHK-051 [P1] No scratch files inside the repo tree

<!-- /ANCHOR:file-org -->
---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 11 | 11/11 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-21

Open at packet close: T023 (lane summary, written after this packet lands because its last line names the head sha) and CHK-021 (operator manual run on a fresh install). Rounds 2 and 3 added T024 to T037 and round 4 added T038 to T044 and round 5 added T045 to T051. All are complete except T023, which this lane writes after the packet lands, and CHK-021, which stays with the operator.

<!-- /ANCHOR:summary -->
---
