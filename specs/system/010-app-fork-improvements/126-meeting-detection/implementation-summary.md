---
title: "Implementation Summary: Phase 126: meeting-detection"
description: "The meeting detection fixes after five rounds, with the operator decision that dropped the standalone room-gone end, the kept-path hardening, the build, gate and checker evidence and the operator items that stay open."
trigger_phrases:
  - "meeting detection implementation summary"
  - "meeting detection fixes shipped"
  - "meeting detection validation evidence"
  - "meeting detection summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/126-meeting-detection"
    last_updated_at: "2026-12-21T23:57:00Z"
    last_updated_by: "lane-w126"
    recent_action: "Round 5 (r126d) built and gated: 3954 tests in 342 suites twice"
    next_safe_action: "Operator runs the live capture for Q1 to Q4 and Q6"
    blockers: []
    key_files:
      - "app/native/sources/native-app/meeting-end-signals.swift"
      - "app/native/sources/native-app/meeting-call-end-policy.swift"
      - "app/native/sources/native-app/browser-meeting-activity-collector.swift"
      - "app/native/sources/native-app/audio-process-attribution-collector.swift"
      - "app/native/sources/native-app/meeting-candidate-resolver.swift"
      - "app/native/sources/native-app/meeting-monitor.swift"
      - "app/native/sources/native-app/meeting-signal-refresh-policy.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "lane-w126"
      parent_session_id: null
---
# Implementation Summary: Phase 126: meeting-detection

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: implementation-summary-core | v2.4 -->

**Spec**: ./spec.md | **Plan**: ./plan.md | **Tasks**: ./tasks.md | **Level**: 2

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 126-meeting-detection |
| **Completed** | 2026-12-21 (five rounds landed and verified, operator items named in Known Limitations stay open) |
| **Level** | 2 |
| **Branch** | `w126`, head started at `1cdab970`, round 4 started at `ccb7a01b`, round 5 at `da4c52c6` |
| **Predecessor** | 067-call-end-detection |

<!-- /ANCHOR:metadata -->
---

<!-- ANCHOR:what-built -->
## What Was Built

The packet landed five rounds on `w126`. This summary describes the final tree, and the round history lives in spec.md sections 3.5 to 3.11.

