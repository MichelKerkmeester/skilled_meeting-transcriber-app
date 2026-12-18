---
title: "Implementation Plan: Phase 85: gate-test-diet"
description: "Fix the fork gate's four flaky tests at the source, remove real waiting and overengineered checks, keep every failure mode covered and give each source tree its own build cache. Proven by the four flaky suites, two full gate runs at normal priority, the build and the hidden install."
trigger_phrases:
  - "gate test diet plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 85: gate-test-diet

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, bash |
| **Framework** | Swift Testing, Foundation distributed notifications, AppKit main run loop |
| **Storage** | None |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
The plan implements all eight proposals of `scratch/report.md` as one phase before q074 moves the test files. The four flaky suites get deterministic seams: a relay subscription seam, a `Poster` seam for the live write environment, a normal priority stdin writer in the hook runner and a fake clock and timer for `StreamingVadController`. The speaker cross-process suite moves onto `CapturingDistributedCenter`. `scripts/fork.sh` keeps one build cache per source tree. The report's overengineered checks go, and a named surviving test or recorded tripwire holds each removed test's real failure mode. Proposal 5 is a stopgap second serial run. Decide from the report and the final results whether it is still needed once proposals 1, 2 and 6 land. The investigation ran on Opus medium by the operator's explicit request, an exception to D10 for that investigation only. All implementation goes to DeepSeek workers per D10.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met. Evidence: the four flaky suites pass, both full gate runs and the build line are recorded in `implementation-summary.md` Verification, and the recC lane run on 2026-12-18 printed `RESULT: PASSED`. This Level 1 packet has no `acceptance-criteria.md`, so its criteria are the spec success criteria SC-001 to SC-004.
- [x] `gate.sh` twice at normal priority ends `gate exit=0`, and `fork.sh build` ends with `ok`. Historical evidence at head `57b00d0`: both gate runs passed on the first try with 2320 tests in 213 suites and `gate exit=0`, and the build printed its `ok` line with `build exit=0` (`implementation-summary.md` Verification row). A fresh gate and build at current HEAD remain an operator item.
- [ ] Hidden install passes after the no-recording check, because proposal 3 changes the app. Operator item: `scratch/install.log` records the hidden install of 2026-12-16-2215, and the separate no-recording check output is not kept in this checkout, so the box stays unticked.
- [x] Test count delta stated and docs updated (spec/plan/tasks and `implementation-summary.md`). Evidence: `implementation-summary.md` Test count delta states 2321 before to 2320 after with two tests added and three deleted, and the packet records are closed in the recC lane.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Deterministic test seams over wall-clock waits, with named surviving coverage for each removed check

### Key Components
- **`DictionaryExternalChangeRelay` seam**: `sources/muesli-native-app/dictionary-external-change-relay.swift:22-31`. The test captures the registered handler and calls it directly.
- **`DictionaryWriteEnvironment.live` `Poster` seam**: `sources/muesli-cli/dictionary-command.swift:392`. `RecordingPoster` pins the live notice.
- **`MeetingHookRunner` stdin writer**: `sources/muesli-native-app/meeting-hook-runner.swift:172-189`. Normal priority and still asynchronous.
- **`StreamingVadController` injected clock and timer**: `sources/muesli-native-app/streaming-vad-controller.swift:83-191, 253-269`, using the pattern at `tests/muesli-tests/computer-use-settings-tests.swift:663`.
- **`CapturingDistributedCenter`**: `tests/muesli-tests/speaker-cross-process-tests.swift:225`. Drives speaker notices without the system bus.
- **`scripts/fork.sh` per-tree cache**: the `CACHE` at line 48. The gate runner `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` reads `TEST_FILTERS` from `scripts/fork.sh` and runs tests on `${cache}/spm/test`.

### Data Flow
Tests build their systems with fakes. Relay tests capture the registered observer block and invoke it. VAD tests fire the fake timer and step the fake clock. Speaker tests hand the captured center the notice. Hook tests read the payload from a passed-in timeout. The gate runs the same filters and may run the timing-sensitive suites once more in a second serial pass on the same scratch path. `fork.sh` names one cache per source tree.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Focused first: `swift test --filter 'MeetingHookRunnerTests|DictionaryExternalChangeTests|DictionaryCLIWriteTests|StreamingVadControllerTests|SpeakerCrossProcessTests'`. Then the full gate runs twice at normal priority through `specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh`. Record the test count delta against the baseline. Run `bash scripts/fork.sh build` and check for `ok`. Finish with the hidden install after the no-recording check. No tests were run for this planning packet.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- The investigation report at `085-gate-test-diet/scratch/report.md`
- D3 of `goal.md`: any new suite this phase adds gets its test filter in `scripts/fork.sh`
- D10 of `goal.md`: implementation goes to DeepSeek V4.1 Flash high or max via cli-opencode on opencode-go. The Opus medium investigation is the operator's explicit exception for that investigation only
- q074 (`074-flatten-app-layout`) runs after this phase, because it moves the test files
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a broken gate, a hook timeout in the installed app or a lost guard. Revert the fork commit and reinstall the previous app from the dated backup that `fork.sh install` prints. If only proposal 3 causes the problem, restore the `.utility` stdin write alone and keep the test fixes.
<!-- /ANCHOR:rollback -->

---
