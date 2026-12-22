---
title: "Tasks: Phase 42: auto-record-calendar-calls"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "auto record calendar calls tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 42: auto-record-calendar-calls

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

`C` is the clone `~/transcriber-recovery/042`. `W` is the work folder `~/transcriber-recovery/042-work` with the gate and build logs. The gate script is `~/transcriber-recovery/039-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=~/Library/Caches/transcriber-fork-recovery-042`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the nested repo at `250fa18` into C. Verify: `git -C C rev-parse --short HEAD` prints `250fa18`.
- [x] T002 Read both auto-record paths, `matchingCalendarEvent(for:)`, the resolver's calendar branches and the browser lists; read Aside's `scripting.sdef`. Verify: the dictionary has `window`, `active tab` (`acTa`) and tab `URL`, as Chrome does.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Write the tests first in `meeting-notification-controller-tests.swift`, `google-calendar-tests.swift` and `meeting-candidate-resolver-tests.swift`. Verify: `W/red-tests-first.log` (the three suites over the `250fa18` sources) fails to build with no member `shouldAutoRecordDetectedCall`, no member `recordDetectedCall` and extra argument `detectedCallMatchesEvent`.
- [x] T011 Add `recordDetectedCall` and `shouldAutoRecordDetectedCall` (`scheduled-meeting-notification-policy.swift`).
- [x] T012 Wire both auto-record paths to the policy, with one attempt per detected session and a prompt fallback (`controller.swift`).
- [x] T013 Add `at.studio.AsideBrowser` to the detector, resolver, ScriptingBridge and mute option lists.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate-1.log` and `W/gate-2.log` print `Test run with 1961 tests in 167 suites passed`.
- [x] T031 `fork.sh build` with the 042 cache. Verify: `W/build.log` prints the `ok` line.
- [x] T032 Write `scratch/042.patch` and check it on a fresh `250fa18` checkout. Verify: `git apply --check` exits 0.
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
- Sibling: `../041-raycast-full-look/` and the concurrent theme work, whose files this patch avoids.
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

A blocked task stays `[B]` with the reason and the evidence beside it.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-006)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the 042 cache, the shared gate script, the theme clone to stay clear of
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile in the gate build and the release build
- [x] CHK-011 [P0] The new tests fail to build on the old sources and pass after
- [x] CHK-012 [P1] No em dash in the patch; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice with 1961 tests in 167 suites, the baseline 1958 plus 3 added tests
- [x] CHK-022 [P1] Edge cases: toggle off, no matching room, platform listed, recording running, attempt used, calendar prompt up, event ended
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, private path, real person or meeting content in code or docs; test rooms are invented
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] Aside URL reading uses the existing Automation consent path; a denied probe invents no meeting
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P2] No toggle description added: the row has none, and its file belongs to the theme work
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`; the red worktree and the apply-check clone were removed
- [x] CHK-051 [P1] The nested repo working tree is untouched apart from this ignored packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 7 | 7/7 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
