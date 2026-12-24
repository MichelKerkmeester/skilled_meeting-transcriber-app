---
title: "Tasks: Design re-review and approved changes"
description: "The ordered tasks of the design re-review, one per slice, with the checks before and after the build."
trigger_phrases:
  - "design rereview tasks"
  - "design rereview checklist"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Design re-review and approved changes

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Record the operator's answers (`decision-record.md`). Verify: the quotes and items stand in ADR-001, ADR-002 and ADR-007.
- [x] T002 Check the high-impact items against the lane code (`slices.md`). Verify: section 10 has a result for each of the 59 items.
- [ ] T003 Answer the eight checks at the landed head (`slices.md`). Verify: `git log` shows packets 120 to 127, and each answer names a file or a commit.
- [ ] T004 Take the full render set as the picture before the build (`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: `check_set.py` prints PASS for the folder outside the repository.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T005 Build slice A0, design system foundations, items A0-01 to A0-10, builder Sonnet (`app/native/sources/native-app/design-system/atoms/focus-ring.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 10 items.
- [ ] T006 Build slice A1, controls, notices and tokens, items A1-01 to A1-11, builder Sonnet (`app/native/sources/native-app/design-system/atoms/button-style.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 11 items.
- [ ] T007 Build slice A2, rows, menus, tables and the page bar, items A2-01 to A2-12, builder Sonnet, Opus for A2-06 (`app/native/sources/native-app/design-system/organisms/action-bar.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 12 items.
- [ ] T008 Build slice A3, seams between screens, items A3-01 to A3-13, builder Opus (`app/native/sources/native-app/dashboard-root-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 13 items.
- [ ] T009 [P] Build slice B, meetings and activity, items B-01 to B-19, builder Sonnet, Opus for B-04 (`app/native/sources/native-app/meetings-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 19 items.
- [ ] T010 [P] Build slice C, meeting page and recording, items C-01 to C-20, builder Sonnet, Opus for C-01 and C-06 (`app/native/sources/native-app/meeting-detail-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 20 items.
- [ ] T011 [P] Build slice D, notes editor, items D-01 to D-08, builder Opus (`app/native/sources/native-app/notes-block-editor.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 8 items.
- [ ] T012 [P] Build slice F, board, calendar and widgets, items F-01 to F-17, builder Sonnet, Opus for F-02, F-06 and F-07 (`app/native/sources/native-app/widgets/widgets-page.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 17 items.
- [ ] T013 [P] Build slice G, settings pages, items G-01 to G-12, builder Sonnet, Opus for G-09 (`app/native/sources/native-app/settings-page.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 12 items.
- [ ] T014 Build slice H, models, Shortcuts and About, items H-01 to H-08, builder Sonnet (`app/native/sources/native-app/models-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 8 items.
- [ ] T015 [P] Build slice J, people, Dictionary and Dictations, items J-01 to J-13, builder Sonnet, Opus for J-05 (`app/native/sources/native-app/people-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 13 items.
- [ ] T016 [P] Build slice L, chat and global search, items L-01 to L-08, builder Sonnet, Opus for L-02 (`app/native/sources/native-app/meeting-chat-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 8 items.
- [ ] T017 [P] Build slice M, first run, sheets and stop dialogs, items M-01 to M-09, builder Sonnet, Opus for M-03 (`app/native/sources/native-app/recording-confirmation.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 9 items.
- [ ] T018 [P] Build slice K, sidebar and Insights, items K-01 to K-10, builder Sonnet (`app/native/sources/native-app/design-system/organisms/sidebar-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 10 items.
- [ ] T019 [P] Build slice E, floating surfaces, items E-01 to E-13, builder Sonnet (`app/native/sources/native-app/design-system/organisms/meeting-now-overlay.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 13 items.
- [ ] T020 [P] Build slice I, templates, items I-01 to I-07, builder Sonnet, Opus for I-05 (`app/native/sources/native-app/meeting-templates-view.swift`). Verify: the focused tests pass, the gate passes twice with equal counts and the handoff lists all 7 items.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T021 Repair pictures that hide faults (`app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift`). Verify: every gallery fits its canvas.
- [ ] T022 Build items Z-03 to Z-11, one landing each (`app/design-system/components.json`). Verify: the pictures an item calls equal do not change by a byte, and its check passes.
- [ ] T023 Take the full render set and compare it (`app/assets/screenshots`). Verify: `check_set.py` prints PASS and every changed picture names an item.
- [ ] T024 Update design system, catalog, playbook, skills, README, roadmap and changelog (`app/design-system/DESIGN.md`). Verify: the document checkers print `violations=0` or PASS.
- [ ] T025 Run the build, two gates and the checkers at the closing head (`scripts/gate-config.sh`). Verify: zero failures and equal counts.
- [ ] T026 Close the Opus medium review of the final pictures (`acceptance-criteria.md`). Verify: no P0 or P1 finding is open after at most three rounds.
- [ ] T027 Hand the changed scenarios to the operator (`app/manual-testing-playbook/manual-testing-playbook.md`). Verify: the operator's result is written beside AC-021.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Slices and items**: See `slices.md`
- **Decisions**: See `decision-record.md`
- **Closure gate**: See `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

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

- [x] CHK-001 [P0] Requirements documented in `spec.md` section 4
- [x] CHK-002 [P0] Approach, files and order defined in `plan.md` section 4 and `slices.md` section 4
- [x] CHK-003 [P1] No file has two owners in stage 2, checked by script over the table in `slices.md` section 4
- [ ] CHK-004 [P1] The landed head is checked
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] `convention_check.py app` prints `violations=0`
- [ ] CHK-011 [P0] No native menu, picker or context menu is added
- [ ] CHK-012 [P1] The list of unpadded text buttons from A1-03 is empty
- [ ] CHK-014 [P0] Every commit that touches a Veil file holds nothing else and carries `Veil: held back`
- [ ] CHK-013 [P1] Comments keep the durable why and name no packet or task
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met
- [ ] CHK-021 [P0] Two gates pass with equal counts
- [ ] CHK-022 [P0] The Markdown corpus and the unreadable widget board keep every byte
- [ ] CHK-023 [P1] Each item has a test that fails without it, or says why it cannot
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No real person, company or meeting in fixtures, pictures or documents
- [ ] CHK-031 [P0] No new network call, and the audio consent of G-09 is asked before anything is sent
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Spec, plan, tasks and slices agree
- [ ] CHK-041 [P1] Design system, catalog, playbook and changelog describe the landed screens
- [ ] CHK-042 [P2] README and roadmap name the Widgets page
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Logs and render output stay outside the repository
- [ ] CHK-051 [P1] No scratch file is left
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 2/10 |
| P1 Items | 9 | 1/9 |
| P2 Items | 1 | 0/1 |

**Verification Date**: 2026-12-22, planning only. Nothing is built.
<!-- /ANCHOR:summary -->
