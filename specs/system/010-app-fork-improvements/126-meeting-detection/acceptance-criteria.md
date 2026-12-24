---
title: "Acceptance Criteria: Phase 126: meeting-detection"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "meeting detection acceptance criteria"
  - "meeting detection closure gate"
  - "meeting detection criterion evidence"
  - "meeting detection acceptance"
importance_tier: "important"
contextType: "implementation"
---
# Acceptance Criteria: Phase 126: meeting-detection

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria-core | v2.4 -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/126-meeting-detection
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-21
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a source client observed running input, When its process quits and the service prunes its object, Then the read reports `input = .released` with `trackedClientAvailable = true` even on an empty tracked list, and when the process still runs, Then the read stays `.unknown` | `MeetingEndSignalReaderTests` quit-client tests, `MeetingEndSignalReaderIntegrationTests`, fail-before log `gate-failbefore-round2.log` and passing logs `gate-round2-after1.log`, `gate-round2-after2.log` | Met | - |
| AC-002 | REQ-002 | Given a release timer running, When the service prunes the client object afterwards, Then the timer survives, and given a transient object loss with a live process, Then no release is armed | `releaseTimerSurvivesObjectLoss`, `transientDropWithLiveProcessStaysUnknown`, `transientObjectLossWithLiveProcessStaysUnknown` | Met | - |
| AC-003 | REQ-001 | Given a client that never ran input, When it disappears, Then the read stays `.unknown` with the tracked client unavailable | `neverRunningClientStaysUnknown`, passing on both trees | Met | - |
| AC-004 | REQ-003 | Given a quit client past the grace, When the policy decides through the running attribution service, Then the call ends with signal `input_release` and the stop-now action | `quitClientEndsCallThroughPolicy`, `quitClientReachesPolicyThroughService` | Met | - |
| AC-005 | REQ-004 | Given a browser room gone from every tab past the grace while the process keeps input, When the policy decides, Then the call ends with signal `room_gone` and `input_running` named, given a room gone within the grace, Then the call stays alive, and given a meeting tab in the background with input running, Then the call stays alive | `roomGoneEndsBrowserCallWhileInputPersists`, `roomGoneWithinGraceKeepsCallAlive`, `backgroundMeetingTabKeepsCallAlive`, `roomGoneFromEveryTabEndsCallThroughReader` | Superseded | ADR-001, the operator decision of 2026-12-21 dropped the standalone room-gone end and removed these tests with it |
| AC-006 | REQ-005 | Given an unreliable browser rule and a gone room past the grace, When the policy decides, Then the call ends through the countdown path, and given an assertion clear while the tracked input runs, Then no alternative end fires | `roomGoneEndsUnreliableBrowserRuleThroughCountdown`, `assertionClearIsNotAnAlternativeEnd` | Superseded | ADR-001 for the room-gone half. The assertion-clear guard is kept and passes on the final tree |
| AC-007 | REQ-006 | Given a browser tab running input without output and no meeting URL, When the resolver runs, Then no candidate resolves, and given input with output or a focused meeting URL, Then a candidate still resolves | `browserInputOnlyWithoutURLDoesNotResolve`, `browserFullDuplexWithoutURLResolves`, `browserInputOnlyWithFocusedURLResolves`, `calendarPlusBrowserInputOnlyDoesNotAttributeBrowser` | Met | - |
| AC-008 | REQ-007 | Given the new reader suites, When the gate config is read, Then `MeetingEndSignalReaderTests` and `MeetingEndSignalReaderIntegrationTests` are registered in the same commits as their test files | `scripts/gate-config.sh` diff in the fix commits | Met | - |
| AC-009 | REQ-008 | Given the final tree, When `scripts/app.sh build` runs, Then the log prints the ok line with signature, bundle id, no update feed, LocalVQE, maintenance settings, markers and Shortcuts metadata | `~/transcriber-recovery/lanes/w126-run/build-round5.log` ok line and `exit=0` | Met | - |
| AC-010 | REQ-008 | Given the final tree, When the full gate runs twice, Then both runs print `Test run with 3954 tests in 342 suites passed` with zero failures and equal counts at or above 3800 | `gate-round5-code2-1.log`, `gate-round5-code2-2.log` | Met | - |
| AC-011 | REQ-009 | Given the changed behavior, When the checkers run, Then catalog `violations=0`, playbook `violations=0`, README images `RESULT: PASS` and screenshot set `RESULT: PASS` | Checker outputs recorded in `implementation-summary.md` | Met | - |
| AC-012 | REQ-008 | Given the packet, When `validate.sh --strict` runs from the Skilled checkout, Then the output prints `RESULT: PASSED` | `~/transcriber-recovery/lanes/w126-run/validate-round5.log` prints `RESULT: PASSED` on the final docs | Met | - |
| AC-013 | REQ-010 | Given the open questions, When the packet closes, Then the operator items that need a live capture are named in the packet and the lane summary | `implementation-summary.md` section 6 and `~/transcriber-recovery/lanes/wave1221/w126-summary.md` | Met | - |
| AC-014 | REQ-011 | Given a quit client and the running attribution service, When the service prunes the vanished client and the next polls arrive with the pruned list, Then the release and its timer survive and the policy returns stop-now past the grace | `quitClientReachesPolicyThroughService` in `MeetingEndSignalReaderIntegrationTests`, failed before in `gate-failbefore-round2.log` (5 issues) and passing after | Met | - |
| AC-015 | REQ-012 | Given a remembered client whose CoreAudio object vanishes while its process runs, When the reader polls, Then the read stays `.unknown` with no release timer, on the tracked list and on the pruned empty list | `transientObjectLossWithLiveProcessStaysUnknown`, failed before in `gate-failbefore-round2.log` (3 issues) and passing after | Met | - |
| AC-016 | REQ-013 | Given a meeting tab that is not the front tab of its window with input running, When the presence read enumerates every tab, Then the room reads present and the call stays alive past the grace, and given a room gone from every tab, Then the call still ends | `backgroundMeetingTabKeepsCallAlive`, `roomGoneFromEveryTabEndsCallThroughReader`, `inconclusiveAllTabReadStaysUnknown`, `partialAllTabReadKeepsMatchAndStaysUnknownOtherwise`, `frontDocumentMatchSkipsAllTabRead` | Superseded | ADR-001, the tab-aware read and these tests were removed with the room-gone end |
| AC-017 | REQ-014 | Given the documented operator setup with Slack listed for automatic recording, When the operator follows MUE-063, Then the precondition no longer mandates SKIP and the Chrome, Arc and Slack steps and their pass criteria are reachable | `app/manual-testing-playbook/meeting-detection/detection-notification.md` precondition and failure triage, `check_playbook_scenarios.py` violations=0 | Met | - |
| AC-018 | REQ-015 | Given a closed meeting tab whose input keeps running and a ScriptingBridge probe that is denied or inconclusive, When the presence read runs, Then the accessibility tab walk answers the room state without an Automation grant and the call ends | `closedTabEndsCallWhenScriptingBridgeProbeDenied` and the collector composition tests in `BrowserMeetingActivityCollectorTests`, fail-before in `gate-round3-failbefore-ax.log` (6 issues) | Superseded | ADR-001, the accessibility tab walk and its tests were removed with the room-gone end |
| AC-019 | REQ-016 | Given a nil windows answer from the ScriptingBridge enumeration, When the all-tab probe parses the result, Then the read is inconclusive regardless of the delegate error, never a complete empty browser | The `allTabProbeResult` parsing tests in `BrowserMeetingActivityCollectorTests` covering nil windows with and without a delegate error | Superseded | ADR-001, the enumeration and its parsing tests were removed with the room-gone end |
| AC-020 | REQ-017 | Given an all-tab enumeration running past its deadline, When the deadline fires, Then the shared cancel token stops the in-flight tab walk between Apple Events and a late completion is discarded | The `allTabURLsWithDeadline` tests in `BrowserMeetingActivityCollectorTests` covering deadline and cancel | Superseded | ADR-001, the tab walk and its deadline tests were removed with the room-gone end |
| AC-021 | REQ-018 | Given a transient object loss with a live process, When the service prunes and the next polls arrive, Then the client is remembered by pid outside the tracked set and re-acquired through a throttled pid-scoped enumeration, so a real call end with the app still open still fires | `transientMissThenPruneThenRealEndFires` in `MeetingEndSignalReaderIntegrationTests`, fail-before in `gate-round3-failbefore-reacquire.log` (7 issues) | Met | - |
| AC-022 | REQ-019 | Given a tracked client whose input flag read fails, When the collector reads it, Then the entry is dropped instead of emitting false, so the reader reads unknown through the liveness probe rather than a false release | `AudioProcessAttributionCollectorTests` covering the failed input read through the injectable property seams | Met | - |
| AC-023 | REQ-020 | Given a read in flight when a reset lands from a separate task, When the read completes, Then it returns no observation without mutating the fresh reader state, and the monitor rechecks cancellation and the monitoring mode before every end decision | `resetFromSeparateTaskInvalidatesInFlightRead` in `MeetingEndSignalReaderTests`, which suspends the room probe and resets from a separate task, passing five consecutive runs. Round 4 replaced the generation token with an actor-serialized reader under REQ-024, and this row names the actor test as the evidence | Met | - |
| AC-024 | REQ-021 | Given the operator decision of 2026-12-21, When the round-four removal lands, Then the policy file and the collector test file are byte-identical to the pre-lane tree, the room signal corroborates only, and no tab walk or all-tab enumeration remains | `git diff 1cdab970 HEAD` shows no change in `meeting-call-end-policy.swift` and `browser-meeting-activity-collector-tests.swift`, and only a comment change in `browser-meeting-activity-collector.swift` | Met | - |
| AC-025 | REQ-022 | Given a transiently lost client at call end with no mic evidence episode, When the service re-acquires, Then the re-acquire runs independently of the episode and only inside the bounded 30 second recovery window | `callEndWithoutMicEvidenceStillReacquires` and `staleEntryExpiresOutsideRecoveryWindow` in `MeetingEndSignalReaderIntegrationTests`, the first failing with the old episode gate reverted | Met | - |
| AC-026 | REQ-023 | Given a remembered client whose pid was reused by another process, When liveness and re-acquisition run, Then the reused pid reads as gone and a re-acquired activity merges only on bundle and start time match | `defaultLivenessTellsReusedPIDApart`, `processStartTimeReadSucceedsForLivePID`, `startTimeComparison`, `rememberedClientHandsIdentityToLivenessProbe` and `reacquireRefusesMismatchedIdentity`, the last failing with the merge guard reverted | Met | - |
| AC-027 | REQ-024 | Given a read suspended inside its probe, When a separate task resets the reader, Then the stale read returns no observation and the fresh state stays clean | `resetFromSeparateTaskInvalidatesInFlightRead` in `MeetingEndSignalReaderTests`, passing five consecutive runs | Met | - |
| AC-028 | REQ-025 | Given the default wiring with no injected seams, When the reader and the collector run, Then an unreadable object reads unknown, a live pid enumerates, the default service wiring refreshes and re-acquires, and the host enumeration holds every process an independent read lists | `defaultRefreshWiringReadsUnreadableObjectAsUnknown`, `defaultCollectorDropsUnreadableObject`, `pidScopedEnumerationResolvesSyntheticObject`, `defaultCollectorEnumeratesHost` and `defaultServiceWiringRunsTheCollector`, the last three failing with the collector broken in `gate-round5-failbefore-collector.log` | Met | - |
| AC-029 | REQ-026 | Given a recording that suppresses the start prompt, When the tracked CoreAudio object is recreated and the call then ends with the app open, Then the evaluation refreshes and re-acquires the client and the end fires on the input release, while no full scan runs | `suppressionGatesDiscoveryOnly`, `trackedRefreshRunsWhileSuppressed`, fail-before in `gate-round5-failbefore-gate.log` (8 issues) | Met | - |
| AC-030 | REQ-027 | Given a remembered client whose start time or whose current process cannot be read, When liveness and re-acquisition run, Then a quit client reads as gone, a different app behind the pid reads as gone, and a client that already ran at the loss is merged again | `reapedPIDReadsGone`, `unreapedPIDReadsGone`, `foreignProcessBehindRememberedPIDReadsGone`, `unverifiableIdentityFallsBackToBundle`, `refreshFillsMissingStartTime`, `laterStartTimeReplacesUnreadIdentity` and `reacquireWithoutRememberedStartTime`, fail-before in `gate-round5-failbefore-identity.log` (10 issues) and `gate-round5-failbefore-reader.log` (4 issues) | Met | - |
| AC-031 | REQ-028 | Given a stop, start or mode change suspended in its reset, When another transition lands, Then the new session keeps its first scan and an overtaken transition installs no loop | `startWaitsForStopCleanup`, `overtakenModeChangeInstallsNothing` and `startInstallsTheModeThatIsCurrentWhenItResumes`, fail-before in `gate-round5-failbefore-lifecycle.log` (5 issues) | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Verification Commands

