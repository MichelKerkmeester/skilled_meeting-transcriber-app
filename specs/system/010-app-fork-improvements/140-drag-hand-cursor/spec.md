---
title: "Feature Specification: Show a hand over everything that can be dragged"
description: "The pointer becomes an open hand over a drag handle and a closed hand while dragging."
trigger_phrases:
  - "drag hand cursor"
  - "hand over drag handles"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Show a hand over everything that can be dragged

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
| **Branch** | `pkt-140` from `d129-rel` |
| **Parent** | `specs/system/010-app-fork-improvements` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### User Request

The operator wrote on 2026-12-25, with a picture of the grip of a folder in the sidebar: "when hovering over a drag handler the cursor should change to hand open and closed when dragging".

### Problem Statement
Every grip keeps the arrow, so nothing but six dots says that it can be dragged.

### Purpose
A person sees at once what can be picked up, and that it is held.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ grep -rln "openHand" app/native/sources
```

Only `accessibility-permission-guide-controller.swift` uses the two hands. The notes blocks, the sidebar folders, the sections and the Insights cards keep the arrow.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Open hand over the grip of a notes block, a folder, an Insights card and over the heading of a sidebar section and of an Insights card.
- Closed hand from the start of the drag to the release, wherever the pointer is.
- The arrow comes back after a drop, a cancelled drag, a view that goes away and a window that loses the keyboard.
- One shared part for all of them.

### Out of Scope
- Rows that open something on a click and can also be dragged, such as meetings and destinations. A click is their first use.
- Sliders and the player, which are controls.
- Handles that resize.

### Files to Change

| File Path | Change Type | Description |
|---|---|---|
| `app/native/sources/native-app/design-system/atoms/drag-hand-cursor.swift` | Create | The shared part |
| `app/native/sources/native-app/design-system/molecules/block-handle.swift` | Modify | Notes blocks |
| `app/native/sources/native-app/design-system/organisms/sidebar-view.swift`, `app/native/sources/native-app/sidebar-order.swift` | Modify | Folder grip and section headings |
| `app/native/sources/native-app/insights-card-editing.swift` | Modify | Cards |
| `app/native/tests/transcriber-tests/drag-hand-cursor-tests.swift` | Create | Tests of the states |
| `scripts/gate-config.sh`, `app/scripts/run_ci_test_shard.sh` | Modify | The new suite |
| `app/`, `sk-cli--skilled-transcriber/`, `sk-code--skilled-transcriber/` | Modify | Documents follow |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:watch-set -->
### Watch Set

```text
app/native/sources/native-app/design-system/atoms/drag-hand-cursor.swift
app/native/sources/native-app/design-system/molecules/block-handle.swift
```
<!-- /ANCHOR:watch-set -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-001 | Over a handle the open hand shows, during a drag the closed hand. | State tests pass |
| REQ-002 | No hand stays behind. | Tests on drop, cancel, disappearing view and lost keyboard pass |
| REQ-003 | Clicks, drags, menus and keyboard of every handle work as before. | Present suites pass unchanged |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|---|---|---|
| REQ-004 | All handles use the one shared part. | A test reads the sources |
| REQ-005 | Component page, both skills and changelog are true. | All checkers print `violations=0` |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The new suite and the suites of the four places print `issues 0`.
- **SC-002**: The operator sees both hands in the installed version.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|---|---|---|---|
| Dependency | Packets 137 and 138 joined | Their handles are part of this | Branch from the joined version |
| Risk | A system drag sets its own pointer | Medium | A folder and a section use the system drag. The build summary says what the system allows |
| Risk | A hand that stays | Medium | One owner that sets and clears it, with tests |
<!-- /ANCHOR:risks -->

---


---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS

### Performance

- **NFR-P01**: Moving the pointer over a handle redraws no page.

### Security

- **NFR-S01**: Nothing is stored.

### Reliability

- **NFR-R01**: The pointer is set by one owner, so two handles cannot fight.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- A handle that hides while the pointer is on it gives the arrow back.
- A press without a move opens the menu and keeps the open hand.
- macOS 14 lacks the pointer styles of macOS 15, so the shared part covers both.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|---|---|---|
| Scope | 6/25 | One part, four places |
| Risk | 7/25 | Pointer state and system drags |
| Research | 2/20 | The permission guide shows the pattern |
| **Total** | **15/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None that blocks. Every handle is read as part of the request.
<!-- /ANCHOR:questions -->

---
