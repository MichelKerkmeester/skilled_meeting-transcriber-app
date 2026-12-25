---
title: "Feature Specification: Show a cut folder name whole in the sidebar"
description: "A folder name longer than its sidebar row shows whole beside the row under the pointer."
trigger_phrases:
  - "sidebar full names"
  - "folder tooltip"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Show a cut folder name whole in the sidebar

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
| **Branch** | `join-1225`, forwarded to `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25: "Also long folder names are not visible in side menu nav, on hover show tooltip with full name if trancated".

### Problem Statement
The 196 point column cuts a long folder name, and nothing the operator noticed shows the rest of it.

### Purpose
A person reads the whole name by resting the pointer on the row.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 48b5b3435:app/native/sources/native-app/design-system/organisms/sidebar-view.swift | grep -n "\[path, SidebarTreeKeys"
1205:            .help([path, SidebarTreeKeys.heldText(heldSelection)].compactMap { $0 }.joined(separator: ", "))
```

The row had a system tooltip with the whole path, yet the operator saw none. Why it stayed away is not proven.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A folder row of the sidebar tree whose name is cut.
- The title of the running meeting above the list, the only other sidebar text that can be cut.
- The folders above the folder on a second line, as the system tooltip had them.

### Out of Scope
- Names that fit. They keep the system tooltip.
- The rail, which draws no names, and the lists of the Meetings page.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift` | Modify | Measure, wait and publish the name |
| `app/native/sources/native-app/dashboard-root-view.swift` | Modify | Draw the name over the window |
| `app/native/tests/transcriber-tests/` | Modify | Tests and a picture |
| `app/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/design-system/organisms/sidebar-view.swift
app/native/sources/native-app/dashboard-root-view.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | A cut folder name shows whole beside its row after half a second. | Name tip tests, pictures at 100 and 150 percent |
| REQ-002 | A name that fits shows nothing new. | Name tip tests |
| REQ-003 | Only the row under the pointer is measured, so resizing costs no more. | Performance and resize suites pass |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-004 | A press, a drag, an open menu or leaving the row puts the name away. | Read in the code, tried by the operator |
| REQ-005 | Documents and changelog are true. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The sidebar and resize suites print `issues 0`.
- **SC-002**: The operator reads a long folder name in the installed version.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Risk | Two tooltips show at once | Low | The system tooltip is empty while a name is cut |
| Risk | The name covers the page beside it | Low | It takes no clicks and leaves with the pointer |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: Rows without the pointer publish and measure nothing.

### Security

- **NFR-S01**: Nothing is stored.

### Reliability

- **NFR-R01**: VoiceOver reads the whole path of every folder as before.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A name longer than 320 points wraps.
- A narrow window gives the name the room up to its edge.
- A folded parent that holds the selected folder still names that folder.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 5/25 | One view and the window over it |
| Risk | 5/25 | Hover, drag and resize meet in the row |
| Research | 2/20 | Read in the code |
| **Total** | **12/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None that blocks.
<!-- /ANCHOR:questions -->

---
