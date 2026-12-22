---
title: "Tasks: Phase 51: raycast-layout-review-fixes"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout review fixes tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 51: raycast-layout-review-fixes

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

`C` is the clone `~/transcriber-recovery/051`. `W` is the work folder `~/transcriber-recovery/051-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `855f64e` into C, seed the cache from 048, a clean worktree at `W/base`. Verify: the compile prints `compile exit=0`.
- [x] T002 Take the checker baseline on the clean worktree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Read the review, the mockups and their CSS, and load sk-design. Verify: every review item maps to a task below or to Out of Scope.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Live Today footer: a "● Live" step before the key cap stands alone (`meetings-today-overview.swift`). Verify: `02-meetings-today.png` and `01d-meetings-narrow.png` draw "Stop" on one line.
- [x] T011 Top edge and sidebar width 196 (`dashboard-root-view.swift`). Verify: the window test passes.
- [x] T012 Window drag area on the bars in the titlebar strip (`list-components.swift`, `meeting-detail-view.swift`).
- [x] T013 iCloud button out of three search bars, the command into each action panel (`dashboard-icloud-sync-button.swift`, `meetings-view.swift`, `dictations-view.swift`, `timeline-view.swift`).
- [x] T014 Search panel 620 wide and fitted, short dates, no repeated subtitle, fixed section order (`global-search-panel.swift`, `global-search-layout.swift`).
- [x] T015 Selection plate, Ash accessories and section headers, panel top highlight (`list-components.swift`, `theme.swift`).
- [x] T016 Notes rhythm and list indent; edit modes on the read-mode frame (`meeting-notes-view.swift`, `meeting-detail-view.swift`).
- [x] T017 Recording layout: hairline columns, notes text on the 28 point inset (`meeting-detail-view.swift`, `markdown-rich-text-editor.swift`).
- [x] T018 Coral diamond logo; folder rows fit 196 (`sidebar-view.swift`).
- [x] T019 Timeline: no kind tag, a glyph per dictation kind, the Privacy switch in Slate and Ash (`activity-list-layout.swift`, `timeline-view.swift`).
- [x] T020 Pane agenda as plain lines and the key grid pitch (`meetings-list-layout.swift`).
- [x] T021 Tests: 10 new, 6 updated, in seven test files.
- [x] T022 Catalog and playbook by hand; anchors moved only where this change shifted them.
- [x] T023 Screenshots: the 34 pictures this change touches copied, screen index and contact sheet updated.
- [x] T024 Rebase onto People (`855f64e`): code reapplied cleanly, one Ash token (`listAsh`), People's `titleInk` kept, anchors moved, People pictures re-rendered.
- [x] T025 Review fixes: opt-in top lift with a traffic-light floor, steady search panel height and a fitted Command-K height, an iCloud error notice in the bar with the dead views removed, edit text on the read inset, an AppKit drag strip for macOS 14, the subtitle rule (`dashboard-root-view.swift`, `list-components.swift`, `global-search-panel.swift`, `global-search-layout.swift`, `activity-list-layout.swift`, `dashboard-icloud-sync-button.swift`, `meeting-detail-view.swift`).
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/gate1.log` and `W/gate2.log` print `Test run with 2078 tests in 191 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line.
- [x] T032 Checkers. Verify: anchors 42 with the same findings as `855f64e`, playbook 0, convention 21 and 0.
- [x] T033 Render and review. Verify: `W/render-after.log` prints `wrote 105 pictures`; ten side-by-side images in `W/sbs/`.
- [x] T034 Write `scratch/051.patch`. Verify: `git apply --check` on the clean `855f64e` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Review: `../047-raycast-layout-fidelity/review.md`.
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

- [x] CHK-010 [P0] Sources and tests compile (`W/compile.log`: `compile exit=0`); the convention checker reports 21 and 0, as at baseline
- [x] CHK-011 [P0] The changed suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree
- [x] CHK-022 [P1] Edge cases: the compact layout with no sidebar, a sync in progress, a date in another year, an excerpt that is only a title prefix, a heading right after a list, a voice note on the Timeline
- [x] CHK-023 [P1] Pictures reviewed beside the mockups at one scale: Today at 1225 and 860, the action panel, notes, recording, Dictations, Timeline, search results and its action panel
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or real meeting in the code, docs or pictures; fixtures only
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed; no screen capture
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] Catalog, playbook, screen index and contact sheet follow the change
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
