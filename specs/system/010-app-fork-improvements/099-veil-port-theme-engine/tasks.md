---
title: "Tasks: Phase 099: veil-port-theme-engine"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port theme engine tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 099: veil-port-theme-engine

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

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `D/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree.
- [ ] T002 Confirm the operator decisions on bundled fonts and light themes are recorded as open in `R` section 6. Verify: `rg` prints both decision rows.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the theme model at `S/overlay-theme.swift` with conformance tests at `T/overlay-theme-conformance-tests.swift`. Verify: `swift test --filter OverlayThemeConformanceTests` passes for every built-in theme.
- [ ] T004 Add the .veiltheme codec at `S/overlay-theme-codec.swift` with round-trip and refusal tests at `T/overlay-theme-codec-tests.swift`. Verify: `swift test --filter OverlayThemeCodecTests` passes.
- [ ] T005 Add the Appearance page at `S/appearance-view.swift` with thumbnails. Verify: the page lists every theme and applies one in a render test.
- [ ] T006 Add the per-theme flags and the chrome guard test. Verify: no chrome view takes a theme colour outside overlay artwork.
- [ ] T007 Add the bundled fonts a ported theme uses, each beside its OFL text. Verify: `ls` of the font folder shows every font with its licence text.
- [ ] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [ ] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T011 Re-take the Appearance page and overlay renders per theme. Verify: the render log names each theme.
- [ ] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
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
