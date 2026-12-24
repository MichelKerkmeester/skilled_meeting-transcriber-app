---
title: "Tasks: Phase 097: veil-port-foundation"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port foundation tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 097: veil-port-foundation

<!-- SPECKIT_LEVEL: 1 -->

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

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`D/`, `S/`, `T/`, `scripts/fork.sh`). Verify: each cited file and line resolves in this tree. Evidence: `rg` resolved `app/design-system/styles/mapping.md:33-54`, the token files, `TranscriberModeStyleTests` in `TEST_FILTERS` and `scripts/fork.sh:80-382`. `R` is gitignored and absent in this clone, so the same 236-line `research/research.md` was read from the r086 lane clone and copied into the ignored path in this clone for the packet done-check.
- [x] T002 Confirm the licence basis: the owner permission of 2026-12-17 recorded in `R` section Q4 conflict 3, and no LICENSE file at the Veil root. Verify: `ls` of the Veil root prints no LICENSE file. Evidence: listing the external `veil-main` root showed `build.sh`, `Package.swift`, `README.md`, `Resources`, `Sources`, `site` and no `LICENSE`. The permission is recorded in `086-veil-feature-port/spec.md:38` and written into `app/design-system/styles/veil-provenance.md`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Write the provenance record at `D/styles/veil-provenance.md`. Verify: the file names the Veil source path, the owner permission of 2026-12-17, the missing LICENSE file and the per-file line convention. Evidence: `app/design-system/styles/veil-provenance.md` section 1 names `specs/system/context/repositories/veil-main`, the 2026-12-17 owner permission and the missing `LICENSE`, section 3 gives the line convention and regex, and section 4 holds the ported file registry table read by the test.
- [x] T004 Write the Q2 token rows into `D/styles/mapping.md` beside the role map at lines 33-54. Verify: every Q2 row of `R` has a mapping.md row naming our token or the new token. Evidence: `mapping.md` now holds the 15-row `veil-map` table right after `<!-- role-map:end -->` and the 32-row `veil-tokens` table. `DesignTokenRoleTests.veilRowsCoverTheMapping` checks all 15 concepts and that each row names a shared token or component.
- [x] T005 Add the motion and artwork tokens to `D/tokens/` and `S/design-system/tokens/theme.swift`. Verify: the token role tests pass and every new token resolves through the role map. Evidence: `TranscriberTheme.MotionTokens`, `TranscriberTheme.EasingTokens` and `TranscriberTheme.ArtworkTokens` sit in section 9 of `theme.swift`, `app/design-system/tokens/tokens.json` exports the `motion`, `easing` and `artwork` groups, and `DesignTokenExportTests` plus `DesignTokenRoleTests` pass (5 and 5 tests).
- [x] T006 Write the per-file provenance line convention into the provenance record and add the grep test at `T/veil-provenance-tests.swift`. Verify: the test fails on a sample ported file without the line and passes with it. Evidence: `veil-provenance-tests.swift` proves a registered file without the line fails with `missing the Veil provenance line`, with the line passes, and malformed or duplicate lines fail. `scratch/focused.log` shows the suite passed.
- [x] T007 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg -n 'VeilProvenanceTests|DesignTokenRoleTests' scripts/fork.sh` prints both names inside the filter list. Evidence: `scripts/fork.sh:380-381` lists `VeilProvenanceTests` and `DesignTokenRoleTests` inside `TEST_FILTERS`, and both gate logs ran them.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. Evidence: `scratch/focused.log` reports 14 tests in 3 suites passed (`gate exit=0`), `scratch/gate1.log` reports `Test run with 3235 tests in 301 suites passed` and `gate exit=0 seconds=65`, and `scratch/gate2.log` reports the same 3235 tests in 301 suites passed and `gate exit=0 seconds=53`.
- [x] T009 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. Evidence: `scratch/build.log` starts `head=e1311362cd311bf73b7dd2c4a41797c9cdbeece6`, reaches the signed staging `ok` line for signature, bundle ID, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0`.
- [x] T010 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. Evidence: `implementation-summary.md` records the build, focused, gate and validator results. The final `validate.sh --strict` run on the closing records commit printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` Evidence: T001 to T010 carry `[x]` and their own evidence above.
- [x] No `[B]` blocked tasks remaining Evidence: no task carries `[B]`.
- [x] Manual verification passed, or its deferral recorded with the operator Evidence: no manual app check applies because this packet changes no screen or meeting content. The written licence grant from the Veil owner before any push is recorded as the operator item in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
