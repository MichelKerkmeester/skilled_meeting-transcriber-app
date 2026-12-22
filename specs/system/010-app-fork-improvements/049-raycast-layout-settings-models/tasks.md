---
title: "Tasks: Phase 49: raycast-layout-settings-models"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout settings models tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 49: raycast-layout-settings-models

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

`C` is the clone `~/transcriber-recovery/049`. `W` is the work folder `~/transcriber-recovery/049-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `31e36ad` (later rebased to `4391285`) into C and seed the cache from the 048 SwiftPM cache (matching `Package.resolved`). Verify: the compile prints `compile exit=0`.
- [x] T002 Render the clean tree. Verify: `W/render-before.log` shows head `31e36ad` and `render exit=0`.
- [x] T003 Take the checker baseline on a clean export of `31e36ad`. Verify: `W/anchors-base.txt` ends in `violations=42`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Form style for the shared settings pieces, additive (`settings-row-layout.swift`, `setting-control.swift`).
- [x] T011 Page layout, section list and search (`settings-section-list.swift`, `app-state.swift`).
- [x] T012 Settings panes in the form: groups, hairlines, the sync, permission, storage and data rows, the search scroll (`settings-view.swift`, `local-storage-usage-view.swift`, `time-turner-settings-view.swift`).
- [x] T013 Models in the page layout with form groups (`models-view.swift`).
- [x] T014 Tests (`settings-section-list-tests.swift`, `window-appearance-tests.swift`, full heights in `screenshot-reference-render-tests.swift`) and the two suites in `scripts/fork.sh`.
- [x] T015 Catalog and playbook by hand; anchors moved only where this change shifted them.
- [x] T016 Screenshots: 20 redrawn pictures copied (three new narrow shots), index and contact sheet updated.
- [x] T017 Review fixes: full row-label index with a source test, 12 point warnings, section menu under a 320 point form, Cotypist from `settingsModelAvailability`, sentence-case headings, bounded Quill reason, mini switch ledger row.
- [x] T018 Harness: fixture calendars through `CalendarReader` and a pinned English (Europe) locale.
- [x] T019 Type and spacing decision B: 14 point labels, 11 point semibold headings, 46 point rows, 18 point heading spacing.
- [x] T020 Search bar: the Meetings recipe (`transcriberField` bare, `transcriberListSearchBar()`, `TranscriberScopeChipLabel`), no new variant.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate6.log` and `W/gate7.log` print `Test run with 2089 tests in 194 suites passed` on `4391285`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42 with the same findings as `4391285`, playbook 0, convention 21 and 0.
- [x] T033 Redraw and review. Verify: `W/render-after12.log` prints `wrote 108 pictures`, identical to `after11` apart from the nondeterministic `23-about-full`.
- [x] T034 Write `scratch/049.patch`. Verify: `git apply --check` on a clean `4391285` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Comparisons: `audit.md`.
- Predecessor: `../047-raycast-layout-fidelity/`.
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
- [x] CHK-022 [P1] Edge cases: an empty and an unmatched query, a hidden category, a stacked bounded control, a switch that never stacks, both sides of 540 points
- [x] CHK-023 [P1] Pictures reviewed beside the mockup for all ten screens
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; the one picture that shows this Mac's calendar names (28 full) was not recopied, see `audit.md`
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog and playbook follow the change
- [x] CHK-042 [P2] What does not match yet is listed in the summary and the audit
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