1. **A vanished call client reads as a release** (`meeting-end-signals.swift`). `MeetingEndSignalReader` remembers each source client it observed running input. When no retained object matches the source any more but a remembered client has vanished from the refreshed list, the read reports `input = .released` with `trackedClientAvailable = true` instead of `.unknown`, but only when every remembered same-app client is confirmed gone through the process liveness probe. A release timer already running survives the object loss, a client never observed running input still reads unknown, and `reset()` clears the memory.
2. **A URL-less browser candidate requires full duplex** (`meeting-candidate-resolver.swift`, `meeting-monitor.swift`). `bestBrowserAudioProcess` also requires `isRunningOutput` on the attributed process, so a tab running dictation or a voice memo no longer resolves into a meeting candidate and prompt. URL-backed branches are unchanged. The sensor-fabricated liveness process in `mergedAudioInputProcesses` stays duplex while an armed source is tracked.
3. **The quit release survives the service pruning, and a transient miss stays unknown** (`meeting-end-signals.swift`). The remembered-client check runs in every branch including an empty list, so the poll after a quit still reads released after `AudioAttributionService` prunes the vanished object. A live process that merely lost its CoreAudio object stays unknown, so a transient refresh miss never arms the release end. The `MeetingEndSignalReaderIntegrationTests` suite drives the real service, the reader and the policy through the quit and asserts stopNow past the grace.
4. **A transiently lost call client is re-acquired, now inside a bounded window and independent of the mic episode** (`audio-process-attribution-collector.swift`, `meeting-monitor.swift`). The service keeps pruned live-process entries in a stale set outside the tracked set and re-acquires them by pid through a throttled pid-scoped enumeration. Round 4 applied the episode gate to full discovery only, so a transient miss at call end re-acquires independently of the mic evidence, and bounded the enumeration to a 30 second recovery window per stale entry instead of every poll. A failed input flag read drops the entry, so the reader reads unknown through the liveness probe rather than a false release.
5. **Liveness and re-acquisition key on the process start time** (`audio-process-attribution-collector.swift`, `meeting-end-signals.swift`, `meeting-monitor.swift`). Round 4 added `ProcessIdentity`, which pairs the pid with the process start time read through proc_pidinfo. A pid reused after the original process quit reads as gone instead of alive, and a re-acquired activity merges only when its bundle and start time match the remembered entry.
6. **The reader state is serialized on its own actor** (`meeting-end-signals.swift`, `meeting-monitor.swift`). Round 4 made `MeetingEndSignalReader` an actor, replacing the unsynchronized generation token. A stop cannot land between the stale-read check and the state update, and the monitor still rechecks cancellation, the started flag and the monitoring mode after every read and before every end decision.
7. **The standalone room-gone end is dropped** (`meeting-call-end-policy.swift`, `browser-meeting-activity-collector.swift`). Under ADR-001, the operator decision of 2026-12-21, round 4 removed `roomGoneEnd`, the accessibility tab walk, the all-tab ScriptingBridge enumeration, their probes and their tests. The policy file and the collector test file are byte-identical to the pre-lane tree `1cdab970`, and the collector keeps only a comment naming why a background-tab miss is harmless. The room signal corroborates only, and a closed call tab whose browser process keeps the mic for other tabs no longer stops the recording. That case stays an open item (Q6).
8. **The default wiring is tested through the real seams**. An unreadable object id reads unknown. Round 5 replaced the two tests that could pass on an empty host list: one synthetic audio object now runs through the real scan, tracked refresh and re-acquire, and the host enumeration is compared with an independent read of the same list.
9. **The tracked refresh runs while a meeting records** (`meeting-signal-refresh-policy.swift`, `meeting-monitor.swift`). A recording suppresses the start prompt, and until round 5 that suppression also stopped the refresh, so items 4 and 5 never ran in a real recording. Suppression now stops the full discovery scan only. A pass that changed nothing does not wake the detector.
10. **An unread start time proves nothing on its own** (`audio-process-attribution-collector.swift`, `meeting-monitor.swift`, `meeting-end-signals.swift`). No process behind the pid, or another user's process behind a known start time, reads as gone. Any other missing value falls back to the app behind the pid. A missing start time is filled in by the next tracked refresh.
11. **Overlapping transitions keep their order** (`meeting-monitor.swift`). A stop registers its whole cleanup before it suspends, a start waits for every cleanup still owed, and a start, stop or mode change that was overtaken while it waited installs nothing.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `app/native/sources/native-app/meeting-end-signals.swift` | Modified | Remembered client release, pruning-safe quit release with the liveness probe, round-4 actor serialization and `ProcessIdentity` liveness |
| `app/native/sources/native-app/meeting-call-end-policy.swift` | Modified then restored | Round 1 added the room-gone end, round 4 removed it under ADR-001, byte-identical to `1cdab970` at the final head |
| `app/native/sources/native-app/browser-meeting-activity-collector.swift` | Modified then restored | Rounds 2 and 3 added the tab-aware read and the accessibility walk, round 4 removed them under ADR-001, only a comment change remains against `1cdab970` |
| `app/native/sources/native-app/audio-process-attribution-collector.swift` | Modified | Stale-process set, pid-scoped re-acquisition, failed input read drops the entry, round-4 `ProcessIdentity` and per-activity start time |
| `app/native/sources/native-app/meeting-candidate-resolver.swift` | Modified | Duplex guard for URL-less browser candidates |
| `app/native/sources/native-app/meeting-monitor.swift` | Modified | Duplex liveness process, re-acquisition seam, monitor rechecks, round-4 episode gate on full discovery only, bounded recovery window and identity merge, round-5 cleanup chain, overtaken-transition checks and injectable services |
| `app/native/sources/native-app/meeting-signal-refresh-policy.swift` | Modified | Round 5: prompt suppression gates full discovery only |
| `app/native/tests/transcriber-tests/meeting-signal-refresh-policy-tests.swift` | Modified | Round 5: source liveness with suppression on |
| `app/native/tests/transcriber-tests/meeting-detection-service-tests.swift` | Created | Round 5: the service driven through its own evaluation, and overlapping transitions |
| `app/native/tests/transcriber-tests/meeting-end-signals-tests.swift` | Created | Reader suite, round-4 suspended-probe reset from a separate task, identity handoff and default refresh wiring read |
| `app/native/tests/transcriber-tests/meeting-end-signals-integration-tests.swift` | Created | Integration suite driving the real service, round-4 re-acquire without mic evidence, recovery window expiry, mismatched identity refusal and real host enumeration |
| `app/native/tests/transcriber-tests/meeting-call-end-policy-tests.swift` | Modified | Room-gone and tab-aware tests added in rounds 1 to 3 and removed in round 4, assertion-clear guard kept, closed-tab test rewritten in round 5 to corroborate only |
| `app/native/tests/transcriber-tests/meeting-candidate-resolver-tests.swift` | Modified | Duplex tests and fixture updates |
| `app/native/tests/transcriber-tests/browser-meeting-activity-collector-tests.swift` | Modified then restored | Round-3 tab walk tests removed in round 4, byte-identical to `1cdab970` at the final head |
| `app/native/tests/transcriber-tests/audio-process-attribution-collector-tests.swift` | Created | Stale entry, re-acquisition and failed input read tests, round-4 start time, reused-pid liveness and default collector wiring tests |
| `scripts/gate-config.sh` | Modified | Registers both reader suites, `BrowserMeetingActivityCollectorTests`, `AudioProcessAttributionCollectorTests`, and in round 5 the refresh policy, monitoring mode, attribution service and detection service suites |
| `app/feature-catalog/meeting-detection/call-end-detection.md` | Modified | Behavior text and moved anchors, round-4 corroborating-only room signal |
| `app/feature-catalog/meeting-detection/audio-attribution.md` | Modified | Round-4 start time recording and moved collector anchor |
| `app/feature-catalog/meeting-detection/meeting-detection-signals.md` | Modified | Duplex gate sentence |
| `app/manual-testing-playbook/meeting-detection/call-end-detection.md` | Modified | Round-4 corroborating-only expectations and the closed-tab open item |
| `app/manual-testing-playbook/meeting-detection/detection-notification.md` | Modified | Browser matrix, false start and huddle steps |
| `sk-cli--skilled-transcriber/references/system-map.md` | Modified | Recording row names the end paths and the round-4 decision |
| `sk-cli--skilled-transcriber/references/history-and-open-items.md` | Modified | Dated timeline entries and the settled decision |
| `specs/system/010-app-fork-improvements/126-meeting-detection/` | Created | This packet, including `decision-record.md` with ADR-001 |

