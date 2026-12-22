---
title: "Tasks: Phase 52: raycast-layout-user-feedback-1"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast layout user feedback tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 52: raycast-layout-user-feedback-1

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

`C` is the clone `~/transcriber-recovery/052`. `W` is the work folder `~/transcriber-recovery/052-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `4391285` into C, later moved onto `40385e5` and then `d81a564`, seed the cache from 049, a clean worktree at `W/base`. Verify: the compile prints `compile exit=0`.
- [x] T002 Take the checker baseline on the clean worktree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Read the Style Reference and the mapping ledger, load sk-design, render the before set. Verify: `W/before` holds the screens.
- [x] T004 Write the plan and get the four open choices answered. Verify: the coordinator approved shortcuts, the address rule, amber and order, and quotes on the page.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Pane: pinned facts, the whole notes through the page renderer, people folded with a hover list (`meetings-list-layout.swift`). Verify: `01e-meetings-pane-long-notes.png` shows bold, a quote, nested bullets and checkboxes with nothing cut.
- [x] T011 Notes renderer: `compact` list inset and quote lines (`meeting-notes-view.swift`). Verify: the quote test passes.
- [x] T012 Meetings column beside an open meeting, its keys, its hide button, its stored state and narrow-page rule (`meetings-column.swift`, `meetings-view.swift`). Verify: `04-meeting-notes.png` shows the column and `04d-meeting-narrow-no-column.png` does not.
- [x] T013 Player row: transport group, filled Info Blue play, Info Blue played bars, 36 percent unplayed bars, white and gray time, speed chip, hover line and time (`meeting-recording-player-view.swift`). Verify: `06b-meeting-player-scrub.png`.
- [x] T014 People: unnamed first, a hero per section, Name voice (`people-list-layout.swift`, `people-view.swift`). Verify: `12-people.png`.
- [x] T015 Tests: 7 new, 2 updated, 1 replaced, in five test files.
- [x] T016 Catalog, playbook and user guide by hand; anchors moved only where this change shifted them.
- [x] T018 Review fixes: no unseen hide in a narrow page, no column on a chat citation, a header show button and a Command-K row, its own glyph, the drawn order for steps, Return and arrows in the column search, status chips, pane scroll reset and inset, one quote bar, hero counts by search, one name for the naming action, the 12b selection, the fixture day. Verify: the new tests pass.
- [x] T019 Alignment: catalog entries and playbook scenarios for the pane, column, player and People (meetings-screen, meeting-detail, recording-player, people-page), the user guide, the source and test folder READMEs; a changelog bullet handed to the coordinator, since the app changelog folder is being created. Verify: checkers at baseline.
- [x] T017 Screenshots: new shots 01e, 04d and 06b; the changed pictures copied, the screen index and contact sheet rebuilt.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate twice from the final tree. Verify: both logs read `Test run with 2110 tests in 194 suites passed`.
- [x] T021 `scripts/fork.sh build` once from the final tree. Verify: the `ok` line.
- [x] T022 Checkers. Verify: anchors 42, playbook 0, convention 21 and 0.
- [x] T023 Before and after images in `W/sbs/`, each viewed, no real data in any picture.
- [x] T024 Patch against `d81a564` with `git apply --check` on the clean worktree. Verify: exit 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- All tasks above are `[x]`, and every row of `acceptance-criteria.md` is `Met`.

Closure note, 2026-12-18 (recD lane): the packet closes as superseded by operator decision (Q001 in `decision-record.md`). Every task above was completed as written on 2026-12-12 and stays checked. Two built elements were deliberately undone by later packets and are recorded there with path:line evidence: the Info Blue player color of T013 was reversed to Mist (ADR-002) and the People hero blocks of T014 were removed on purpose by 089-people-inline-fields (ADR-001). Nothing is restored. The design review of the side-by-side images and the live-window checks remain operator items, listed in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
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
- [x] CHK-002 [P0] Technical approach defined in plan.md and approved with its four open choices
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
- [x] CHK-021 [P0] The gate ran twice from the final tree with no failure outside the known load flakes
- [x] CHK-022 [P1] Edge cases: an address with only digits, a name with an address in it, a bare `>`, a greater-than sign in text, the first and last meeting, a page under 900 points, a non-finite time, a truncated unnamed count, a tie for the person heard most
- [x] CHK-023 [P1] Each change viewed before and after: pane, long notes, column at 1225 and 860, player and its scrubbing row, People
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
- [x] CHK-041 [P1] Catalog, playbook, user guide, screen index and contact sheet follow the change
- [x] CHK-042 [P2] What the user should confirm is listed in the summary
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
