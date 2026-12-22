---
title: "Tasks: Phase 63: transcript-bubbles"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "transcript bubbles tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 63: transcript-bubbles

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

`C` is the clone `~/transcriber-recovery/tr`. `W` is the work folder `~/transcriber-recovery/tr-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone main into C on branch `transcript-bubbles`. Verify: `git -C C log --oneline -1` printed `db2ba09` before the change.
- [x] T002 Baseline build of the clean clone. Verify: `W/build0.log` ends `Build complete!` and `exit=0`.
- [x] T003 Warm the gate cache's test build. Verify: `W/warm-test.log` ends `exit=0`.
- [x] T004 Read upstream's original transcript bubble in `fad49d6`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Turn splitter (`transcript-turns.swift`).
- [x] T011 Shared bubble surface and copy button; the live bubble draws through them (`transcript-bubble.swift`, `live-transcript-view.swift`).
- [x] T012 Speaker chip over the existing picker (`meeting-speaker-assignment-view.swift`).
- [x] T013 Finished bubble, turns in the transcript view, citation mapping, processing tabs and find rule (`meeting-detail-view.swift`, `meeting-detail-chrome.swift`, `transcript-pending-view.swift`).
- [x] T014 Tests and `TEST_FILTERS` (`transcript-turns-tests.swift`, `meeting-detail-chrome-tests.swift`, `scripts/fork.sh`).
- [x] T015 Render shots: `05`, `10`, new `10b` and the `transcript-bubbles` component (`screenshot-reference-render-tests.swift`).
- [x] T016 Catalog, playbook (every step that named the old "Who is this…" menu), user guide and the pending changelog.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Targeted suites. Verify: `W/unit1.log` ran 69 tests in 9 suites; its one failure was a wrong fixture in the new citation test, fixed before the gates.
- [x] T031 Full render and base comparison. Verify: `W/render-full.log` prints `wrote 144 pictures` and `render exit=0`; the base render in `~/transcriber-recovery/tr-render-base` shows the live bubble and the notes page pixel-identical.
- [x] T032 Screenshot set. Verify: `W/check_set.log` prints `pngs=144` and `RESULT: PASS`.
- [x] T033 `nice -n 10 swift build`. Verify: `W/build2.log` ends `Build complete!`, exit 0.
- [x] T034 Gate twice. Verify: `W/gate1.log` and `W/gate2.log` end `gate exit=0`, 2278 tests in 208 suites passed.
- [x] T035 Commit locally and write the patch. Verify: `git apply --cached --check` on a temp index of `db2ba09` exits 0.
- [x] T036 Release build last. Verify: `W/release-build.log` prints the `ok` line.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-007)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: main `db2ba09` and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile; `UIPolishConventionTests` pass in both gates
- [x] CHK-011 [P0] The changed suites pass in both gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree
- [x] CHK-022 [P1] Edge cases: no label, a colon in speech, a lone mid-line name, untimestamped names, particles, a missing line, 1,500 turns
- [x] CHK-023 [P1] The renders were viewed
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; fixtures use invented names only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; the running app was not touched and no screen was captured
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook, user guide and changelog follow the change
- [x] CHK-042 [P2] What stays open is listed in the summary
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
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-14
<!-- /ANCHOR:summary -->
