---
title: "Tasks: Phase 56: raycast-models-list"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast models list tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 56: raycast-models-list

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

`C` and `W` are the original hand-off clone and work folder labels, both outside this repository. At HEAD the source lives under `app/`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `40385e5` into C and seed the cache from the 052 SwiftPM cache (matching `Package.resolved`). Verify: the first compile prints `compile exit=0`.
- [x] T002 Render the clean tree from the clean checkout. Verify: `W/render-before.log` ends in `render exit=0`.
- [x] T003 Take the checker baseline on the clean checkout. Verify: `W/anchors-base.txt` ends in `violations=42`.
- [x] T004 Draw the two 3A figures with headless Chrome. Verify: `W/mock/3a-update.png` and `W/mock/3a-downloading.png` exist.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 List logic, rows, chip, glyph and pane pieces (`models-list-layout.swift`).
- [x] T011 Page as list, pane and action bar; entries from the model library; actions for Return, Command-K and the context menu; dialogs (`models-view.swift`).
- [x] T012 Cards into the pane: headers removed, description and facts added, Mist, bordered and coral buttons, live caption pause as one function (`models-view.swift`).
- [x] T013 Original handoff: one Models row and a page search in the section list (`settings-section-list.swift`). Superseded by 093, which replaced the section list with the separate Settings window and its Models tab (`specs/system/010-app-fork-improvements/093-settings-modal/spec.md:45` and `implementation-summary.md:71`).
- [x] T014 Tests (`models-list-layout-tests.swift`, `settings-section-list-tests.swift`) and the suite in `scripts/fork.sh`.
- [x] T015 Render harness: invented model library, first selection, five new Models shots, the two Models full-height shots dropped (`screenshot-reference-render-tests.swift`).
- [x] T016 User guide, catalog, playbook and the Info Blue ledger row; three shifted anchors moved.
- [x] T017 Screenshots: 22 pictures copied (five new), two full-height pictures removed, index and contact sheet updated.
- [x] T018 Review fixes: the Nemotron 3.5 update asks first from the pane, Return, double-click and Command-K ("Update…"); family rows show the variant in use; Apple Speech reads Available in list and pane; the Nemotron notice uses the update notice style with one filled button; the minimum window keeps names and shortens the search and chip; the sidebar Update badge keeps its word; pane buttons stay on one line and wrap as a row; "Paused. Select Download to resume." in all eight places; Info Blue role in `raycast/DESIGN.md`.
- [x] T019 Rebase onto `d81a564`; README, catalog, playbook and the pending app changelog entry aligned.
- [x] T020 Round 1 fixes: an active model with an update keeps its Active mark (`activeUpdate`, "Active, update available" in the pane, test extended); the Nemotron alert's Update is destructive; every catalog and playbook entry that described the old Experimental section, category buttons or the Parakeet Family card rewritten for the list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. The original hand-off records conflicted: `W/loop/r1-gate1.log` and `r1-gate2.log` reported 2106 tests in 195 suites twice while the summary noted neither run was clean. FixB lane at head `c2dbdb47`: both runs printed `Test run with 3179 tests in 290 suites passed`, `gate exit=0`.
- [x] T031 `fork.sh build` from the final tree. The original `W/build3.log` printed the `ok` line. FixB lane at head `c2dbdb47`: build printed `ok` and `build exit=0`.
- [x] T032 Checkers. FixB lane: catalog 147 before and after, playbook 0, convention 55 before and after in this clone, README images `RESULT: PASS`.
- [x] T033 Redraw and review. Original handoff `W/render-r5.log` wrote 117 pictures. FixB lane wrote 219 pictures, copied four pictures changed by the 053 closure and `check_set.py` printed `RESULT: PASS`.
- [x] T034 Write `scratch/056.patch`. Verify: original `git apply --check` on a clean `d81a564` exited 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: fixB closure

- [x] T040 Update `references/user-guide.md:65` and `app/manual-testing-playbook/transcription-models/models-page.md:34-67` to the HEAD row and Settings window Models tab. Verify: playbook checker printed `scenarios=281 entries=281 violations=0`.
- [x] T041 Remove the dead `compactPlaceholder` and `compactScope` fields from `SettingsPageSearch` (`settings-section-list.swift:357-364`) and the compact scope branch from `ModelsView` (`models-view.swift:158-166,298-315`). Verify: grep finds no reference and both gates pass.
- [x] T042 Reconcile the packet records with HEAD, including the four retaken 053 pictures in the shared screenshot library and the external comparison images left as an operator item. Verify: `check_set.py` printed `RESULT: PASS` with 219 linked pictures and `validate.sh --strict` printed `RESULT: PASSED`.
- [x] T043 Build and gate twice at head `c2dbdb47`. Verify: build `ok` with `build exit=0` and both gates printed `Test run with 3179 tests in 290 suites passed`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Comparisons: `audit.md`.
- Predecessor: `../049-raycast-layout-settings-models/`.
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

- [x] CHK-010 [P0] Sources and tests compile. The convention checker holds its clone baseline of 55 with no new violation from this lane. Met: fixB lane build `ok` and convention `violations=55` before and after.
- [x] CHK-011 [P0] The changed suites pass in both final gates. Met: both fixB lane gates passed 3179 tests in 290 suites.
- [x] CHK-012 [P1] No packet or task id in a code comment. Met: the fixB lane Swift edits add no code comment with an id.
- [x] CHK-013 [P1] Comments say why. Met: the fixB lane comments describe the Models search as the Settings tab search and keep the existing code comments.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate ran twice from the final tree and both runs passed. Met: fixB lane gates each printed `Test run with 3179 tests in 290 suites passed` with `gate exit=0` at head `c2dbdb47`.
- [x] CHK-022 [P1] Edge cases: an active model with no files, clamped percents, an empty scope, an unmatched search, a tour step with no row, a model shown in two categories
- [x] CHK-023 [P1] Pictures reviewed beside the mockup for every Models state
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret or real person added; the model library in the pictures is invented through the availability scan
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts. Met: the fixB lane records the clean 3179-test gates and the 219-picture set across the packet and `implementation-summary.md`.
- [x] CHK-041 [P1] User guide, catalog and playbook follow the change. Met: `references/user-guide.md:65` and `app/manual-testing-playbook/transcription-models/models-page.md:34-67` match the HEAD row and Settings tab, and the catalog already describes them.
- [x] CHK-042 [P2] What does not match yet is listed in the summary and the audit. Met: the operator items and remaining differences are in `implementation-summary.md` and `audit.md`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`. Met: original logs stay outside the repository and the fixB lane wrote its logs to the lane temp folder.
- [x] CHK-051 [P1] The tracked changes stay inside the named app source, docs, screenshot and packet paths. Met: the fixB lane changed the Models docs, removed the dead search fields and recorded the shared 053 screenshots.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->
