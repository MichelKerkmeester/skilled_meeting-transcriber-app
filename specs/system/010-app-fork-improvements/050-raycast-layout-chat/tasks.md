---
title: "Tasks: Phase 50: raycast-layout-chat"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout chat tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 50: raycast-layout-chat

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

`C` is the clone `~/transcriber-recovery/050`. `W` is the work folder `~/transcriber-recovery/050-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `31e36ad` (moved to `855f64e`, `4391285`, then `40385e5`) into C, seed the cache from the 048 SwiftPM cache (Package.resolved matched). Verify: `W/compile.log` prints `compile exit=0`.
- [x] T002 Checker baseline on the clean tree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Before render. Verify: `W/render-before.log` prints `wrote 105 pictures`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Page bar on both faces and the compact switch (`chat-terminal-page.swift`, `meeting-chat-view.swift`).
- [x] T011 Index without the page title; composer bottom line in the action bar style, drawn while empty (`meeting-chat-view.swift`).
- [x] T012 Command-Return sends through `MeetingChatComposerKeys` (`meeting-chat-view.swift`).
- [x] T013 Tests (`chat-page-mode-tests.swift`) and the 19b conversation render (`screenshot-reference-render-tests.swift`).
- [x] T014 User guide, catalog and playbook; the quick-actions anchor moved to line 1050.
- [x] T015 Screenshots: 19 and 20 redrawn, 19b added, index and contact sheet updated.
- [x] T016 Review fixes: shared `TranscriberKeyedSegments` for both switches, only Command-Return sends (page and floating), Escape stops a streaming answer, `TranscriberEmptyState` on the empty index (`transcriber-keyed-segments.swift`, `meeting-detail-view.swift`, `chat-terminal-page.swift`, `meeting-chat-view.swift`).
- [x] T018 Index list (operator decision): search bar, day sections, rows with counts and dates, keys, Command-K actions, action bar; message counts in the store (`chat-index-layout.swift`, `meeting-chat-view.swift`, `meeting-chat-coordinator.swift`, `meeting-chat-store.swift`).
- [x] T019 Renders 19e (twelve chats) and 19f (search); five tests for the list.
- [x] T020 Second review fixes: a page key monitor stops a streaming answer on Escape outside the composer (test `pageEscapeStopsAnswer`); closing the action panel keeps the caret in the composer; render 19g with the panel open; fixture chats dated from the fixed fixture day with the list's now pinned; the time instead of the date under Today; the preset search drawn as typed text. Verify: `W/r403/gate3.log` and `gate4.log` pass; 19g shows coral Delete with `⌘R` and `⌃X`.
- [x] T017 Renders 19c (saved chats) and 19d (streaming); 01c and 04c redrawn for the new hint; docs follow; six catalog anchors moved where the detail file shifted.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `W/r403/gate3.log` and `W/r403/gate4.log` print `Test run with 2099 tests in 194 suites passed`; gates 1 and 2 failed only the known dictionary relay load flakes, which pass alone (`flakes.log`: 57 tests in 2 suites passed).
- [x] T031 `fork.sh build` from the final tree. Verify: `W/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T032 Checkers. Verify: anchors 42 with a sorted diff against `40385e5` that is empty, playbook 0, convention 21 and 0.
- [x] T033 Render and compare. Verify: `W/r403/render-after.log` prints `wrote 114 pictures` (base 108); changed against the `40385e5` render: 01c, 04c, 19, 20, new 19b to 19g, plus the free disk line in 23, not copied.
- [x] T034 Write `scratch/050.patch`. Verify: `git apply --check` on a clean `40385e5` exits 0.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-005)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the base commit and the clone cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile; convention checker 21 and 0, as at baseline
- [x] CHK-011 [P0] The changed suite passes in both final gates
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice from the final tree
- [x] CHK-022 [P1] Edge cases: Shift-Return, Command-Shift-Return, Option-Return, arrows with function flags and with Command
- [x] CHK-023 [P1] Pictures reviewed beside the mockup: 19, 19b, 20; floating composer shots 01c and 04c unchanged pixel for pixel
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, real person or real meeting in code, docs or pictures; the conversation is fixture text
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts
- [x] CHK-041 [P1] User guide, catalog and playbook follow the change
- [x] CHK-042 [P2] What does not match the mockup is listed in the summary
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
