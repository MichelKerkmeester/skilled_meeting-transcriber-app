---
title: "Tasks: Phase 46: raycast-layout-search-sidebar"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout search sidebar tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 46: raycast-layout-search-sidebar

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

`C` is the clone `~/transcriber-recovery/046`. `W` is the work folder `~/transcriber-recovery/046-work` with its render script, set check, gate logs, renders and build log.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the nested repo at `d5120de` into C and a clean copy into `~/transcriber-recovery/046-base`; use the cache `~/Library/Caches/transcriber-fork-recovery-046`. Verify: `W/gate-baseline.log` prints `2034 tests in 184 suites passed`.
- [x] T002 Take the checker baseline on the clean tree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Write the pure seams and five suites, registered in `TEST_FILTERS` (`global-search-layout.swift`, `sidebar-order.swift`, `global-search-layout-tests.swift`, `sidebar-layout-tests.swift`, `scripts/fork.sh`). Verify: `W/gate-new2.log` prints `81 tests in 11 suites passed`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Search panel: scope menu, one-line result and person rows, action bar, action panel and its keys, caret back to the field (`global-search-panel.swift`, `list-components.swift`).
- [x] T011 Sidebar: sections, 32 point rows, Search row, count and hover key, tooltips, drops and moves within a section (`sidebar-view.swift`, `sidebar-order.swift`).
- [x] T012 View menu from `SidebarShortcuts` and the route it calls (`app-delegate.swift`, `controller.swift`).
- [x] T013 Gray New tag (`new-feature-badge.swift`).
- [x] T014 Screenshot fixtures: 46 at the panel's size, 46b and 46c new (`screenshot-reference-render-tests.swift`).
- [x] T015 Catalog: global search, sidebar, sidebar order, app menus, people directory and the root catalog edited, four fork rows added, anchors repointed; 10 catalog files.
- [x] T016 Playbook: global search, search results, sidebar, sidebar order, app menus and meetings search scenarios, and the MUE-211 summary; 7 playbook files.
- [x] T017 Design reference and its page, user guide, source and test READMEs, fork README, features, markers, fork delta, screenshot indexes and contact sheet.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate-final1.log` and `W/gate-final2.log` print `2051 tests in 189 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42 with the baseline findings, playbook 0 (269 for 269), convention 21 with the baseline findings and 0.
- [x] T033 Redraw the set, compare it with a render of `d5120de`, copy the changed shots. Verify: `W/render2.log` prints `wrote 105 pictures`; the set check prints `RESULT: PASS`.
- [x] T034 Write `scratch/046.patch`. Verify: `git apply --check` on the clean `d5120de` exits 0.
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
- Predecessor: `../045-raycast-layout-timeline-dictations/`.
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
- [x] CHK-011 [P0] The five new suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree; none of the 2030 baseline test names is missing
- [x] CHK-022 [P1] Edge cases: an untitled result, text-only screen history, the 100 cap, a person with more meetings, a preview that cannot copy, the People list without dates, a keyless sidebar row, a zero count, a cross-section drop
- [x] CHK-023 [P1] Pictures reviewed: 46, 46b, 46c, the sidebar component and the Timeline screen with the sidebar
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
