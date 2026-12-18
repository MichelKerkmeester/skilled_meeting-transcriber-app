---
title: "Tasks: Phase 101: veil-port-widget-system"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port widget system tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 101: veil-port-widget-system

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

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree.
- [ ] T002 Confirm the WidgetKit decision is recorded as open in `R` section 6 decision 4. Verify: `rg` prints the decision row.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the data feed at `S/widgets/widget-data.swift` with tests at `T/widget-data-tests.swift`. Verify: `swift test --filter WidgetDataTests` passes against sample data.
- [ ] T004 Add the widget kinds at `S/widgets/widget-kinds.swift` with render tests. Verify: each kind renders with live and sample data.
- [ ] T005 Add the editor at `S/widgets/widget-editor.swift` with persist tests. Verify: gallery, inspector and resize work and persist.
- [ ] T006 Add placement storage at `S/widgets/my-widgets.swift` with adaptation tests at `T/widget-layout-tests.swift`. Verify: placement survives relaunch and adapts across window sizes.
- [ ] T007 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T008 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [ ] T009 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T010 Re-take the widget page renders. Verify: the render log names the widget rows.
- [ ] T011 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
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
