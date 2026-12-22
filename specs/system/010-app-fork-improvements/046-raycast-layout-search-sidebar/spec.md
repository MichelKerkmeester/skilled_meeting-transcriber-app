---
title: "Feature Specification: Phase 46: raycast-layout-search-sidebar"
description: "Fourth layout step of the Raycast redesign of Skilled Transcriber: the global search panel trades its chip row for a scope menu and shows one-line keyboard rows with an action bar and a Command-K panel, and the sidebar becomes denser with section headers, counts, a Search row and View menu keys on hover."
trigger_phrases:
  - "raycast layout search sidebar"
  - "phase 46 raycast"
  - "global search scope menu"
  - "sidebar section headers"
  - "sidebar shortcut hints"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 46: raycast-layout-search-sidebar

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/046` at `d5120de` and handed back as `scratch/046.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 46 of 46 |
| **Predecessor** | 045-raycast-layout-timeline-dictations |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `d5120de`, the gate passes twice apart from known load flakes, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the search and sidebar screenshots are redrawn and reviewed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the global search panel, its scope, rows, bar, panel and keys; the expanded and collapsed sidebar, its sections, rows, counts, hints and Search row; the View menu keys the hints name; the New tag look; their tests and screenshot fixtures; the catalog, playbook, design reference, user guide, READMEs and fork records. Other screens are not started. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `d5120de`, which carries the first three layout steps.
- Sections 3.5 and 3.8 of the 041 layout proposal and the operator decisions recorded below.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The global search panel carries a row of eleven scope chips that runs past the panel edge and scrolls sideways, and its results are three-line cards with a separate key legend. The sidebar rows are 36 points apart with no grouping, its search entry is a plain button with a "⌘F" label, and no row says which key opens it.

### Purpose
Bring both onto the shared Raycast pieces of the first three steps: one-line rows, keyboard selection, the action bar, the Command-K panel and the key cap.

### Operator Decisions
These came with the brief and bind the build:
1. The scope chips become a dropdown accessory on the right of the search field with a chevron, like the Meetings scope menu. Results become one-line rows with kind icons, keyboard selection and the action bar: Return opens, Command-K lists the actions. Nothing wraps or scrolls sideways.
2. The sidebar stays and gets denser: about 32 point rows, 11 point gray capital section headers grouped from the real destinations, counts as gray accessories, Command-1 to Command-9 hints on hover that match the real View menu, and a Search row at the top with its Command-F hint.
3. Open questions keep today's behavior: Command-F inside a meeting keeps find in transcript, and the New badges stay, restyled to the Raycast look with no blue.
4. The pinned sidebar column that ended the left-edge clipping stays.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/046   (d5120de)
Test run with 2034 tests in 184 suites passed after 50.545 seconds.
$ checkers (clean d5120de)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
$ View menu at d5120de
Command-1 Dictations, Command-2 Meetings; Command-3 to Command-9 unbound
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A scope menu beside the search field; one-line result and person rows; the action bar with the count, Return and Command-K; an action panel with Open, the person and paging actions and scope and date pages.
- Sidebar sections Library, Capture and App; 32 point rows; a Search row with the Command-F key cap; a Dictations count; the View menu key on hover and in the tooltip; reorder within a section.
- View menu items for Command-3 to Command-9 so every hint names a working key.
- The New tag as the neutral gray badge.

### Out of Scope
- Other screens; the meeting page find bar; Command-F routing.
- Installing the build or checking it in the running app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `global-search-layout.swift` | Create | Scope, rows, count line, panel items, key routing |
| `global-search-panel.swift` | Modify | Scope menu, one-line rows, action bar, action panel and its keys, caret back to the field |
| `sidebar-order.swift`, `sidebar-view.swift`, `new-feature-badge.swift` | Modify | Sections, shortcuts, row accessory, drop rule, 32 point rows, Search row, gray New tag |
| `app-delegate.swift`, `controller.swift`, `list-components.swift` | Modify | View menu from the shortcut list, the route it calls, a highlighted subtitle on the shared row |
| `global-search-layout-tests.swift`, `sidebar-layout-tests.swift`, `screenshot-reference-render-tests.swift`, `scripts/fork.sh` | Create / Modify | Five suites, two new shots and the search shots at the panel's size, suites registered |
| Catalog, playbook, design reference, user guide, READMEs, fork records, screenshots | Modify / Create | Records |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The scope chips become one menu on the right of the search field with a chevron; choosing a scope sets the request as a chip did |
| REQ-002 | Results and people are one-line rows with kind icons; up, down and Return work from the field; the action bar shows Return and Command-K, and the panel's keys own no menu shortcut |
| REQ-003 | Every sidebar hint names a key the View menu binds to that destination, Command-1 and Command-2 unchanged |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | Sidebar rows are about 32 points under Library, Capture and App headers, with a Search row on top and gray counts; the column does not clip |
| REQ-006 | The New tags stay and are gray, not blue; Command-F in a meeting is unchanged |
| REQ-007 | The search panel, the sidebar component and the dashboard screens that show the sidebar are redrawn and reviewed |
| REQ-008 | Catalog, playbook, design reference, user guide, READMEs and fork records follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The five new suites pass in both final gates.
- **SC-002**: `git apply --check` of `scratch/046.patch` exits 0 on a fresh `d5120de`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A hint names a key that does nothing | The sidebar teaches a wrong key | The View menu is built from the same list the rows read; a test checks each key against the real main menu |
| Risk | A new View menu key collides with a list key | A list shortcut breaks | The existing collision tests of every list screen pass against the new menu |
| Risk | Sections fight the saved free order | A drag lands a row under another header | The saved order stays one list; the UI refuses a cross-section drop and Move up and Move down use section neighbours, so every existing order test still passes |
| Risk | The panel's key monitor eats typing | The field stops editing | The monitor passes the arrows, Return and Escape to the field while the panel is closed and takes only Command and Control shortcuts no menu owns |
| Dependency | Patch on `d5120de` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still does not match the decisions is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
