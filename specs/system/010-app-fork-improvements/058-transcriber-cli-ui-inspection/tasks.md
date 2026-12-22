---
title: "Tasks: Phase 58: transcriber-cli-ui-inspection"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber cli ui inspection tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 58: transcriber-cli-ui-inspection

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

`C` is the clone `~/transcriber-recovery/058`. `W` is the work folder `~/transcriber-recovery/058-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone and seed the cache from the 056 SwiftPM cache. Verify: `swift build --product transcriber-cli` prints `Build of product 'transcriber-cli' complete!`.
- [x] T002 Find the CLI to app channel. Verify: the dictionary and speaker relays observe distributed notices posted with `deliverImmediately`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Shared types, gate and parsing (`transcriber-core/ui-inspection.swift`).
- [x] T011 In-app server and inspector (`native-app/ui-inspection-server.swift`), started in `app-delegate.swift`.
- [x] T012 Commands and client (`transcriber-cli/ui-command.swift`), registered in `cli.swift`.
- [x] T013 Tests (`ui-inspection-tests.swift`) and the suite in `scripts/fork.sh`. Verify: the suite alone prints `16 tests in 1 suite passed`. Evidence: 16 tests at the hand-back, review round 1 added two more and the suite holds 18 `@Test` cases at HEAD (`app/native/tests/transcriber-tests/ui-inspection-tests.swift:48-370`), listed at `scripts/fork.sh:334`.
- [x] T014 Registries: `features.tsv`, `markers.json`, `fork-delta.txt`; five shifted app-delegate anchors moved.
- [x] T015 App catalog entry and MUE-270 scenario; root catalog entry and IMP-005 scenario; `references/cli-capabilities.md`; CLI README, app README, ARCHITECTURE, root README counts, user guide; both changelogs.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/loop/gate1.log` and `W/loop/gate2.log` print gate 1 `Test run with 2115 tests in 195 suites failed after 376.669 seconds with 19 issues.` in 7 load-flake suites, all passing alone in `loop/gate1-flakes.log` (190 tests in 7 suites passed); gate 2 `Test run with 2115 tests in 195 suites failed after 98.263 seconds with 7 issues.` in 3 load-flake suites, all passing alone in `loop/gate2-flakes.log` (72 tests in 3 suites passed).
- [x] T031 `fork.sh build`. Verify: `W/build.log` prints `ok    .../transcriber-fork-recovery-058/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 41 with the same findings as the base, playbook 0, convention 0; sk-doc playbook validator PASS for both playbooks.
- [x] T033 Write `scratch/058.patch`. Verify: `git apply --check` on a clean `d81a564` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`.
- Predecessor: `../056-raycast-models-list/`.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-006)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the base commit and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile; the convention checker reports 0
- [x] CHK-011 [P0] `UIInspectionTests` passes in both final gates
- [x] CHK-012 [P1] No packet or task id in a code comment, no em dash added
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate ran twice from the final tree
- [x] CHK-022 [P1] Edge cases: gate off, wrong bundle id, a second reply, a bad reply path, an existing snapshot file, no reply within the timeout
- [ ] CHK-023 [P2] Live run against the installed app: not done, launching Skilled Transcriber is barred, MUE-270 and IMP-005 describe it. Operator item: run MUE-270 on a fixed dev lane (`TranscriberDevB`, `com.skilled.transcriber.dev.b`) and IMP-005 after switching UI inspection on with `defaults write` and relaunching, and record it unticked in `scratch/user-check.txt` (listed in `implementation-summary.md`)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; fixtures only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] Off by default; replies never travel in a notice; no port opens
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalogs, playbooks, CLI reference, READMEs, user guide and changelogs follow the change
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-18. CHK-023 is the one open P2 box and is an operator item.
<!-- /ANCHOR:summary -->
