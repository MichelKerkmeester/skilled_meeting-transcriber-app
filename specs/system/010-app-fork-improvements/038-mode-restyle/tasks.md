---
title: "Tasks: Phase 38: mode-restyle"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "mode restyle tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 38: mode-restyle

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

`C` is the clone `~/transcriber-recovery/038`. `W` is the work folder `~/transcriber-recovery/038-work` with `bin/gate.sh`, `bin/docchecks.sh`, `bin/render.sh`, the briefs, the worker logs and the gate logs.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read sk-design (SKILL.md, ROUTER.md), sk-code (frontend practice, quality standards), the cli-pi SKILL.md and the three bundles. Applying values to a product is sk-code's; Swift is an UNKNOWN surface there.
- [x] T002 Clone main at `cb13941` into C, APFS-copy the cache to `~/Library/Caches/transcriber-fork-recovery-038` and drop its module caches. Verify: `W/logs/gate-baseline.log` prints `1955 tests in 165 suites passed`.
- [x] T003 Baseline checkers and CI shard guard. Verify: anchors 1, playbook 0, convention 21 and 0; `W/logs/ci-shards-baseline.log` lists 112 suites.
- [x] T004 Draw the before set from `cb13941`. Verify: `W/logs/render-before.log` prints `wrote 273 pictures` and `render exit=0`; 273 PNGs copied to `scratch/screenshots-before/`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Compute the role map and its contrast table (`scratch/contrast.py`). Verify: `scratch/contrast-table.tsv` has 301 rows and 6 FAIL rows, all the Amber and Green preset fills on Light surfaces.
- [x] T011 Copy the three `DESIGN.md` and `source.md` files to `transcriber-app/design-system/styles/` with em dashes turned into colons, and write `mapping.md`. Verify: `grep -rc` of the em dash prints 0 for all seven files.
- [x] T012 [P] Worker A writes `mode-style-tests.swift` and moves the color roles tests off hard-coded Ultra Dark surfaces. Verify: both files pass `swiftc -parse`.
- [x] T013 [P] Worker C updates `design-system.html`; four stale blue references it reported were fixed by hand. Verify: no `6BA3F7`, `2563EB` or `107,163,247` left; em dash count 5 as before.
- [x] T014 Register `TranscriberModeStyleTests` in `TEST_FILTERS` and the core CI shard; add the new test file and the upstream `TranscriberColorRolesTests.swift` to `fork-delta.txt`.
- [x] T015 Run the two suites on the old theme. Verify: `W/logs/gate-tests-first.log` fails with 33 issues, 31 in the role map test and 2 in the text contrast test.
- [x] T016 Apply the theme values and the notification comment. Verify: `W/logs/gate-after-theme.log` prints `20 tests in 2 suites passed`.
- [x] T017 Mutants: Light tertiary back to Granola's raw Slate, and Dark `surfaceSelected` changed in the map. Verify: `W/logs/mutant-theme.log` fails with 6 issues, `W/logs/mutant-map.log` with 1; both reverted.
- [x] T018 [P] Worker D updates the theme catalog entry, the root catalog, the playbook scenario, `features.tsv` and the fork README. README, `AGENTS.md` and history by hand.
- [x] T019 Redraw the screenshot set and rewrite its indexes. Verify: `W/logs/render-after.log` prints `wrote 273 pictures`; `check_set.py` prints `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate twice. Verify: `W/logs/gate-final-1.log` and `gate-final-2.log` print `1961 tests in 166 suites passed`; no baseline test name missing.
- [x] T021 Build. Verify: `W/logs/build.log` prints the `ok` line ending in `Shortcuts metadata`.
- [x] T022 Checkers and CI guard. Verify: anchors 1, playbook 0, convention 21 and 0; the guard still lists 112 suites and not the new one.
- [x] T023 Visual review of before and after pairs against the Refero previews (`W/compare/`).
- [x] T024 Patch. Verify: `git apply --check scratch/038.patch` on main exits 0; 285 files.
- [x] T025 `validate.sh --strict` on this packet prints `RESULT: PASSED`.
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
- Predecessor: `../037-screenshot-reference/`, whose harness drew both screenshot sets.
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

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-007)
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: the bundles, the clone cache, the worker route
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The new suite compiles in the gate build and the convention checker reports `violations=0` for the tests and 21 for the sources, as before
- [x] CHK-011 [P0] The suite fails on the old theme and passes on the new one, and catches a theme and a map mutant
- [x] CHK-012 [P1] The sk-code quality runner reports `NOTHING_CHECKED` for the Swift files: it has no Swift check, so the universal floor was applied by review
- [x] CHK-013 [P1] Comments say why, with no packet or task ids
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`)
- [x] CHK-021 [P0] The gate passed twice with no baseline test missing
- [x] CHK-022 [P1] Edge cases: a missing marker, a short row and malformed cells are refused by the reader
- [x] CHK-023 [P1] Pairs reviewed in all three themes: meeting notes, meetings list, settings, buttons and field
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, private path or real name in the code, docs or pictures; the render uses invented fixtures and a temporary home
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`; Skilled Transcriber was not quit, launched or installed
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the summary agree on the counts and the commits
- [x] CHK-041 [P1] Catalog, playbook, fork records, design reference and history follow the change
- [x] CHK-042 [P2] The screenshot indexes say the pictures show the tree before its install
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files in W and this folder's `scratch/`, never under `/private/tmp`
- [x] CHK-051 [P1] The main tree is untouched apart from this ignored packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
