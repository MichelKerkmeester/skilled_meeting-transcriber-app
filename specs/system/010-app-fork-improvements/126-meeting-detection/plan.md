---
title: "Implementation Plan: Phase 126: meeting-detection"
description: "Implements the three meeting detection fixes of packet 126 with failing tests, a gate registration and the record updates."
trigger_phrases:
  - "meeting detection implementation plan"
  - "meeting detection technical approach"
  - "meeting detection testing strategy"
  - "meeting detection fix plan"
importance_tier: "normal"
contextType: "general"
---
# Implementation Plan: Phase 126: meeting-detection

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5, SwiftUI, CoreAudio, Accessibility API |
| **Framework** | SwiftPM package `app/native`, Swift Testing suites, Xcode release build through `scripts/app.sh` |
| **Storage** | None, no schema or settings change |
| **Testing** | Swift Testing (`@Suite`/`@Test`) in `app/native/tests/transcriber-tests/`, full gate through `scripts/gate-config.sh` |

### Overview

Three root-cause fixes in automatic meeting detection, each covered by tests that fail on the unfixed tree, plus the review rounds. The end signal reader remembers source clients observed running input so a quit client reads as a release. The candidate resolver requires full duplex for a URL-less browser audio candidate. The room-gone end built in the first round was dropped by the operator decision of 2026-12-21 (ADR-001) after three review rounds could not prove it safe, so the room signal corroborates only and the closed-tab-while-the-browser-keeps-the-mic case stays an open item. The kept paths were hardened in round 4: episode-independent re-acquisition inside a bounded recovery window, process identity keying, an actor-serialized reader and default-wiring tests. Round 5 made them run in a real recording: prompt suppression no longer stops the tracked refresh, an unread start time proves nothing on its own, and the cleanup is ordered against overlapping transitions. Branch `w126`, predecessor packet 067-call-end-detection, proved by fail-before gate runs, two passing gate runs per round and the app build.

<!-- /ANCHOR:summary -->
---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented (spec.md sections 2 and 4)
- [x] Success criteria measurable (spec.md section 6, SC-001 to SC-005)
- [x] Dependencies identified (067-call-end-detection landed, shared build slot, signing identity)
- [x] NFRs defined with targets (spec.md NFR-P01, NFR-P02, NFR-S01, NFR-R01, NFR-R02)

### Definition of Done
- [x] All acceptance criteria met (acceptance-criteria.md)
- [x] Tests passing, fail-before evidence captured, two equal gate runs at or above 3800 tests
- [x] Docs updated (spec/plan/tasks/acceptance/implementation-summary, feature catalog, manual testing playbook, skill references)
- [ ] Checklist items verified (tasks.md verification checklist)

<!-- /ANCHOR:quality-gates -->
---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Minimal extension of the existing detection pipeline. No new component, no new settings key, no schema change. Each fix extends one existing function behind the grace and observation model packet 067 established.

### Key Components

- **MeetingEndSignalReader** (`meeting-end-signals.swift`): reads the armed source only. Gains a remembered set of source clients observed running input, keyed by CoreAudio object, pid and bundle id, cleared in `reset()`. Round 4 makes the reader an actor, so its state is serialized on one executor, and keys liveness on `ProcessIdentity`.
- **MeetingCallEndPolicy.decide** (`meeting-call-end-policy.swift`): round 1 gained a private `roomGoneEnd` helper that returned an independent end when the rule carried `.roomGone` and the room had been gone past the grace. Round 4 removed it under ADR-001, so the file is byte-identical to the pre-lane tree and the room signal corroborates only.
- **MeetingCandidateResolver.bestBrowserAudioProcess** (`meeting-candidate-resolver.swift`): gains an `isRunningOutput` guard for URL-less browser candidates.
- **MeetingDetectionService.mergedAudioInputProcesses** (`meeting-monitor.swift`): the sensor-fabricated liveness process stays duplex while an armed source is tracked. Round 4 applies the episode gate to full discovery only, bounds the re-acquire enumeration to a 30 second recovery window per stale entry, and merges a re-acquired activity only on bundle and start time match.
- **ProcessIdentity** (`audio-process-attribution-collector.swift`): round 4 pairs the pid with the process start time read through proc_pidinfo, so a reused pid reads as gone. Round 5 adds the bundle id and the kernel's own answer for a pid that cannot be read.
- **MeetingSignalRefreshPolicy.decision** (`meeting-signal-refresh-policy.swift`): round 5 applies prompt suppression to the full discovery attribution only.

### Data Flow

