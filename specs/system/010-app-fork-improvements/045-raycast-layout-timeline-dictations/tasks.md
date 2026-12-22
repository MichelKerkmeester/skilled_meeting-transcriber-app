---
title: "Tasks: Phase 45: raycast-layout-timeline-dictations"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout timeline dictations tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 45: raycast-layout-timeline-dictations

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

`C` is the clone `~/transcriber-recovery/045`. `W` is the work folder `~/transcriber-recovery/045-work` with its render script, gate logs, renders and build log.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the nested repo at `b7ab1e9` into C and a clean copy into `~/transcriber-recovery/045-base`; use the cache `~/Library/Caches/transcriber-fork-recovery-045`. Verify: `W/gate-baseline.log` prints `2012 tests in 180 suites passed`.
- [x] T002 Take the checker baseline on the unchanged tree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Write the pure seams and four suites, registered in `TEST_FILTERS` (`activity-list-layout.swift`, `activity-list-layout-tests.swift`, `scripts/fork.sh`). Verify: the focused run passes once the expected short time reads `9:53`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Shared list model, row view, details and panel overlay (`activity-list-components.swift`).
- [x] T011 Timeline as a keyboard list; the old meeting, Cotypist and Quill rows removed (`timeline-view.swift`).
- [x] T012 Dictations as a keyboard list with its own search; the old row replaced by the details view (`dictations-view.swift`, `dictation-row-view.swift`).
- [x] T013 Leading time on the row, the bar notice, Return in the menu check, the bottom edge, the compact sync card (`list-components.swift`, `meetings-list-layout.swift`, `dashboard-root-view.swift`, `iphone-bridge-card.swift`).
- [x] T014 Paste to the front app and the dictation search (`controller.swift`).
- [x] T015 Screenshot fixtures, three new shots and two new galleries (`screenshot-reference-render-tests.swift`).
- [x] T016 Catalog: Timeline and Dictations history rewritten with the new origin, the root catalog and nine more entries edited, two origin rows added, anchors repointed; 12 catalog files in all.
- [x] T017 Playbook: MUE-143 and MUE-015 rewritten and the delete, tag and header steps of other scenarios updated, 46 files of them by one reviewed replacement pass; index summaries synced; 51 playbook files in all.
- [x] T018 Design reference, user guide, source and test READMEs, fork README, features, markers, fork delta, screenshot indexes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `gate-final1.log` and `gate-final2.log` print `2034 tests in 184 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build2.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42 with the baseline findings, playbook 0 (269 for 269), convention 21 and 0, as at baseline.
- [x] T033 Redraw the set and review the changed shots. Verify: `W/render2.log` prints `wrote 103 pictures`.
- [x] T034 Write `scratch/045.patch`. Verify: `git apply --check` on the clean `b7ab1e9` exits 0.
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
- Predecessor: `../044-raycast-layout-meeting-detail/`.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-008)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the base commit and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile in the gate and the release build; the convention checker reports the same 21 findings for the sources and 0 for the tests, as at baseline
- [x] CHK-011 [P0] The four new suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree; of the 1873 baseline test names only the bottom edge test is missing, because its title changed with its expectation
- [x] CHK-022 [P1] Edge cases: each row kind, empty text, an empty list, Escape order, the composer editor, Command-Return from the search field, a Return key equivalent in a menu, singular figures, a saved dismissal, Skilled Transcriber itself in front
- [x] CHK-023 [P1] Pictures reviewed: Timeline, its panel, Dictations, its panel, the sync notice, the empty Dictations page, the dictation row, action bar and stats line galleries
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, private path or real person in the code, docs or pictures; fixtures are invented and the render uses a temporary home
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook, fork records, design reference, user guide and READMEs follow the change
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
