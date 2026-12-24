---
title: "Tasks: Phase 100: veil-port-overlay-artwork"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port overlay artwork tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 100: veil-port-overlay-artwork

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

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree.
- [x] T002 Confirm the 064 placement decision still holds at `064-meeting-now-overlay/spec.md:81` and `:132`. Verify: both lines read Inside Skilled Transcriber window.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the animated backgrounds at `S/overlay-artwork/animated-backgrounds.swift` with snapshot tests. Verify: snapshots pass at the fixed sizes.
- [x] T004 Add the Metal shader layer at `S/overlay-artwork/shader-background.swift` with a compile test and a quality fallback. Verify: the compile test passes and the fallback renders without Metal.
- [x] T005 Add the fourteen compositions at `S/overlay-artwork/compositions.swift` with snapshot tests. Verify: each composition renders at the fixed sizes. Veil's `ThemeLayout` has thirteen cases (classic plus twelve named layouts); the fourteen files under `Sources/Veil/Compositions/` add `ThemeGrid.swift` and `CardParts.swift`, and all fourteen files are ported, with every composition rendering at 1120x790 and 520x600.
- [x] T006 Add the urgency motion at `S/overlay-artwork/urgency-motion.swift` with reduced-motion tests. Verify: the reduced-motion setting removes the motion.
- [x] T007 Host the artwork layer in `S/meeting-now-overlay-view.swift` behind the card. Verify: the overlay render shows artwork inside our window and nowhere else.
- [x] T008 Register the new suite in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints the suite name inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [x] T011 Re-take the overlay renders old and new side by side. Verify: the render log names both sets. The before-start, started, no-link and narrow renders were re-taken and four new artwork renders (Terminal, Aurora, Lo-fi Rain, Nebula) sit beside them.
- [x] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
