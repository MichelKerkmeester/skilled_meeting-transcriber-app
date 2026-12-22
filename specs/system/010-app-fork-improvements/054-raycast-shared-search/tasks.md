---
title: "Tasks: Phase 54: raycast-shared-search"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast shared search tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 54: raycast-shared-search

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

`C` is the clone `~/transcriber-recovery/054`. `W` is the work folder `~/transcriber-recovery/054-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `d81a564` into C, later rebased onto `e04239f`, then `b659f56` and then `9d42410`, and seed the cache from a SwiftPM cache with a matching `Package.resolved`. Verify: `git -C C log --oneline -3` shows three local work commits on `9d42410`.
- [x] T002 Render the clean tree. Verify: `W/render-before.log` ends in `render exit=0`.
- [x] T003 Take the checker baseline on a clean export of `9d42410`. Verify: `W/checkers-base-9d42410.txt` shows anchors 7, playbook 0, convention 21 and 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Shared bar: `TranscriberSearchBar`, `TranscriberSearchField`, `TranscriberSearchFieldLogic`, `TranscriberMatchCount` (`search-bar.swift`).
- [x] T011 Counting and excerpts from FTS5 match marks (`global-search-match-text.swift`, `global-search-index.swift`, `global-search-service.swift`, `global-search-worker.swift`).
- [x] T012 Store counts for the activity lists and people (`dictation-store.swift`, `storage-models.swift`).
- [x] T013 Global search overlay with the opacity fade, sort by matches and people counts (`global-search-panel.swift`, `global-search-layout.swift`, `dashboard-root-view.swift`, `list-keyboard.swift`, `controller.swift`).
- [x] T014 Adoption on Meetings, the meetings column, Timeline, Dictations, People, Settings and the Chat index; counts in the Meetings, Timeline and Dictations rows.
- [x] T015 Tests: `GlobalSearchMatchTextTests` and `TranscriberSearchBarTests`, both added to `TEST_FILTERS` in `scripts/fork.sh`.
- [x] T016 Records: catalog, playbook, `USER-GUIDE.md`, the source READMEs and the changelog bullets in `transcriber-app/changelog/v0.8.6-fork.1.md`.
- [x] T017 Screenshots: six new or redrawn panel and list shots, index and contact sheet.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Full reference render from the final tree. Verify: `W/render-final3.log` prints `wrote 123 pictures` and `render exit=0`; all 123 match the repo copies pixel for pixel.
- [x] T031 Screenshot set. Verify: `W/checkset.txt` ends in `RESULT: PASS`.
- [x] T032 Checkers. Verify: anchors 7, playbook 0, convention 21 and 0.
- [x] T033 `fork.sh build` last from the final tree. Verify: `W/loop/build.log` prints the `ok` line.
- [x] T034 Write `scratch/054.patch`. Verify: `git apply --check` on a clean export of main exits 0.
- [x] T035 Gate twice with the loop gate runner. Verify: `W/loop/gate1.log` and `W/loop/gate2.log` pass, flakes rerun alone.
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
- Predecessor: `../053-raycast-background-tint/`.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-008)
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
- [x] CHK-022 [P1] Edge cases: an empty query, a query with no match, a match only in attendee lines, one match, Reduce Motion
- [x] CHK-023 [P1] Panel and two list screens viewed beside the mockup
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; renders use fixture data only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog and playbook follow the change
- [x] CHK-042 [P2] What does not match yet is listed in the summary
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder and the loop node folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-13
<!-- /ANCHOR:summary -->
