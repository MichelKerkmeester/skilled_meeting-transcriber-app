---
title: "Implementation Plan: Show a cut folder name whole in the sidebar"
description: "The row under the pointer measures its name and the window draws it whole."
trigger_phrases:
  - "sidebar full names plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Show a cut folder name whole in the sidebar

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app |
| **Storage** | None |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The row under the pointer measures its name. When it is cut, the window draws the whole name beside the row after a short rest.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator named the place and the behavior

### Definition of Done
- [ ] All acceptance criteria met
- [x] The suites of the changed files print `issues 0`
- [x] All checkers print `violations=0`
- [x] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
An anchor preference read by the window, as the drag chip does

### Key Components
- **`SidebarNameProbe`**: measures the name and waits for the pointer to rest
- **`SidebarNameTipKey`**: hands the name and the bounds of the row up
- **`SidebarNameTipOverlay`**: draws the name over the window

### Data Flow
Hover puts the probe behind one name. The probe reports a cut name, then its rest, and the row publishes the name.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| Folder row | System tooltip with the path | Own tooltip when cut | Name tip tests, picture |
| Running meeting title | System tooltip | Own tooltip when cut | Read in the code |
| Rail | Tooltips with names | unchanged | Sidebar suites |

Required inventories:
- Every `lineLimit(1)` of `sidebar-view.swift`, with whether its text can be cut.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|---|---|---|
| Unit | Cut and not cut, second line, rest | `SidebarNameTipTests` |
| Regression | Sidebar, drag and resize | Their suites |
| Visual | A long nested folder at 100 and 150 percent | Reference pictures |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Shared heavy build slot | External | In use by the speed loop | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present test fails for a reason of this packet.
- **Procedure**: revert its commits. The system tooltip is back on every row.
<!-- /ANCHOR:rollback -->

---


---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|---|---|---|
| Setup | `d129-rel` at `48b5b3435` | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
