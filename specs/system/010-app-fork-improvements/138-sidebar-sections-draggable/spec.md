---
title: "Feature Specification: Drag whole sections of the sidebar to another place"
description: "A person drags Library, Capture or App to another place in the sidebar, and the order is kept."
trigger_phrases:
  - "sidebar sections draggable"
  - "move sidebar section"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Drag whole sections of the sidebar to another place

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|---|---|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-25 |
| **Status** | In progress |
| **Created** | 2026-12-25 |
| **Branch** | `pkt-138` from `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25: "we also want to be able to drag the side bar nav categories, currently you can only drag n drop items within a category, but should also be possible to for example place capture above library".

### Problem Statement
Rows move within their section, but the sections stand in one fixed order. A person who mostly dictates has Capture under Library for good.

### Purpose
A person puts the section they use most at the top.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ grep -n 'SidebarSection.allCases' app/native/sources/native-app/sidebar-order.swift
```

`SidebarOrder.sections(from:)` walks `SidebarSection.allCases`, so the order of the sections lives in code. The App section is drawn apart, by `sidebarFooter`, after the others.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The heading of Library, Capture and App can be dragged above or below another section. The section moves with all its rows, folders included, and a drop mark shows where it lands.
- The same moves without a pointer: Move section up and Move section down in the right-click menu of the heading and of its rows, and as VoiceOver actions of the heading.
- The order is kept between launches. Reset sidebar order also puts the sections back.
- The number keys, the View menu, the Shortcuts page and the narrow icon rail follow the shown order.
- Tests, pictures, component page, catalog, playbook, sk-cli and sk-code pages and the changelog.

### Out of Scope
- Moving a row into another section. The request names whole categories.
- Renaming, hiding or adding a section.
- The Settings row, Search, Start meeting and the header, which stay where they are.
- Dragging a section in the narrow icon rail, which shows no section names.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/sidebar-order.swift` | Modify | The order of the sections, its moves, drag, drop and menu |
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | Modify | Draws all three sections from the order, wide and as a rail |
| `app/native/tests/transcriber-tests/sidebar-section-order-tests.swift` | Create | Order, storage, number key and drawing tests |
| `app/native/tests/transcriber-tests/` | Modify | A picture of a moved section and of a drag |
| `scripts/gate-config.sh`, `app/scripts/run_ci_test_shard.sh` | Modify | The new suite |
| `app/`, `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/sidebar-order.swift
app/native/sources/native-app/design-system/organisms/sidebar-view.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | A section dropped above or below another stays there with all its rows. | Move tests pass for each of the three sections |
| REQ-002 | Without a change by the person the sidebar looks and works as before. | The present sidebar tests pass unchanged |
| REQ-003 | A row order saved by an earlier version stays valid, and moving a row keeps the order of the sections. | Tests with saved orders of today pass |
| REQ-004 | The number keys, the View menu and the rail follow the shown order from top to bottom. | Tests on keys and rail pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-005 | Every move works from a menu and by VoiceOver. | Action tests pass |
| REQ-006 | A section drag, a row drag, a folder drag and a meeting drag never take each other's drop. | Tests on the drop rules pass |
| REQ-007 | Reset sidebar order restores rows and sections. | A test |
| REQ-008 | Documents, both skills and the changelog are true. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The sidebar suites and the new one print `issues 0`.
- **SC-002**: Capture above Library, App on top and a drag are drawn and looked at, wide and as a rail, at 100 and 150 percent.
- **SC-003**: The operator puts Capture above Library in the installed version.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | The joined version that holds packets 134 to 136 | Conflicts in shared documents | Branch from it, join by hand after packet 137 |
| Risk | Number keys change with the order | Medium | They already follow a moved row, and the hint on each row shows the key |
| Risk | A long folder tree makes Library a tall drop target | Medium | The mark stands at the edge of the section, by the half the pointer is in |
| Risk | The list scrolls to the wrong place because its top is tied to Library | Medium | The first drawn section carries the top mark |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: At rest the sidebar draws no new view but the drag source of each heading. A drag changes only the drop mark until it lands.

### Security

- **NFR-S01**: Only names of sections and destinations are stored.

### Reliability

- **NFR-R01**: Unknown, double or missing section names never lose a section.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A section dropped on itself changes nothing.
- The first section has no Move section up, the last no Move section down.
- A model that is being prepared shows its status card above App, wherever App stands.
- Private mode hides the terminal row, and the App section still moves.
- A short window scrolls every row, Settings last, in the shown order.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 9/25 | Two source files and their tests |
| Risk | 10/25 | Drops, number keys and scroll positions share the order |
| Research | 2/20 | The row drag shows the pattern |
| **Total** | **21/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None that blocks. Decision: App moves like the other two, and Settings stays at the foot.
<!-- /ANCHOR:questions -->

---