1. Discovery pass builds a `MeetingSignalSnapshot` and the resolver turns it into at most one candidate. A URL-less browser audio candidate now needs input and output on the attributed process.
2. During recording the monitor runs the end reader against the armed source. A remembered client that vanishes reads as `.released` with the tracked client available.
3. `MeetingCallEndPolicy.decide` evaluates the primary signal, and the room signal only corroborates an end under ADR-001. Round 1 to 3 let a room gone past the grace end the call with the ignored positives named, and round 4 removed that path.
4. The controller routes the decision to the existing stop-now or countdown path with the post-stop Undo.

### Key Decisions

| Decision | Options Considered | Rationale |
|----------|--------------------|-----------|
| Read a vanished client as released only when observed running input before | Read every unmatched source as released; keep reading unknown | A client that never ran input would end calls it never joined, and the probe shows process objects persist with flags false, so disappearance after observed input is the real quit signature |
| Let a gone room end a browser call only for rules that carry `.roomGone` | Let assertion clear end calls too; widen to all browser apps | Superseded by ADR-001 in round 4. The first-round rationale was that the room read is tab-scoped and live for the Meet and huddle surfaces, but three review rounds could not prove the end safe, and the operator dropped it on 2026-12-21 |
| Drop the standalone room-gone end and the accessibility tab walk (ADR-001) | Repair the walk's completeness rule; keep the end behind a policy veto | The r126c review found the walk reports a false gone for windows it never enumerates, no test executes the production walk, and the walk costs O(tabs) synchronous IPC every poll. Removal resolves all three findings and returns the room signal to corroborating only, and the closed-tab case stays an open item for the operator capture |
| Gate the re-acquire enumeration on a bounded recovery window instead of every poll | Re-enumerate every poll while a stale entry lives; drop re-acquisition entirely | A full CoreAudio enumeration every 3 seconds contradicts the never-walk-every-process claim, and dropping re-acquisition would blind liveness after a device switch. The 30 second window bounds the cost and still covers a mid-call device switch |
| Key liveness and re-acquisition on the process start time | Keep pid-only keying; read the start time only on quit | A pid reused after the original process quit reads as alive under pid-only keying, which delays the end and misattributes audio. proc_pidinfo gives the start time on this Mac without a new permission |
| Gate only full discovery on prompt suppression | Pass suppression only in discovery from the caller | The policy owns the split between the two refreshes, so one rule there covers every caller and is testable on its own |
| Chain the stop cleanup and let a start wait for it | Re-check the generation after every await only | A re-check alone cannot undo a reset that already wiped the new session's scan. The chain orders the resets, and the re-checks keep an overtaken transition from installing a loop |
| Serialize the reader state on an actor instead of a generation token | Keep the token and add a lock; make read a pure probe | The token was an unsynchronized check-then-act across the actor and the generic executor. The actor serializes all reader state on one executor, and the suspended-probe test resets from a separate task, the race the review named |
| Require full duplex on the attributed process for URL-less browser candidates | Aggregate directions per app; enumerate processes without the episode gate | The probe shows helper processes hold directions separately, aggregation would call a voice memo plus a notification sound a call, and the episode gate is a deliberate tuning from packet 067 that no measurement contradicts |
| Keep the sensor-fabricated liveness process duplex while an armed source is tracked | Leave it input-only | A URL-less browser candidate must keep resolving during recording so the monitor keeps tracking the armed source |

<!-- /ANCHOR:architecture -->
---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

### Phase 0: Characterization and failing tests
- [x] Trace the live start and end paths in the app sources
- [x] Run the two read-only probes (CoreAudio process objects, accessibility document probe)
- [x] Write the new and appended tests and register the suite in `scripts/gate-config.sh`
- [x] Run the full gate cold on the tests-only tree and capture the fail-before log

### Phase 1: End signal reader fix
- [x] Remember source clients observed running input and read their disappearance as released
- [x] Clear the memory in `reset()` and keep never-observed clients reading unknown
- [x] Verify `MeetingEndSignalReaderTests` passes

### Phase 2: End policy room-gone fix, removed in round 4
- [x] Add the room-gone end path in `MeetingCallEndPolicy.decide` (round 1)
- [x] Verify the room-gone tests pass and the guards still pass (rounds 1 to 3)
- [x] Remove the room-gone end path, the accessibility tab walk and their tests under ADR-001 (round 4), restoring the pre-lane policy and collector

### Phase 3: Candidate resolver duplex fix
- [x] Require `isRunningOutput` for URL-less browser candidates
- [x] Make the sensor-fabricated liveness process duplex while an armed source is tracked
- [x] Update the five pinned resolver fixtures from input-only to duplex
- [x] Verify `MeetingCandidateResolverTests` passes