<!-- /ANCHOR:what-built -->
---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Small focused commits on branch `w126`, one per fix with its tests, then the doc alignment, the packet and the skill records. No push, no install. Each round ran a fail-before gate on the unfixed tree before its fix landed, and two post-fix gate runs on the final tree. Round 4 ran a targeted local run of every suite that touches the changed files (163 tests in 10 suites, `gate-round4-targeted.log`) beside the full gate, because the full unfiltered local run hangs in environment-dependent audio capture suites that the gate filter excludes and that this round did not touch. Round 5 reverted each fix in the cache copy, never in the clone, and ran the lane suites against it before the final gates.

<!-- /ANCHOR:how-delivered -->
---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Rationale |
|----------|-----------|
| Read a vanished client as released only when observed running input before | A client that never ran input would end calls it never joined, and the probe shows process objects persist with flags false, so disappearance after observed input is the real quit signature |
| Require full duplex on the attributed process for URL-less browser candidates | The probe shows helper processes hold directions separately, and aggregation would call a voice memo plus a notification sound a call |
| Keep the sensor-fabricated liveness process duplex while an armed source is tracked | A URL-less browser candidate must keep resolving during recording so the monitor keeps tracking the armed source |
| Read a vanished remembered client as released only when its process is really gone | A transient object loss with a live process must not arm the release end, and the quit release must survive the service pruning its tracked list |
| Keep the single-process duplex gate and record the architectural evidence | Chromium runs one audio service process for both directions on macOS and the collector cannot see output-only processes today, so the split layout needs a live measurement before any widening, recorded in spec.md section 3.7 |
| Leave the no-start-prompt symptom without a code fix | Its candidate root causes (Slack helper layout, Chrome accessibility URLs, episode starvation) need a live capture the lane rules forbid this session from running |
| Drop the standalone room-gone end and the accessibility tab walk (ADR-001) | Three review rounds could not prove the end safe against a false gone, the r126c review found the walk reports a false gone for windows it never enumerates, and the lane rules forbid the live capture that would settle it. Removal returns to the proven pre-lane state and keeps the closed-tab case as an open item |
| Keep pruned live-process entries in a stale set outside the tracked set | A transient object loss must not permanently blind tracking, but a stale entry in the tracked set would fabricate mic evidence for a process that is not really running input |
| Apply the episode gate to full discovery only and bound re-acquisition to a 30 second window | A transient miss at call end must re-acquire without waiting for mic evidence, and a full enumeration every poll contradicts the never-walk-every-process claim |
| Key liveness and re-acquisition on the process start time | A pid reused after the original process quit reads as alive under pid-only keying, which delays the end and misattributes audio |
| Serialize the reader state on an actor instead of a generation token | The token was an unsynchronized check-then-act across the actor and the generic executor, and the actor serializes all reader state on one executor |
| Drop the entry on a failed input flag read instead of emitting false | A false input read arms the release end for a call that may still be running. Dropping the entry lets the reader read unknown through the liveness probe, the safe direction |

