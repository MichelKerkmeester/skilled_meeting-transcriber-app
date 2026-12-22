---
title: "Tasks: Phase 39: dark-only-raycast"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "dark only raycast tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 39: dark-only-raycast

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

`C` is the clone `~/transcriber-recovery/039`. `W` is the work folder `~/transcriber-recovery/039-work` with `bin/gate.sh`, `bin/docchecks.sh`, `bin/render.sh`, `bin/dispatch.sh`, the briefs, the worker logs and the gate logs.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the cli-pi SKILL.md and dispatch envelope, the Raycast `DESIGN.md` in full, the app design rules and the 038 packet. Send an OpenScale canary. Verify: `W/worker-logs/canary.jsonl` answers `ready` in 7 s; `route -n get default` shows `en0`.
- [x] T002 Clone main at `c0cfee8` into C and APFS-copy the 038 cache to `~/Library/Caches/transcriber-fork-recovery-039` without its module caches. Verify: `W/logs/gate-baseline.log` prints `1961 tests in 166 suites passed`.
- [x] T003 Baseline checkers. Verify: `W/logs/docchecks-baseline.log` prints anchors 1, playbook 0, convention 21 and 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Compute the text hierarchy, border and accent pairs (`scratch/contrast.py`). Verify: `scratch/contrast-table.tsv` has 107 rows and 0 FAIL rows.
- [x] T011 Rewrite `transcriber-app/design-system/styles/mapping.md` as a one-column role map with the Raycast rule ledger; delete the Granola and Warp folders.
- [x] T012 Worker A1 writes `dark-only-appearance-tests.swift` against the old API. Verify: `W/logs/gate-tests-first.log` fails with 35 issues in 4 tests.
- [x] T013 Register `TranscriberDarkOnlyAppearanceTests` in `TEST_FILTERS`, the core CI shard and `fork-delta.txt`.
- [x] T014 Apply the prepared theme and palette (`W/theme/after.swift`, `palette-after.swift`) by hand.
- [x] T015 [P] Worker B removes the mode from the sources and applies the Raycast component changes. Verify: `swift build` of the sources completes.
- [x] T016 [P] Worker A2 moves the existing tests to the Dark-only API. Two contract errors it left (the default accent's label ink, and accent tints measured over surfaces the palette does not tint) and a false positive in A1's choice check (a speech locale named `system`) were fixed by hand. Verify: `W/logs/gate-after-fix.log` prints `1958 tests in 167 suites passed`.
- [x] T017 Mutants: a restored `dark_mode` key, Ash secondary text in the theme, a restored light choice, and a map cell moved three steps. Verify: `mutant-config.log` 10 issues, `mutant-theme.log` 2, `mutant-choice.log` 12, `mutant-map.log` 1; all reverted. A one-step map change is inside the suite's tolerance of one channel step and was not caught.
- [x] T018 Worker C updates the theme catalog and playbook entries, root catalog and playbook, schema note, `features.tsv`, fork README, design reference page and tests README. The origin it wrote for two features was invalid for the checker; `dark-only-raycast` is named from the dashboard window entry instead, and 53 line anchors shifted by the source edits were repointed by a script.
- [x] T019 By hand: `transcriber-app/AGENTS.md` design rules, `design-system/README.md`, `docs/typography.md`, history, and one theme comment the convention checker read as an issue id.
- [x] T020 Redraw the Dark set and rewrite its indexes. Verify: `W/logs/render-after.log` prints `wrote 91 pictures`; `check_set.py` prints `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Gate twice from the final tree. Verify: `gate-final-1.log` and `gate-final-2.log` print `1958 tests in 167 suites passed`; 13 baseline names missing, each a removed or renamed mode test.
- [x] T031 `fork.sh build` from the final tree. Verify: `W/logs/build-final.log` ends with the `ok` line.
- [x] T032 Checkers. Verify: anchors 1, playbook 0, convention 21 and 0.
- [x] T033 Visual review of the redrawn set against the Raycast preview (`W/refero/raycast.jpg`) and the before set; pairs in `W/compare/`.
- [x] T034 Write `scratch/039.patch` and check it on main. Verify: `git apply --check` exits 0.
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
- Predecessor: `../038-mode-restyle/`, whose role map, suite and contrast script this packet narrows to Dark.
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
- [x] CHK-003 [P1] Dependencies identified: the Raycast bundle, the clone cache, the OpenScale worker route
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile in the gate build; the convention checker reports 21 for the sources and 0 for the tests, as at baseline
- [x] CHK-011 [P0] The new suite fails on the old source and passes after; four mutants caught
- [x] CHK-012 [P1] No em dash on any added line; no packet or task id in a code comment
- [x] CHK-013 [P1] Comments say why; comments that only explained removed modes were deleted or reworded
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice; the 13 missing baseline names are removed or renamed mode tests
- [x] CHK-022 [P1] Edge cases: each of the three old modes as a fixture, a file loaded through the config store, removed values applied through the shared executor, voice and manual snapshots
- [x] CHK-023 [P1] Pairs reviewed: settings appearance, meeting notes, meetings list, buttons, badge, field and card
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

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts and the commits
- [x] CHK-041 [P1] Catalog, playbook, fork records, schema note, design reference, AGENTS.md and history follow the change
- [x] CHK-042 [P2] The screenshot indexes say the pictures show the tree before its install
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`; two throwaway checker outputs and a temporary worktree under `/private/tmp` were removed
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

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
