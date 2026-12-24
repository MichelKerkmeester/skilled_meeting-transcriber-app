---
title: "Tasks: Settings page navigation"
description: "Task list for the Settings page header, adaptive navigation, search header, form in cards, loading placeholder, Meetings title and About rows."
trigger_phrases:
  - "settings page navigation tasks"
  - "settings page verification checklist"
importance_tier: "normal"
contextType: "general"
---
# Tasks: Settings page navigation

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core + level2-verify | v2.2 -->



---

<!-- ANCHOR:notation -->
## Task Notation

A checked task has evidence in `implementation-summary.md`.

<!-- /ANCHOR:notation -->

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Review the d1220 and r1221 boards, their picks and the earlier uncommitted changes.

<!-- /ANCHOR:phase-1 -->

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Settings header with Find, Ask and Actions, and the Actions panel.
- [x] T003 Side list at 1024 points and wider, header tabs below.
- [x] T004 Full-width search header, results header, empty state and Back to results.
- [x] T005 Form in cards with section titles in a 784 point column.
- [x] T006 Loading placeholder while the first availability scan runs.
- [x] T007 Stable Meetings title with a checked Jump to section panel.
- [x] T008 About version line and license rows.

<!-- /ANCHOR:phase-2 -->

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Tests for the threshold, results labels, loading and About.
- [x] T010 Renders, catalog, playbook, changelog and design-system docs.
- [x] T011 Build, gate twice and run the checkers.
- [x] T012 Review fixes: one Actions button and Command-K owner, whole rows in every action panel, one Command-F, the component entries, behavior tests, and the 23-about-full, 31e and 33 renders.
- [x] T013 Rebuild, gate twice, re-take the changed renders and rerun the checkers.
- [x] T014 Second review fixes: one Find route that lands in the settings search, focus returns after the Actions panel, the icon rail's Search tooltip, a pinned paste destination in the renders and captions that match their pictures.
- [x] T015 Rebuild, gate twice, compare the whole picture set with the committed one and rerun the checkers.
- [x] T016 Third review fixes: Command-F in the main window reaches the settings search, Find, Actions and field clicks end a recording, the caret returns to the field that held it, and every document names the Settings exception.
- [x] T017 Rebuild, gate twice, compare the whole picture set and rerun the checkers.
- [x] T018 Fourth review fixes: one Find route for the key and the menu that answers in the window with the keyboard, Settings named a page in every document, comment and help text, and the picture index with the source of each re-take.
- [x] T019 Rebuild, gate twice and rerun the checkers.

<!-- /ANCHOR:phase-3 -->

<!-- ANCHOR:completion -->
## Completion Criteria

Every acceptance row is Met and strict validation passes.

<!-- /ANCHOR:completion -->

<!-- ANCHOR:cross-refs -->
## Cross-References

See `spec.md`, `plan.md`, `acceptance-criteria.md` and `implementation-summary.md`.

<!-- /ANCHOR:cross-refs -->