<!-- /ANCHOR:decisions -->
---

<!-- ANCHOR:verification -->
## Verification

| Test Type | Status | Coverage | Notes |
|-----------|--------|----------|-------|
| Fail-before gate, first round | Pass | 8 target tests fail with 20 issues, 6 guards pass | `gate-failbefore2.log`, 3897 tests, no unrelated failure |
| Fail-before gate, review round | Pass | 2 integration tests fail with 8 issues, no unrelated failure | `gate-failbefore-round2.log`, 3899 tests in 336 suites on the pre-review tree with only the new suite overlaid |
| Fail-before gate, round 3 AX walk | Pass | 6 issues, all in the new closed-tab test | `gate-round3-failbefore-ax.log` (tests removed with ADR-001 in round 4) |
| Fail-before gate, round 3 re-acquire | Pass | 7 issues | `gate-round3-failbefore-reacquire.log` |
| Fail-before gate, round 3 generation | Pass | 2 issues | `gate-round3-failbefore-generation.log` (mechanism replaced by the actor in round 4) |
| Round-4 episode gate fail-before | Pass | Old gate reverted, the new integration tests fail | Verified live during the round, `callEndWithoutMicEvidenceStillReacquires` and `staleEntryExpiresOutsideRecoveryWindow` |
| Round-4 identity merge fail-before | Pass | Merge guard reverted, the new test fails | Verified live during the round, `reacquireRefusesMismatchedIdentity` |
| Round-4 targeted run | Pass | 163 tests in 10 suites, zero issues | `gate-round4-targeted.log`, every suite that touches the changed files including the non-gate `MeetingSignalRefreshPolicyTests`, `MeetingMonitoringModePolicyTests` and `AudioAttributionServiceTests` |
| Round-5 fail-before, suppression gate | Pass | 8 issues in 2 tests | `gate-round5-failbefore-gate.log` |
| Round-5 fail-before, process identity | Pass | 10 issues | `gate-round5-failbefore-identity.log` |
| Round-5 fail-before, broken collector | Pass | 10 issues | `gate-round5-failbefore-collector.log` |
| Round-5 fail-before, cleanup ordering | Pass | 5 issues in 3 tests | `gate-round5-failbefore-lifecycle.log` |
| Round-5 fail-before, reader identity and wake-ups | Pass | 4 issues in 2 tests | `gate-round5-failbefore-reader.log` |
| Post-fix gate run 1, round 5 | Pass | 3954 tests in 342 suites | `gate-round5-code2-1.log`, `gate exit=0` |
| Post-fix gate run 2, round 5 | Pass | 3954 tests in 342 suites | `gate-round5-code2-2.log`, `gate exit=0`, equal counts |
| Earlier gate runs, round 5 | 6 of 9 pass | 3954 tests in 342 suites | `gate-round5-after1.log`, `-after2.log`, `-final2.log`, `-final3.log`, `-head2.log` and `-code-1.log` pass. `-code-2.log` failed in this packet's `startWaitsForStopCleanup`: the policy's own retry scan after three seconds moved the exact scan count the test expected, and the test no longer depends on it. `-final1.log` and `-head1.log` each have 1 issue in the agent terminal guardrail suite, where a test shell did not start its job inside 30 seconds. This packet touches no file of that feature, so that intermittent failure stays open for its owner |
| Build, round 5 | Pass | Release build with signing and verification | `build-round5.log` ok line with signature, bundle id, no update feed, LocalVQE, maintenance settings, markers and Shortcuts metadata, `exit=0` |
| Catalog checker | Pass | 264 entries, 1138 anchors | `violations=0` |
| Playbook checker | Pass | 264 scenarios | `violations=0` |
| README images | Pass | 15 images | `RESULT: PASS` |
| Screenshot set | Pass | 348 pngs | `RESULT: PASS`, none blank |
| Convention check | Pass | No violation in the changed files | 285 pre-existing elsewhere in the tree |
| Strict validation | Pass | Packet docs | `validate-round5.log` prints `RESULT: PASSED` on the final docs |

