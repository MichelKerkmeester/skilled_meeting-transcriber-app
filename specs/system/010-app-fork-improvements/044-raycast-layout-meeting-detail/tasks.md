---
title: "Tasks: Phase 44: raycast-layout-meeting-detail"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout meeting detail tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 44: raycast-layout-meeting-detail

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

`C` is the clone `~/transcriber-recovery/044`. `W` is the work folder `~/transcriber-recovery/044-work` with its render script, gate logs, renders and build log.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the nested repo at `b0a1090` into C and a clean copy into `~/transcriber-recovery/044-base`; use the cache `~/Library/Caches/transcriber-fork-recovery-044`. Verify: `W/gate-baseline.log` prints `1983 tests in 173 suites passed`.
- [x] T002 Take the checker baseline on the clean copy. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Write the pure seams and seven suites, registered in `TEST_FILTERS` (`meeting-detail-chrome.swift`, `meeting-detail-chrome-tests.swift`, `scripts/fork.sh`). Verify: the focused run passes once the expected short time reads `9:00`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Slim header, page keys, panel, pages and alerts; old header removed (`meeting-detail-view.swift`).
- [x] T011 Player row and key cap; a people popover a key can open (`meeting-recording-player-view.swift`, `meeting-participants-view.swift`).
- [x] T012 Floating composer, shared panel state, saved recording symbol, folder band, chevron, card actions (`dashboard-root-view.swift`, `meeting-chat-view.swift`, `meetings-view.swift`, `meetings-list-layout.swift`, `list-components.swift`, `meetings-today-overview.swift`).
- [x] T013 Today wording (`settings-view.swift`, `meeting-join-default-action.swift`, `controller.swift` comments).
- [x] T014 Screenshot fixtures and three new shots (`screenshot-reference-render-tests.swift`).
- [x] T015 Catalog: meeting detail rewritten, 30 more entries edited, origin row moved to the new feature, anchors repointed.
- [x] T016 Playbook: MUE-082 rewritten and 70 more files edited by hand and by two reviewed replacement passes; index summaries synced.
- [x] T017 Design reference, user guide, source and test READMEs, fork README, features, markers, fork delta, screenshot indexes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `gate-final3.log` and `gate-final4.log` print `2012 tests in 180 suites passed`.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42, playbook 0 (269 for 269), convention 21 and 0, as at baseline.
- [x] T033 Redraw the set and review the meeting shots. Verify: `W/render2.log` prints `wrote 100 pictures`.
- [x] T034 Write `scratch/044.patch`. Verify: `git apply --check` on the clean `b0a1090` exits 0.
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
- Predecessor: `../043-raycast-layout-pilot/`.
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

- [x] CHK-010 [P0] Sources and tests compile in the gate and the release build; the convention checker reports 21 for the sources and 0 for the tests, as at baseline
- [x] CHK-011 [P0] The seven new suites pass in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree; none of the 1844 baseline test names is missing
- [x] CHK-022 [P1] Edge cases: each meeting state, menu key collisions, editor focus, composer open, a busy recording on the cards, an empty folder band
- [x] CHK-023 [P1] Pictures reviewed: notes, transcript, player, action panel, composer, live, narrow, paused, processing, folder band, row gallery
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
