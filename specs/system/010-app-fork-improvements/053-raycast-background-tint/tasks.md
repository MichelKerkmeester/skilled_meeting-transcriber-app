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

`C` and `W` are the original hand-off clone and work folder labels, both outside this repository. At HEAD the source lives under `app/`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone at `40385e5` into C, later moved to `e04239f`, seed the cache from 052, a clean worktree for the before render. Verify: the before render prints `render exit=0`.
- [x] T002 Take the checker baseline on the clean worktree. Verify: anchors `violations=42`, playbook 0, convention 21 and 0.
- [x] T003 Load sk-design, read the Style Reference, the mapping and decision 1 of the decision page, render the before set. Verify: `W/before` holds 108 pictures.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T010 Seven warm primitives and `backgroundRaisedNSColor` (`palette.swift:15-27`, `theme.swift:203-237`). Verify at HEAD: `TranscriberModeStyleTests.warmSurfaceLadder` pins the order and warmth of `#0B0908`, `#0F0D0B`, `#181513`, `#1C1916`, `#201C19`, `#26221F` and `#24201E`.
- [x] T011 Contrast of every text role on every surface. Verify at HEAD: `app/design-system/styles/mapping.md:262-288` records tertiary lowest at 4.74:1, no lift needed, and `TranscriberModeStyleTests.textContrastOnEverySurface` passes.
- [x] T012 Hard-coded near-black windows and panels routed to tokens (onboarding window, notification and dictionary suggestion cards, Cotypist and accessibility guides, floating indicator). Verify: `grep` finds no `1B1C1E`, `0x111111` or `0.10, green: 0.1` literal in those files.
- [x] T013 `mapping.md` role map, sources, ledger and contrast table; the warm ladder table in the Skilled Transcriber extension of `DESIGN.md`; the swatch page; the theme playbook wording. Verify: `TranscriberModeStyleTests` pass.
- [x] T014 Tests: one new (`warmSurfaceLadder`), one extended (`themeDrawsItsDarkValues`). Verify: both pass in the gate.
- [x] T015 Screenshots: the original handoff copied 113 changed pictures and left `23-about-full` out as nondeterministic. Verify: `check_set.py` printed `RESULT: PASS`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: fixB closure

- [x] T030 Paint the recording-indicator style preview at rest with `TranscriberTheme.surfacePrimary`, matching the idle pill's chip-fill tint (`app/native/sources/native-app/recording-indicator-style-picker.swift:146`). Verify: `29-settings-appearance.png`, `29-settings-appearance-full.png` and `51-recording-indicator-styles.png` retaken with the capsule at `31,28,25`.
- [x] T031 Replace the onboarding name field's system rounded bezel with the design system `transcriberField` and remove `OnboardingTextField` (`app/native/sources/native-app/onboarding-view.swift:651-659`). Verify: `36-onboarding-welcome.png` shows the field fill at `23,21,19` with the design system edge.
- [x] T032 Retake the four affected reference pictures at HEAD and update the screenshot indexes and contact sheet. Verify: `python3 check_set.py app/assets/screenshots` printed `pngs=219 linked=219 missing_links=0 unlinked=0`, `contact_sheet_images=219`, `blank=0`, `RESULT: PASS`.
- [x] T033 Build and gate twice at head `c2dbdb47`. Verify: build `ok` with `build exit=0` and both gates printed `Test run with 3179 tests in 290 suites passed`, `gate exit=0`.
- [x] T034 Update the packet docs to the palette tokens at HEAD and close the records. Verify: `validate.sh .../053-raycast-background-tint --strict` printed `RESULT: PASSED`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T020 Gate twice from the final tree. Verify in the fixB lane at head `c2dbdb47`: both runs passed 3179 tests in 290 suites, `gate exit=0`, with no failures.
- [x] T021 `scripts/fork.sh build` from the final tree. Verify in the fixB lane: the `ok` line for `transcriber-fork-fixB` and `build exit=0`.
- [x] T022 Checkers. Verify in the fixB lane: catalog 147 before and after, playbook 0, convention 55 before and after in this clone, README images `RESULT: PASS`.
- [x] T023 Original hand-off: six before and after images in `W/sbs/`, each viewed.
- [x] T024 Original hand-off: patch against `e04239f` with `git apply --check` on the clean worktree, exit 0.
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

- [x] CHK-010 [P0] The convention checker holds its clone baseline of 55 with no new violation from this lane and the build compiles without new errors. Met: fixB lane run on `app` returned `violations=55` before and after, build `ok`.
- [x] CHK-011 [P0] No new warnings in the touched files. Met: the fixB lane build printed `ok` after the two Swift edits.
- [x] CHK-012 [P1] Error handling: not applicable, the change is color values and a text field style.
- [x] CHK-013 [P1] Code follows project patterns: tokens through `TranscriberTheme`, AppKit through `transcriberHex`, the onboarding field through `transcriberField`.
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

**Verification Date**: 2026-12-18
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->
