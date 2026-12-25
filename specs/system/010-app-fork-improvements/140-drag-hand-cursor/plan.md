---
title: "Implementation Plan: Show a hand over everything that can be dragged"
description: "One shared modifier owns the hand and every drag handle uses it."
trigger_phrases:
  - "drag hand cursor plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Show a hand over everything that can be dragged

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
A shared modifier turns hover and drag state into a pointer. The four places tell it only whether a drag runs.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator named both hands and when they show

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The suites of the changed files print `issues 0`
- [ ] All checkers print `violations=0`
- [ ] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One modifier with one owner of the pointer

### Key Components
- **Modifier**: takes whether a drag runs, follows hover by itself
- **Owner**: decides between open hand, closed hand and arrow, testable without a screen
- **Places**: notes block, folder grip, section heading, Insights card

### Data Flow
Hover and drag state go to the owner. It sets the pointer only when the answer changes.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| Notes block grip | Own drag | hand | Block handle tests |
| Folder grip | System drag | hand as far as the system allows | Sidebar tests |
| Section heading | System drag | hand as far as the system allows | Section tests |
| Insights grip and heading | Own drag | hand | Insights tests |

Required inventories:
- Every `DragGesture`, `onDrag`, `draggable` and `TranscriberGripDots`, with yes or no and why.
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
| Unit | Owner states and cleanup | `DragHandCursorTests` |
| Source | One shared part | `DragHandCursorTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Joined version with packets 137 and 138 | Internal | In test | Build goes on, the join waits |
| Shared heavy build slot | External | In use by the tests | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present test fails for a reason of this packet.
- **Procedure**: revert its commits. The arrow is back everywhere.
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
| Setup | The joined version | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Close and landing |
<!-- /ANCHOR:phase-deps -->

---