```bash
# Fail-before gate on the tests-only tree
TRANSCRIBER_CACHE=$HOME/Library/Caches/transcriber-fork-w126 bash ~/transcriber-recovery/q061-work/bin/gate.sh /Users/michelkerkmeester/transcriber-recovery/lanes/w126/src <log-path>

# Build
TRANSCRIBER_CACHE=$HOME/Library/Caches/transcriber-fork-w126 bash scripts/app.sh build

# Final gates, run twice
TRANSCRIBER_CACHE=$HOME/Library/Caches/transcriber-fork-w126 bash ~/transcriber-recovery/q061-work/bin/gate.sh /Users/michelkerkmeester/transcriber-recovery/lanes/w126/src <log-path>

# Strict validation, from the Skilled checkout
bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh /Users/michelkerkmeester/transcriber-recovery/lanes/w126/src/specs/system/010-app-fork-improvements/126-meeting-detection --strict
```

<!-- /ANCHOR:criteria -->
---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Every criterion row is Met, or Superseded by ADR-001 in `decision-record.md`, which exists and names the operator decision of 2026-12-21. The packet closes its code scope. The no-start-prompt symptom has no code fix, and the closed-tab-while-the-browser-keeps-the-mic case stays open under ADR-001 and packet question Q6, both staying with the operator through the items named in `implementation-summary.md` Known Limitations and the lane summary.

<!-- /ANCHOR:closure -->
---
