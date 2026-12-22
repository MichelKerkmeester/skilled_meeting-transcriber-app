---
title: "Tasks: Phase 6: Enforcement and migration"
description: "Outline task list for phase 6 of the Skilled Transcriber component library. Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "Skilled Transcriber design system convention tests tasks"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 6: Enforcement and migration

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

`A` is `transcriber-app/native/sources/native-app`. `T` is `transcriber-app/native/tests/transcriber-tests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the parent research and this spec (`../research.md`, `spec.md`). Verify: the operator decisions this phase needs are answered in `../spec.md`.
- [x] T002 Render the screenshot reference set before any change (`transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: the render run writes the manifest and exits 0.
- [x] T003 [P] Rerun the measured-behavior commands in `spec.md`. Verify: they print the recorded numbers or the difference is noted.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Add raw-value rules with the ratchet (`transcriber-app/native/tests/transcriber-tests/design-system-convention-tests.swift`). Verify: a planted literal fails, its removal passes.
- [x] T005 Add look-alike recipe rules (`transcriber-app/native/tests/transcriber-tests/design-system-convention-tests.swift`). Verify: planted badge and card recipes fail.
- [x] T006 Sweep worst offenders (`transcriber-app/native/sources/native-app/insights-view.swift`, `transcriber-app/native/sources/native-app/settings-view.swift`) and the remaining main-window files. Verify: baseline rows for those files reach zero. Evidence: the z061 sweep drove every main-window file to zero on the five raw-value rules, the baseline Totals line reads `font 0, radius 0, padding 0, spacing 0, color 0 = 0 raw literals`, and both gate runs report `current=0 baseline=0` for each raw-value rule.
- [x] T007 Record the SwiftPM target decision (`decision-record.md`). Verify: the file names the choice and its reasons.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the suite (`transcriber-app/native`). Verify: `swift test` exits 0.
- [x] T009 Render the reference set again and compare (`transcriber-app/assets/screenshots/`). Verify: no unapproved changed picture.
- [x] T010 Update component pages, catalogs, playbooks and the pending app changelog (`transcriber-app/design-system/components/`, `transcriber-app/changelog/`). Verify: `rg -n` finds each new component name in its doc page.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Every P0 requirement in `spec.md` passes its acceptance check (REQ-001 ratchet planted test passes, REQ-002 every raw-value rule reports `current=0 baseline=0` in both gate runs, REQ-003 the planted badge and card recipe tests pass)
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `../research.md`
<!-- /ANCHOR:cross-refs -->

---
