---
title: "Tasks: Phase 47: raycast-layout-fidelity"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout fidelity tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 47: raycast-layout-fidelity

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

`C` is the clone `~/transcriber-recovery/047`. `W` is the work folder `~/transcriber-recovery/047-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `459bdae` into C, a clean worktree in `~/transcriber-recovery/047-base`, the cache `~/Library/Caches/transcriber-fork-recovery-047` with its 046 paths repaired. Verify: the compile prints `compile exit=0`.
- [x] T002 Take the checker baseline on the clean tree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Render the mockups and write the ranked audit (`audit.md`). Verify: the gap list names every screen of option A.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Tokens and shared pieces: key cap, row, section header, search bar, scope chip, bare field, action bar, action panel (`theme.swift`, `list-components.swift`, `control-styles.swift`).
- [x] T011 Sidebar: rows, header, sections, counts, Chat in App, no All Meetings row (`sidebar-view.swift`, `sidebar-order.swift`).
- [x] T012 Meetings and Today band: band across the page, cards, day line, Command-T, first selection, detail pane, Move (`meetings-view.swift`, `meetings-list-layout.swift`, `meetings-today-overview.swift`, `dashboard-root-view.swift`).
- [x] T013 Meeting page: one header line, segment caps, full-width notes, transparent title bar (`meeting-detail-view.swift`, `meeting-detail-chrome.swift`, `meeting-notes-view.swift`, `recent-history-window-controller.swift`).
- [x] T014 Timeline and Dictations: search bars, chips, figures, notice, paste on the bar (`timeline-view.swift`, `dictations-view.swift`, `activity-list-layout.swift`, `target-application-icon-view.swift`).
- [x] T015 Global search: search bar, grouped results, filters through Command-K, Close (`global-search-panel.swift`, `global-search-layout.swift`).
- [x] T016 Tests for the changed behavior in four test files.
- [x] T017 Catalog, playbook and design reference by hand; anchors moved only where this change shifted them.
- [x] T018 Screenshots: 68 redrawn pictures copied, screen index updated.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [S] T030 Gate twice from the final tree. Skipped on 2026-12-18 in the recB lane: the proof is waived by ADR-001 of decision-record.md. It was blocked because the coordinator stopped every run that may ask for screen or audio access after a capture prompt, the gate and the render run the same unsigned test binary that reaches ScreenCaptureKit code, and the final tree no longer exists as a reproducible artifact. One gate passed before the last view edit (`W/gate-pre2.log`: `2055 tests in 189 suites passed`).
- [x] T031 `fork.sh build` from the final tree, after the xcodebuild cache's 046 paths were repaired. Verify: `W/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42 with the same findings as `459bdae` (sorted diff empty), playbook 0, convention 21 and 0.
- [x] T033 Redraw and review the changed shots. Verify: `W/render-after2.log` prints `wrote 105 pictures`.
- [x] T034 Write `scratch/047.patch`. Verify: `git apply --check` on the clean `459bdae` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`. Closed on 2026-12-18 in the recB lane with T030 skipped under ADR-001 and AC-003 waived by the same record. Every other task is `[x]` and every other row is Met
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Audit and comparisons: `audit.md`.
- Predecessor: `../046-raycast-layout-search-sidebar/`.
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
- [x] CHK-003 [P1] Dependencies identified: the base commit and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile (`W/compile-final.log`: `compile exit=0`); the convention checker reports 21 and 0, as at baseline
- [ ] CHK-011 [P0] The changed suites pass in both final gates. Waived by ADR-001: the two final gates never ran (T030). The changed suites pass in later gates on trees holding this code (051 tasks.md T030, the recB lane run of 2026-12-18)
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). AC-003 is Waived by ADR-001, every other row is Met
- [ ] CHK-021 [P0] The gate passed twice from the final tree. Waived by ADR-001: the gate never passed twice from the final tree (T030)
- [x] CHK-022 [P1] Edge cases: a saved order holding Chat, a narrow and a very wide band, a day with no meeting row, a dictation with no app, a result list with one kind
- [x] CHK-023 [P1] Pictures reviewed beside the mockups: Meetings with the Today band, its action panel, the meeting notes, Dictations, Timeline, the search results
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or real meeting in the code, docs or committed pictures; the real-window capture stays in `W/real/`
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook and design reference follow the change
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
| P0 Items | 8 | 5/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-12
<!-- /ANCHOR:summary -->
