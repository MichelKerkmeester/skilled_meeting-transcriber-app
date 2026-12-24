---
title: "Tasks: Sidebar, Insights and achievements"
description: "Task list for the sidebar capture control and tree boards, the Insights overview redesign with new chart components and the achievement system that replaces the contribution milestone prompt."
trigger_phrases:
  - "sidebar insights achievements tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Sidebar, Insights and achievements

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the brief, the d1220 and r1221 picks, the sidebar design notes and boards, and the current sidebar, Insights and milestone prompt code. Evidence: scope and open boards in `spec.md` and `implementation-summary.md`.
- [x] T002 Review the uncommitted changes an earlier session left and keep the sidebar tree edits that match the boards. Evidence: kept in commit `8ffc9885`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add chart primitives, roles and metrics, the colour ramp bars, heatmap ink, sparkline and donut chart, stat strip trends and tinted meter, with design system entries. Evidence: commit `769a9046`, `design-system/molecules/sparkline.swift`, `design-system/organisms/donut-chart.swift`.
- [x] T004 Add the achievement model, totals query, ledger, card, gallery and detail, and remove the old milestone prompt path. Evidence: commit `26974639`, `transcriber-core/achievements.swift:11`.
- [x] T005 Redesign the Insights overview: range pop-up and refresh in the overview row, sparklines, donut, tinted meters and quiet-period notice. Evidence: commit `26974639`, `insights-view.swift`.
- [x] T006 Add the sidebar capture control, live pill, Command-N ownership and the tree board changes. Evidence: commit `8ffc9885`, `SidebarCaptureLogic` in `sidebar-view.swift`.
- [x] T007 Add tests for tier math, silent backfill, one celebration per unlock, ledger persistence, Insights rendering, palette, sparklines, quiet notice, donut highlight, capture state and the pinned control. Evidence: `achievement-tests.swift`, `insights-bklit-chart-tests.swift`, `sidebar-layout-tests.swift`, filtered run `scratch/quick5.log` 36 tests in 4 suites passed.
- [x] T008 Update the catalog, playbook, README, user guide and design system docs, and re-point catalog anchors. Evidence: commits `26974639`, `8ffc9885`, `7d280d73`.
- [x] T009 Build the Move and Order boards: destination outline and chip, dwell expansion, picker, result card with Undo and Try again, grip, insertion line and blocked edge. Evidence: commit `f04ba73a`, `FolderOrder` and `FolderDropDelegate` in `sidebar-view.swift`, `moveMeeting` in `controller.swift`, `folder-sections-tests.swift:58` to `:129`.
- [x] T016 Finish the Insights boards: first use, loading, error, quiet period, pinned day, meetings colours, 7 days, pace trend and stacked narrow breakdowns. Evidence: commit `65361603`, `insights-bklit-chart-tests.swift:730` and `:746`.
- [x] T017 Review every new picture against its board and fix what looked wrong. Evidence: commit `5461e03a` and `251253b6`, renders 21i, 21l to 21p and 23n.
- [x] T018 Fix the review of the capture control and the tree: declared drag type, Start meeting while processing, window-wide Command-N, two line pill, tree keys, whole paths and list keys that stay with the sidebar. Evidence: commit `d8e22858`, `sidebar-layout-tests.swift:208`, `folder-sections-tests.swift:130`.
- [x] T019 Keep a celebration waiting until it is answered. Evidence: commit `986c309f`, `achievement-tests.swift:73`.
- [x] T020 Fix the review of the charts: one word scale, one cursor, tooltips inside their card, smoothed equal trends, day count per measure, Escape for a pinned day, Share image with its reason, one name for Start meeting, and the achievement design system entries. Evidence: commit `e5ad959c`, `insights-bklit-chart-tests.swift:730` to `:792`.
- [x] T021 Fix the second review of the sidebar: a page press ends the hold on the list keys, the menu keys open the focused row, rename and delete keep the keyboard in the tree, an outlined rename field, and a mark on a folded row that hides the selected folder. Evidence: commits `2f7f9d67` and `d7ff4722`, `sidebar-layout-tests.swift:253` and `:279`.
- [x] T022 Fix the second review of the charts and the Shortcuts page: tick labels clear of the date pill, a quiet fixture without fresh unlocks, true scopes. Evidence: commits `4bc937a6` and `1dc8b1a1`, `insights-bklit-chart-tests.swift:804` and `:815`, `shortcuts-table-tests.swift:17`.
- [x] T024 Scale Insights text once: type roles in the page and its parts, chart axis size handed over unscaled, and a double-scale ratchet with Insights and its parts at 0. Evidence: `insights-view.swift`, `design-system-convention-tests.swift` (`insightsScalesOnce`, `doubleScaleCaught`), 126 older places kept as baseline rows.
- [x] T025 Bring Insights to the approved boards: one header bar with Save image, Ask and Actions, the lock line under the last card, one 24 point gutter, equal card insets and heights, the calendar loading shape, the trend line in the sparkline tooltip, a header row that wraps and tick labels that never touch. Evidence: `insights-view.swift`, `action-bar.swift`, `bar-chart.swift`, `insights-bklit-chart-tests.swift`.
- [x] T028 Fix the review of the one-scale round: the stacked streak card takes the column width, loading shapes take the loaded cards' sizes, the scroll bar sits inside the right gutter, the app rows are flush, the double-scale rule reads more named forms, the page and its header bar fit the 520 point window at 150 percent and DESIGN.md names the one Insights header. Evidence: commit `162f0623`, `insights-layout-tests.swift`, `design-system-convention-tests.swift` (`doubleScaleNamedFormsCaught`, `doubleScaleOwnMemberWins`).
- [x] T030 Fix the fresh review of the one-scale round: the rule under the Insights bar, the card inset on both sides of a totals cell with one column when a label does not fit, and the Refresh spinner at one scale in a button that keeps its width. Evidence: commit `c2d5f1a2`, `action-bar-header-tests.swift` (`pagesPlaceTheirBar`), `insights-layout-tests.swift` (`narrowStripTakesOneColumn`), renders `21q-insights-minimum-150` and `21m-insights-loading-150`.
- [x] T032 Fix the third review: a Curiosities caret and gap that follow the zoom, loading totals in the columns the hidden strip chose, the changelog Upgrade heading and the old full page picture. Evidence: commits `25e28ea5`, `0fdfaf0f` and `f479edc0`, `insights-layout-tests.swift` (`loadingKeepsEveryPlace` at width 390, `curiositiesRowSaysItsState`), renders `21-insights-full`, `21s-insights-foot` and `21s-insights-foot-150`.
- [x] T035 Draw the open row and run the affected suites and checkers for the fourth review fix. Evidence: temporary pictures of the open row at 100 and 150 percent, looked at and not tracked, 111 tests in 6 suites passed, `violations=0` from the three checkers.
- [x] T023 Fix the third review: every sidebar control holds the list keys, Space presses a focused button of a page, a focused folder shows its grip, the compact overlay opens on the selected row and contains the keyboard with an esc key cap and a close mark, and the folded parent's chevron stands by the name. Evidence: commits `7f4adba9` and `bee69c2a`, `responsive-sidebar-tests.swift:174`, `sidebar-layout-tests.swift:289`, `:324` and `:334`.
- [x] T036 Send the sidebar's Stop through the shared stop question (`design-system/organisms/sidebar-view.swift`). Evidence: commit `8df951fb`, `stopAlwaysAsks` in `sidebar-layout-tests.swift` reads every source file and passes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T010 Build with `scripts/app.sh build` through the fair queue and the lane cache. Evidence: `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, maintenance settings, maintenance markers, Shortcuts metadata` and `build exit=0` at `bee69c2a`.
- [x] T011 Re-render, review and copy the changed renders, update the indexes and run `check_set.py` and `check_readme_images.py`. Evidence: a full render at `f04ba73a` and the changed screens again at `5461e03a` and `251253b6`, 119 pictures copied and 15 new, commit `0572293d`, and a full render after the review fixes with 66 pictures re-taken and 7 new, commits `e5ad959c` and `2fe99ab7`. The second review re-took 9 and added 1, commit `a017a1c9`. The third re-took 3 and added 2, commit `cf9d8eff`.
- [x] T012 Run the checkers and checker unit tests. Evidence: convention violations=0, catalog entries=264 anchors=1139 violations=0, playbook scenarios=264 entries=264 violations=0, `Ran 119 tests` OK.
- [x] T013 Run the gate twice. Evidence: both runs at `bee69c2a` `Test run with 3927 tests in 335 suites passed` and `gate exit=0`.
- [x] T014 Run strict validation of this packet. Verify: `RESULT: PASSED`. Evidence: `scratch/validate.log`.
- [x] T026 Draw Insights at 100 and 150 percent, compare the sizes, re-take the Insights and part pictures with nine new ones and run `check_set.py` and `check_readme_images.py`. Evidence: commit `a85ed51d`, `pngs=386 linked=386` and `stale=0`.
- [x] T027 Run the affected suites, the checkers and strict validation for the one-scale round. Evidence: 223 tests in 22 suites passed at `c4b5f4d1`, `violations=0` from the three checkers, `RESULT: PASSED`.
- [x] T029 Re-take the Insights pictures and run the affected suites, the checkers and strict validation for the review fixes. Evidence: commit `8d486e5e`, 141 tests in 16 suites passed, `violations=0` from the three checkers, `RESULT: PASS` from both picture checks, `RESULT: PASSED`.
- [x] T031 Re-take the Insights pictures and run the affected suites, the checkers and strict validation for the second review fixes. Evidence: commit `f27b671f`, 142 tests in 16 suites passed on the tree of `c2d5f1a2`, `violations=0` from the three checkers, `RESULT: PASS` from both picture checks, `RESULT: PASSED`.
- [x] T034 Fix the fourth review: the open Curiosities row stays one card, since the row and its text share one stack inside it. Evidence: commit `15d0669f`, `insights-layout-tests.swift` (`curiositiesRowSaysItsState` reads the gap between the row and its heading).
- [x] T033 Draw the Insights pictures and run the affected suites, the checkers and strict validation for the third review fixes. Evidence: commit `f479edc0`, 143 tests in 16 suites passed, `violations=0` from the three checkers, `RESULT: PASS` from both picture checks, `RESULT: PASSED`.
- [O] T015 Walk MUE-146 achievements in the installed app. The lane never drives the installed app.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T010 to T014 pass before this packet is closed.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Old milestone prompt callers inventoried before removal
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `convention_check.py app` reports `violations=0`
- [x] CHK-111 [P0] `check_catalog_anchors.py` reports `violations=0`
- [x] CHK-112 [P0] `check_playbook_scenarios.py` reports `violations=0`
- [x] CHK-113 [P1] Comments explain the durable why and name no packet, task or finding id
- [x] CHK-114 [P0] No new native dropdown, menu, picker or context menu, the range control is `TranscriberPopUpButton`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Achievement, Insights and sidebar suites pass in the gate (3927 tests in 335 suites)
- [x] CHK-121 [P0] Both gate runs pass with zero failures and equal counts at or above 3800 tests (3927 tests in 335 suites each)
- [x] CHK-122 [P1] `check_set.py` and `check_readme_images.py` pass (pngs=379 linked=379, stale=0)
- [x] CHK-123 [P1] Strict packet validation prints `RESULT: PASSED` (scratch/validate.log)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-130 [P0] Catalog anchors and playbook scenarios at `violations=0`
- [x] CHK-131 [P1] New components have design system entries in the same commit as their source
- [x] CHK-132 [P1] No real names, titles or addresses in tracked files or renders, fixtures only
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-140 [P0] No secret, key or config value added or printed
- [x] CHK-141 [P0] The ledger stores tier keys and dates only
- [x] CHK-142 [P1] Renders use fixtures and a synthetic home outside the real home folder (`CFFIXED_USER_HOME` temp folder in run-render.sh)
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Lane logs and temporary render output live outside the tracked tree
- [x] CHK-151 [P1] The render output folders are removed after the comparison
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 9 | 9/9 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-22
<!-- /ANCHOR:summary -->
