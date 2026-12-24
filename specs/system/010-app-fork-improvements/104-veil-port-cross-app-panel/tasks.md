---
title: "Tasks: Phase 104: veil-port-cross-app-panel"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port cross app panel tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 104: veil-port-cross-app-panel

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

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Stays unticked: dropped with the phase, no build followed.
- [x] T002 Record the operator decision on the cross-app panel before any build. Verify: the decision is written into this packet's docs. Left open until the operator answers. Met: the operator decision of 2026-12-18 dropped the phase per the 086 research recommendation, recorded at `app/design-system/styles/veil-provenance.md:33` and in `spec.md` and `implementation-summary.md`. No build ran.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the panel view and controller at `S/cross-app-panel/` with focus tests. Verify: the panel shows over other apps and dismisses on Escape in the test.
- [ ] T004 Add the double-Option hotkey at `S/double-option-hotkey.swift` with synthetic event tests. Verify: the tests pass and the tap is listen-only.
- [ ] T005 Add the swipe down at `S/swipe-down-hotkey.swift` with reveal tests. Verify: reveal begin and end drive the panel with velocity in the test.
- [ ] T006 Add the space-swipe blocker at `S/space-swipe-blocker.swift`. Verify: the blocker engages while the panel is up and releases on dismiss.
- [ ] T007 Register the new suite in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite name inside the filter list.

Dropped: the phase closed as superseded on 2026-12-19 per the 086 research recommendation (`app/design-system/styles/veil-provenance.md:33`). T003 to T007 were never built and stay unticked. No cross-app panel source exists under `app/native/sources/native-app/` and no `CrossAppPanelTests` suite is registered in `scripts/fork.sh`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T008 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. Moot: the phase was dropped and no test or gate ran.
- [ ] T009 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. Moot: the phase was dropped and no build ran.
- [ ] T010 Re-take the panel renders. Verify: the render log names the panel pages. Moot: the phase was dropped and no screen changed.
- [ ] T011 Run the runtime swipe check on real hardware with the operator. Verify: the operator ticks the row in `scratch/manual.md`. Left open for the operator. Moot: the phase was dropped, so no swipe exists to check.
- [x] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. Met: `implementation-summary.md` records the drop and the validator output, and `validate.sh --strict` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed, or its deferral recorded with the operator

Closure note, 2026-12-19 (veil lane): the packet closed as superseded, dropped per the 086 research recommendation (`app/design-system/styles/veil-provenance.md:33`). The phase was never built, so the three criteria are moot and stay unticked, not met. The decision is recorded (T002), the result is in `implementation-summary.md` and `validate.sh --strict` prints `RESULT: PASSED` (T012).
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
