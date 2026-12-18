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

`S` is `app/muesli-native/sources/muesli-native-app/`. `C` is `app/muesli-native/sources/muesli-cli/`. `T` is `app/muesli-native/tests/muesli-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`D/`, `S/`, `T/`, `scripts/fork.sh`). Verify: each cited file and line resolves in this tree.
- [ ] T002 Confirm the licence basis: the owner permission of 2026-12-17 recorded in `R` section Q4 conflict 3, and no LICENSE file at the Veil root. Verify: `ls` of the Veil root prints no LICENSE file.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Write the provenance record at `D/styles/veil-provenance.md`. Verify: the file names the Veil source path, the owner permission of 2026-12-17, the missing LICENSE file and the per-file line convention.
- [ ] T004 Write the Q2 token rows into `D/styles/mapping.md` beside the role map at lines 33-54. Verify: every Q2 row of `R` has a mapping.md row naming our token or the new token.
- [ ] T005 Add the motion and artwork tokens to `D/tokens/` and `S/design-system/tokens/muesli-theme.swift`. Verify: the token role tests pass and every new token resolves through the role map.
- [ ] T006 Write the per-file provenance line convention into the provenance record and add the grep test at `T/veil-provenance-tests.swift`. Verify: the test fails on a sample ported file without the line and passes with it.
- [ ] T007 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg -n 'VeilProvenanceTests|DesignTokenRoleTests' scripts/fork.sh` prints both names inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T008 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [ ] T009 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T010 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
