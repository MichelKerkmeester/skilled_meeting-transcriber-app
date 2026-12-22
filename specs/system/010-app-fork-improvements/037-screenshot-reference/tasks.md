---
title: "Tasks: Phase 37: screenshot-reference"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "screenshot reference tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 37: screenshot-reference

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

`W` is `~/transcriber-recovery/shots-work`, the work folder with the runner `bin/render.sh` and the logs. `S` is `transcriber-app/assets/screenshots/` in the main tree.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the model set `.skilled/skills/system-skilled-bots/assets/screenshots/` and the 035 harness `~/transcriber-recovery/035-work/bin/render-harness.swift`.
- [x] T002 Clone main into `~/transcriber-recovery/shots`, fetch the merged 036 tree from `~/transcriber-recovery/merge-036` (`070873a`) for development, APFS-clone the 036 test cache to `~/Library/Caches/transcriber-fork-recovery-shots` and drop its module caches.
- [x] T003 Scaffold this packet. Verify: `ls` shows spec, plan, tasks, acceptance criteria and the summary, and `spec.md` is longer than its frontmatter.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Write the render suite (`transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`): fixture, capture, screens, floating surfaces, component galleries. Verify: `W/logs/v1.log` prints `Test run with 1 test in 1 suite passed`.
- [x] T011 Review every Dark picture and fix what drew wrong: sheets clipped at a forced width now draw at their own size, the speaker sheet gets the height its list settles at, the search shot runs the real search, the sidebar gallery is wide enough for its labels. Verify: `W/out/v2` montages.
- [x] T012 Add full-height pictures of the long pages, heights measured from where each page's content ends in a 3000 point render (`W/out/v2`).
- [x] T013 Fix a theme leak found in the rehearsal: the first gallery of Ultra Dark kept the Dark background because a background reads its color when the view is built. The suite now sets the theme before it builds each shot.
- [x] T014 Write `scratch/build_index.py`, `scratch/check_set.py` and `scratch/make_provenance.py`. Verify: a dry run on the v1 set prints `RESULT: PASS`.
- [x] T015 Add `ScreenshotReferenceRenderTests` to `TEST_FILTERS` in `scripts/fork.sh` (in the clone).
- [x] T016 Wait for the install row on main, move the clone to that HEAD and confirm the installed app. Verify: `62dd209` adds the row naming `86611c6`; `git diff --stat 86611c6 62dd209` touches only the history file; the bundle is 0.8.6, binary 08:08:29, `codesign --verify --deep --strict` ok.
- [x] T017 Draw the set from that HEAD and write it to `S` with the indexes and the contact sheet. Verify: `W/logs/final.log` prints `head: 62dd209...` and `wrote 273 pictures`; `build_index.py` prints `screens=66 components=25 pictures=273`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate on main's code (`86611c6`, the same native tree as the rehearsal) with and without the new filter. Verify: `W/logs/gate-baseline.log` prints `1954 tests in 164 suites passed`, `W/logs/gate-with.log` prints `1955 tests in 165 suites passed` and names the suite skipped.
- [x] T021 Convention checker on the tests. Verify: `docchecks.sh` prints `convention tests: violations=0`.
- [x] T022 `check_set.py S` on the published set prints `RESULT: PASS` (273 PNGs, 0 missing, 0 unlinked, sheet 273, 0 blank). The gate on the main tree prints `1955 tests in 165 suites passed`.
- [x] T023 The main tree's status shows only the harness, the filter line and `S` as changes, beside the untracked `specs/system/014-competitor-research/` that was there before.
- [x] T024 `validate.sh --strict` on this packet prints `RESULT: PASSED`.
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
- Predecessor: `../036-merge-and-land/`, which lands and installs the code these pictures show.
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
- [x] CHK-003 [P1] Dependencies identified: the 036 install, the render cache
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The harness compiles in the gate build and the convention checker reports `violations=0` for the tests
- [x] CHK-011 [P0] The harness run reports no recorded issue: `W/logs/v3.log` wrote 273 pictures, all stable
- [x] CHK-012 [P1] A shot that draws nothing records an issue and fails the run
- [x] CHK-013 [P1] The suite follows the existing render tests: a real window, a temporary store, `makeTestConfigStore`, the file header and numbered sections
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] Every rehearsal picture reviewed in montages for Dark, Light and Ultra Dark
- [x] CHK-022 [P1] Edge cases: empty library fixture for every empty state, a narrow window, a paused recording
- [x] CHK-023 [P1] The suite refuses the real home: the `#require` on the home folder stops the run before any fixture is made
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, path of the operator's library or real name in the harness or the pictures; every fixture name is invented
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; `status.sh` was not run because it opens the library, and the installed app was read from its bundle the way `status.sh` reads it
- [x] CHK-032 [P1] N/A: the harness has no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the captured HEAD and the counts
- [x] CHK-041 [P1] The harness comments say why, with no packet or task ids
- [x] CHK-042 [P2] The two index files carry the provenance header and the redraw command
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Scripts live in `scratch/`, renders and logs in `W`, never under `/private/tmp`
- [x] CHK-051 [P1] No task output left in the main tree besides the intended files; the manifest was moved to `scratch/`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