### Requirement Verification

| Req | Description | Status | Verification Evidence | Date |
|-----|-------------|--------|------------------------|------|
| REQ-001 | Vanished observed client reads released | Verified | Quit-client tests failed before (5 issues) and pass after. The release survives the service pruning, proven by the integration suite | 2026-12-21 |
| REQ-002 | Release timer survives object loss, live read cancels transient drop | Verified | `releaseTimerSurvivesObjectLoss` failed before (2 issues). A transient object loss with a live process never arms a release | 2026-12-21 |
| REQ-003 | Quit client ends call through policy | Verified | `quitClientEndsCallThroughPolicy` failed before (3 issues), passes after | 2026-12-21 |
| REQ-004 | Gone room past grace ends browser call | Superseded | ADR-001, the operator decision of 2026-12-21 dropped the standalone room-gone end | 2026-12-21 |
| REQ-005 | Unreliable rule countdown on gone room, assertion clear not an end | Superseded | ADR-001 for the room-gone half. The assertion-clear guard is kept and passes | 2026-12-21 |
| REQ-006 | URL-less browser candidate requires duplex, URL branches unchanged | Verified | Two resolver tests failed before (3 issues), two guards passed on both trees | 2026-12-21 |
| REQ-007 | New suite registered in gate config | Verified | `scripts/gate-config.sh` lists the reader suites in the same commits as their test files | 2026-12-21 |
| REQ-008 | Build ok line, two gate runs at or above 3800 tests | Verified | Build ok line and `exit=0` in `build-round5.log`, both gates 3954 tests in 342 suites passed (`gate-round5-code2-1.log`, `gate-round5-code2-2.log`) | 2026-12-21 |
| REQ-009 | Catalog, playbook and checkers green | Verified | Checker outputs above | 2026-12-21 |
| REQ-010 | Operator items named | Verified | Section Known Limitations below and the lane summary | 2026-12-21 |
| REQ-011 | Quit release reaches the policy through the running service | Verified | `quitClientReachesPolicyThroughService` failed before in `gate-failbefore-round2.log` (5 issues) and passes after | 2026-12-21 |
| REQ-012 | Transient miss with a live process never arms a release | Verified | `transientObjectLossWithLiveProcessStaysUnknown` failed before in `gate-failbefore-round2.log` (3 issues) and passes after | 2026-12-21 |
| REQ-013 | Background meeting tab keeps the call alive | Superseded | ADR-001, the tab-aware read was removed with the room-gone end | 2026-12-21 |
| REQ-014 | MUE-063 precondition reachable on the documented setup | Verified | Precondition names Google Meet only, failure triage names the browser or Slack, `check_playbook_scenarios.py` violations=0 | 2026-12-21 |
| REQ-015 | Closed-tab end fires when the ScriptingBridge probe is denied | Superseded | ADR-001, the accessibility tab walk was removed with the room-gone end | 2026-12-21 |
| REQ-016 | Nil windows answer reads inconclusive | Superseded | ADR-001, the enumeration and its parsing tests were removed | 2026-12-21 |
| REQ-017 | All-tab deadline cancels the in-flight walk | Superseded | ADR-001, the tab walk and its deadline tests were removed | 2026-12-21 |
| REQ-018 | Transient object loss keeps the client remembered and re-acquired | Verified | `transientMissThenPruneThenRealEndFires` in `MeetingEndSignalReaderIntegrationTests`, fail-before in `gate-round3-failbefore-reacquire.log` (7 issues), hardened in round 4 under REQ-022 | 2026-12-21 |
| REQ-019 | Failed input flag read drops the entry instead of emitting false | Verified | `AudioProcessAttributionCollectorTests` covering the failed input read through the injectable property seams | 2026-12-21 |
| REQ-020 | Stale read after a reset returns no observation | Verified | `resetFromSeparateTaskInvalidatesInFlightRead` in `MeetingEndSignalReaderTests`, passing five consecutive runs. Round 4 replaced the generation token with the actor under REQ-024 | 2026-12-21 |
| REQ-021 | Room-gone end and tab walk removed under ADR-001 | Verified | `git diff 1cdab970 HEAD` shows the policy and collector test files byte-identical to pre-lane, targeted run `gate-round4-targeted.log` 163 tests in 10 suites passed | 2026-12-21 |
| REQ-022 | Re-acquire independent of the mic episode, bounded recovery window | Verified | `callEndWithoutMicEvidenceStillReacquires` and `staleEntryExpiresOutsideRecoveryWindow`, the first failing with the old gate reverted | 2026-12-21 |
| REQ-023 | Liveness and re-acquisition key on the process start time | Verified | `defaultLivenessTellsReusedPIDApart`, `processStartTimeReadSucceedsForLivePID`, `startTimeComparison`, `rememberedClientHandsIdentityToLivenessProbe`, `reacquireRefusesMismatchedIdentity` failing with the merge guard reverted | 2026-12-21 |
| REQ-024 | Reader state serialized on its own actor | Verified | `resetFromSeparateTaskInvalidatesInFlightRead`, passing five consecutive runs | 2026-12-21 |
| REQ-025 | Default wiring reads the real collector paths | Verified | `defaultRefreshWiringReadsUnreadableObjectAsUnknown`, `defaultCollectorDropsUnreadableObject`, `pidScopedEnumerationResolvesSyntheticObject`, `defaultCollectorEnumeratesHost` and `defaultServiceWiringRunsTheCollector`, the last three failing in `gate-round5-failbefore-collector.log` | 2026-12-21 |
| REQ-026 | Tracked refresh runs under prompt suppression | Verified | `suppressionGatesDiscoveryOnly`, `trackedRefreshRunsWhileSuppressed`, both failing in `gate-round5-failbefore-gate.log` | 2026-12-21 |
| REQ-027 | An unread start time neither keeps a quit client alive nor refuses a live one | Verified | `reapedPIDReadsGone`, `unreapedPIDReadsGone`, `foreignProcessBehindRememberedPIDReadsGone`, `unverifiableIdentityFallsBackToBundle`, `refreshFillsMissingStartTime`, `laterStartTimeReplacesUnreadIdentity` and `reacquireWithoutRememberedStartTime` | 2026-12-21 |
| REQ-028 | Cleanup ordered against overlapping transitions | Verified | `startWaitsForStopCleanup`, `overtakenModeChangeInstallsNothing` and `startInstallsTheModeThatIsCurrentWhenItResumes`, all failing in `gate-round5-failbefore-lifecycle.log` | 2026-12-21 |

