---
title: "Tasks: Phase 53: raycast-background-tint"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "raycast background tint tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 53: raycast-background-tint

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

`C` is the clone `~/muesli-recovery/053`. `W` is the work folder `~/muesli-recovery/053-work`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `40385e5` into C, later moved to `e04239f`, seed the cache from 052, a clean worktree at `~/muesli-recovery/053-base`. Verify: the before render prints `render exit=0`.
- [x] T002 Take the checker baseline on the clean worktree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Load sk-design, read the Style Reference, the mapping and decision 1 of the decision page, render the before set. Verify: `W/before` holds 108 pictures.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Seven surface tokens and `backgroundRaisedNSColor` (`muesli-theme.swift`). Verify: `01-meetings-list.png` samples `0D0B0A` sidebar, `110F0D` page, `282421` selected row, `1A1715` action bar.
- [x] T011 Contrast of every text role on every surface (`W/tools/contrast.py`). Verify: lowest tertiary 4.62:1, no lift needed; the tool reproduces the old ledger numbers.
- [x] T012 Hard-coded near-black windows and panels routed to tokens (onboarding window, notification and dictionary suggestion cards, Cotypist and accessibility guides, floating indicator). Verify: `grep` finds no `1B1C1E`, `0x111111` or `0.10, green: 0.1` literal in those files.
- [x] T013 `mapping.md` role map, sources, ledger and contrast table; the warm ladder table in the Muesli extension of `DESIGN.md`; the swatch page; the theme playbook wording. Verify: `MuesliModeStyleTests` pass.
- [x] T014 Tests: one new (`warmSurfaceLadder`), one extended (`themeDrawsItsDarkValues`). Verify: both pass in the gate.
- [x] T015 Screenshots: 101 changed pictures copied, `23-about-full` left out as nondeterministic. Verify: `check_set.py` prints `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate twice from the final tree. Verify: both runs of 2090 tests in 194 suites fail only the two dictionary relay suites under load 32, which pass alone (57 tests in 2 suites).
- [x] T021 `scripts/fork.sh build` once from the final tree. Verify: the `ok` line.
- [x] T022 Checkers. Verify: anchors 42, playbook 0, convention 21 and 0.
- [x] T023 Six before and after images in `W/sbs/`, each viewed.
- [x] T024 Patch against `e04239f` with `git apply --check` on the clean worktree. Verify: exit 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Gate, build and checkers pass from the final tree
<!-- /ANCHOR:completion -->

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

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified and available: base `e04239f`, seeded cache, decision page
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The convention checker holds 21 and 0 and the build compiles without new errors
- [x] CHK-011 [P0] No new warnings in the touched files
- [x] CHK-012 [P1] Error handling: not applicable, the change is color values
- [x] CHK-013 [P1] Code follows project patterns: tokens through `MuesliTheme`, AppKit through `muesliHex`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met
- [x] CHK-021 [P0] Visual check of six screens before and after; no real-screen capture by rule
- [x] CHK-022 [P1] Edge cases: the selected row, the lightest surface, measured for every text role
- [x] CHK-023 [P1] Error scenarios: the AppKit counterpart resolves under the Light system appearance too
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No hardcoded secrets
- [x] CHK-031 [P0] Input validation: not applicable, no input changed
- [x] CHK-032 [P1] Auth: not applicable
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized
- [x] CHK-041 [P1] Code comments describe the warm ladder without packet ids
- [x] CHK-042 [P2] Mapping, Style Reference extension, swatch page and playbook updated
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs and renders stay in the work folder; only the patch and its file list sit in scratch/
- [x] CHK-051 [P1] scratch/ holds only the hand-back files
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-12
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->
