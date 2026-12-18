---
title: "Tasks: Phase 106: bluetooth-audio-widget"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "bluetooth audio widget tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 106: bluetooth-audio-widget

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
- [ ] T002 Confirm the widget host from 101 exists. Verify: `ls` of `S/widgets/` prints the widget system files.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the device source at `S/bluetooth-audio.swift` behind a fake source seam with tests at `T/bluetooth-audio-tests.swift`. Verify: `swift test --filter BluetoothAudioTests` passes for paired, connected and output state.
- [ ] T004 Add the widget at `S/widgets/bluetooth-audio-widget.swift` with render tests. Verify: the widget renders device rows with the fake source.
- [ ] T005 Add click to switch with switch tests. Verify: the fake source sees the switch request.
- [ ] T006 Add permission on Allow only with denied-state tests. Verify: no prompt at launch and the denied state renders.
- [ ] T007 Register the new suite in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite name inside the filter list.
- [ ] T008 Run the final integration pass over phases 097 to 105. Verify: every port packet validates and the findings are recorded in `implementation-summary.md`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T009 Run the focused suites, then the full gate twice at normal priority over the integrated tree. Verify: both logs end `gate exit=0`.
- [ ] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T011 Re-take the Bluetooth widget renders. Verify: the render log names the widget rows.
- [ ] T012 Run the runtime check on real hardware with the operator. Verify: the operator ticks the row in `scratch/manual.md`. Left open for the operator.
- [ ] T013 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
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