<!-- /ANCHOR:verification -->
---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **No live call capture was taken.** The lane rules forbid driving the installed app, and the findings entry names the installed build as stale. The reproduction pass the findings entry asks for before changing any rule stays with the operator.
2. **The no-start-prompt symptom has no code fix in this packet.** Its candidate root causes are named in spec.md section 10 (Q1 to Q4): the Slack helper audio layout against the single-process full-duplex rule, the Chrome accessibility document URL probe, and the episode-gated audio enumeration. Per-app aggregation of audio directions was measured and rejected as unsafe.
3. **The closed-tab-while-the-browser-keeps-the-mic case no longer stops the recording.** ADR-001 dropped the standalone room-gone end after three review rounds could not prove it safe, so a closed call tab whose browser process keeps the mic for other tabs reads only as corroboration and never ends the call. The case is packet question Q6 and stays with the operator live capture, which decides whether the mic client release covers the real closed-tab cases or a new signal is needed. The 600 second silence net still bounds such a recording.
4. **Per-app aggregation, the Slack huddle window as a start signal and Safari WebContent attribution were analyzed and left out**, each for the reason recorded in spec.md section 3.4.
5. **The full unfiltered local test run hangs in this environment.** Audio capture, calendar and pasteboard suites that the gate filter excludes record issues or hang when run outside the gate context, and this round did not touch them. Every suite that touches the changed files passes in the targeted run (`gate-round4-targeted.log`, 163 tests in 10 suites, zero issues), and the gate runs the filtered set twice with equal counts.

6. **A scan still in flight at a stop can cost the next start its first scan.** The attribution service runs one CoreAudio read at a time and discards the result of a read that a reset overtook. A start inside that read skips its own first scan and waits for the next microphone change or fallback poll. The behavior predates this packet, and no review finding named it.

### Operator Actions Required

1. Install a fresh build of the integ head with this packet and confirm which of the three picked symptoms still reproduce, because the findings entry names the installed build as stale.
2. Run the live capture the findings entry asks for: a Meet tab in Chrome, Arc and Safari and a Slack huddle, with the detector log running, covering start, false start and end. Playbook scenarios MUE-063 and MUE-254 carry the steps, and MUE-254 now includes the mid-call-device-switch case.
3. From that capture, settle spec questions Q1 to Q4 and Q6: the Slack helper audio layout, the Chrome accessibility document URL behavior, episode starvation on a non-default input device, the symptom list on the fresh install, and whether the closed-tab-while-the-browser-keeps-the-mic case needs a new end signal.
4. Verify the `meetingAutoStopEnabled` setting is on, since every end path in this packet waits for it.

<!-- /ANCHOR:limitations -->
---
