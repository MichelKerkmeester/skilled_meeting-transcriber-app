---
title: "Tasks: Phase 55: raycast-dictionary-list"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast dictionary list tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 55: raycast-dictionary-list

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

`C` is the clone `~/transcriber-recovery/055`. `W` is the work folder `~/transcriber-recovery/055-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `40385e5` into C and seed the cache from the 052 SwiftPM cache. Verify: `git -C C log --oneline -1` prints `40385e5`.
- [x] T002 Render the clean tree. Verify: `W/render-before.log` prints `wrote 108 pictures` and `render exit=0`.
- [x] T003 Checker baseline on the clean checkout `~/transcriber-recovery/055-base`. Verify: `W/anchors-base.txt` ends in `violations=42`.
- [x] T004 Render the four option 2A states of the decisions page with headless Chrome. Verify: `W/mock/mock-{default,editing,actions,bulk}.png` exist.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 List logic (`dictionary-list-layout.swift`).
- [x] T011 The view as a Raycast list with the inline editor, panel, action bar and bulk bar (`dictionary-view.swift`).
- [x] T012 Dead bar and tags cell removed, open state and controller edits added (`dictionary-browser-views.swift`, `dictionary-browser.swift`).
- [x] T013 Tests (`dictionary-list-layout-tests.swift`) and four render pages plus the parts gallery (`screenshot-reference-render-tests.swift`).
- [x] T014 Catalog, playbook and user guide by hand; anchors moved only where this change shifted them.
- [x] T015 Screenshots: 17, 17b, 17c, 17d, 18 and `dictionary-parts` copied; index and contact sheet updated.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate1.log` and `W/gate2.log` print `Test run with 2096 tests in 194 suites`; the failing load-flake suites pass alone in `W/gate1-flakes.log` and `W/gate2-flakes.log`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line.
- [x] T032 Checkers. Verify: anchors 42 with the same findings as `40385e5`, playbook 0, convention 21 and 0.
- [x] T033 Redraw and review. Verify: `W/render-after.log` prints `wrote 111 pictures`.
- [x] T034 Write `scratch/055.patch`. Verify: `git apply --check` on a clean `40385e5` exits 0.
- [x] T040 Apply the review fixes in `review.md`: caret-only fields, Command-K while editing, keyboard marking, select all shown, the should-fix list, `mapping.md`. Verify: `DictionaryBrowserTests` and `UIPolishConventionTests` pass (`W/r-target.log`, 32 tests in 2 suites).
- [x] T041 Rebase onto `d81a564`, render, align catalog, playbook, README and the app changelog. Verify: `W/render-after-r.log` prints `wrote 117 pictures`; checkers equal the `85782c0` baseline.
- [x] T042 Write `scratch/055.patch` against `d81a564`. Verify: `git apply --check` on a clean `d81a564` exits 0 (47 files).
- [x] T044 Loop round 1: fix P1-1 to P1-4 and the cheap minors, render, build last, gate twice with the loop runner. Verify: `W/loop/r1-gate2.log` passes clean; `node-check.sh design 055` prints OK.
- [x] T043 Build and gate twice on the rebased tree with the loop runner. Verify: `W/loop/build.log` prints the `ok` line; `W/loop/gate1.log` and `W/loop/gate2.log` ran 2107 tests in 194 suites and failed only in load-timing suites, which pass in `W/loop/gate1-flakes.log` and `W/loop/gate2-flakes.log`; `node-check.sh seed 055` prints OK.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Summary and differences: `implementation-summary.md`.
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

- [x] CHK-010 [P0] Sources and tests compile; the convention checker reports 21 and 0, as at baseline
- [x] CHK-011 [P0] The changed suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree
- [x] CHK-022 [P1] Edge cases: an empty dictionary, a stale tag filter, an unchanged or empty edit, an unknown duplicate id, a clamped bulk threshold, keys while editing
- [x] CHK-023 [P1] The four states reviewed beside the mock
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; fixtures only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook and user guide follow the change
- [x] CHK-042 [P2] What does not match yet is listed in the summary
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

**Verification Date**: 2026-12-12
<!-- /ANCHOR:summary -->
