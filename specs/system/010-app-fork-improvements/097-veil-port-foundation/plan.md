---
title: "Implementation Plan: Phase 097: veil-port-foundation"
description: "Write the provenance and licence record, the Veil token rows in mapping.md, the motion and artwork tokens, the per-file provenance line convention and the test scaffolding, before any feature port lands."
trigger_phrases:
  - "veil port foundation plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 097: veil-port-foundation

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | None beyond the docs and token files |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase writes what every later port phase reads. The provenance record names the Veil source path, the owner's permission of 2026-12-17 and the missing LICENSE file, and sets the one-line provenance convention each ported file carries. The Q2 token mapping of `R` goes into `D/styles/mapping.md` beside the role map. New motion and artwork tokens extend our token files without touching the dark-only chrome roles. Two new suites, a provenance grep test and token role tests, join TEST_FILTERS per D3. No visible screen changes.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met. Evidence: SC-001 to SC-003 are met in `implementation-summary.md` Verification, `VeilProvenanceTests` and `DesignTokenRoleTests` pass, both gate runs pass and `validate.sh --strict` prints `RESULT: PASSED`.
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` passed 14 tests in 3 suites, `scratch/gate1.log` and `scratch/gate2.log` each report 3235 tests in 301 suites passed and `gate exit=0`.
- [x] `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=e1311362cd311bf73b7dd2c4a41797c9cdbeece6` and ends with the signed staging `ok` line and `build exit=0`.
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`. Evidence: the closing records commit and the strict validator run recorded in `implementation-summary.md`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Records and tokens first, feature code later, with a test that fails when the convention is broken

### Key Components
- **Provenance record**: `D/styles/veil-provenance.md`, new. Names the source path, the permission and the line convention.
- **Token mapping rows**: `D/styles/mapping.md:33-54`, extended with the Veil rows from `R` section Q2.
- **Motion and artwork tokens**: `D/tokens/` and `S/design-system/tokens/theme.swift`, extended.
- **Provenance grep test**: `T/veil-provenance-tests.swift`, new. Fails when a ported file lacks the line.
- **Token role tests**: `T/design-token-role-tests.swift`, new, on the `TranscriberModeStyleTests` pattern at `scripts/fork.sh:247`.

### Data Flow
Every later phase reads mapping.md for colour roles and the provenance record for the licence line. A ported file carries one comment line naming its Veil source, and the grep test fails the gate when the line is missing.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Focused first: `swift test --filter 'VeilProvenanceTests|DesignTokenRoleTests'`. Then the full gate twice at normal priority through `scripts/fork.sh`. No screen changes, so no screenshot re-take. No tests were run for this planning packet. Build run: `scratch/focused.log` passed 14 tests in 3 suites (`DesignTokenExportTests`, `VeilProvenanceTests`, `DesignTokenRoleTests`), both gate logs report 3235 tests in 301 suites passed, and `scripts/fork.sh build` printed its `ok` line.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- `R` section Q2, the token mapping this packet writes down
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
- The operator's written licence grant, held outside this packet
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a token that breaks the role tests or a provenance line that names the wrong source. Revert the packet commit. No installed app changes, because no app behaviour changes.
<!-- /ANCHOR:rollback -->

---