### Phase 4: Verification and records
- [ ] Build through `scripts/app.sh` and confirm the ok line
- [x] Run the full gate twice from the final tree, zero failures, equal counts
- [x] Run the document, catalog, playbook and screenshot checkers
- [ ] Fill the acceptance and summary records, validate strict, commit, write the lane summary

### Phase 5: Fourth review round (r126c) and the operator decision
- [x] Remove the standalone room-gone end, the accessibility tab walk, the all-tab ScriptingBridge enumeration and their probes and tests under ADR-001, restoring the pre-lane policy, collector and collector tests
- [x] Apply the episode gate to full discovery only and bound the re-acquire enumeration to a 30 second recovery window per stale entry
- [x] Key liveness and re-acquisition on `ProcessIdentity` with the proc_pidinfo start time, and merge a re-acquired activity only on bundle and start time match
- [x] Make `MeetingEndSignalReader` an actor and replace the inline-reset test with a suspended-probe reset from a separate task
- [x] Add the default-wiring tests that read the real collector paths
- [x] Rebuild, run the full gate twice, re-run the checkers and strict validation, and rewrite the lane summary

### Phase 6: Fifth review round (r126d)
- [x] Gate only the full discovery attribution on prompt suppression, with a policy test and a service-level test
- [x] Rewrite the orphaned room-gone test and the catalog line
- [x] Read the kernel answer for an unreadable pid and compare the app where a start time is missing
- [x] Make the default-wiring tests assert on a synthetic object and on an independent host read
- [x] Order the stop cleanup against start, stop and mode changes, with tests that land inside the suspension
- [x] Prove each fix by reverting it, build, gate twice, re-run the checkers and strict validation

<!-- /ANCHOR:phases -->
---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Reader memory, release timer, room-gone end, resolver duplex guard | Swift Testing suites `MeetingEndSignalReaderTests`, `MeetingCallEndPolicyTests`, `MeetingCandidateResolverTests` |
| Fail-before | The 8 target tests fail on the unfixed tree with 20 issues, the 6 guards pass on both trees | Full gate on the tests-only tree, log `gate-failbefore2.log` |
| Regression | The whole filtered suite, 3954 tests in 342 suites, twice with equal counts | `gate.sh` with the lane cache, logs `gate-round5-code2-1.log`, `gate-round5-code2-2.log` |
| Build | Release build, signing, markers, settings and Shortcuts verification | `scripts/app.sh build`, log `build-round5.log` |
| Manual | Meet in Chrome, Arc and Safari, a false start tab and a Slack huddle, start and end | Playbook scenarios MUE-063 and MUE-254, operator run |

<!-- /ANCHOR:testing -->
---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 067-call-end-detection | Predecessor packet | Landed at 63d3cd60 and e45069f2 | The reader and policy this packet edits would not exist |
| Shared build slot (`.slot-a` or `.slot-b`) | Environment | Held `.slot-b` for every heavy step | Build and gate waits |
| Signing identity for `scripts/app.sh build` | Environment | Present on this Mac | The build refuses before any change |
| Live call capture on a fresh install | Operator | Open, named in spec.md section 10 | The no-start-prompt symptom stays unfixable without it |

<!-- /ANCHOR:dependencies -->
---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A false end during a live call, a stop the operator did not want, or a missed start prompt that the duplex gate causes.
- **Procedure**: Revert the fix commits on `w126` (they are separate commits, so each fix reverts alone). The tests revert with them. Reverting the round-4 removal commit restores the room-gone end only together with its review-round hardening, and ADR-001 records why that path stays dropped unless the operator decides otherwise. No settings key, schema or folder changed, so no data rollback exists. The grace period, the live read that cancels a release and the post-stop Undo are the in-app mitigations while a revert is prepared.

<!-- /ANCHOR:rollback -->
---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Phase 0 (characterize + fail-before gate) ──> Phase 1 (reader) ──┐
                                               Phase 2 (policy) ──┼──> Phase 4 (verify + records)
                                               Phase 3 (resolver) ─┘
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Phase 0 | None | Phases 1 to 3 (fixes land only after fail-before evidence) |
| Phase 1 | Phase 0 | Phase 4 |
| Phase 2 | Phase 0 | Phase 4 |
| Phase 3 | Phase 0 | Phase 4 |
| Phase 4 | Phases 1 to 3 | Packet closure |

<!-- /ANCHOR:phase-deps -->
---
