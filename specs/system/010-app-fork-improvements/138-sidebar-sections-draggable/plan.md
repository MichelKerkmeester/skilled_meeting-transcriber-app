---
title: "Implementation Plan: Drag whole sections of the sidebar to another place"
description: "Keep the order of the sidebar sections beside the order of its rows and draw all three sections from it."
trigger_phrases:
  - "sidebar sections draggable plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Drag whole sections of the sidebar to another place

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app |
| **Storage** | The present preference `dashboard.sidebar.order.v1`, which also names the sections |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The order of the sections joins the saved order of the rows in one value. The wide sidebar, the rail, the number keys and the View menu already read that value, so they follow by themselves.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] The operator named the result: Capture above Library

### Definition of Done
- [x] All acceptance criteria met
- [x] The suites of the changed files print `issues 0`
- [x] All checkers print `violations=0`
- [x] This packet passes strict validation
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One stored value, read by every surface that shows the order

### Key Components
- **Saved value**: section names stand as tokens of their own, such as `section:capture`, in the string of the row order. Earlier versions skip names they do not know, and a value without them gives today's order
- **SidebarOrder**: `sectionOrder(from:)`, move and insert for sections, and row moves that keep the section names
- **Heading**: drag source with a payload type of its own, right-click menu and VoiceOver actions
- **Section block**: the drop target, with the mark above or below the whole section

### Data Flow
A drop writes the saved value once. The sidebar, the menu bar and the Shortcuts page watch that value and draw again.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---|---|---|---|
| `navigationRows` and `sidebarFooter` | Library and Capture, then App | one list in the saved order | Present layout tests unchanged |
| Icon rail | Same groups under rules | same order, App included | Rail tests |
| `SidebarShortcuts.destinations` | Numbers from the top, Chat last | follows the shown order | Key tests |
| `rowOrder` and `SidebarRowKey.top` | Scroll positions | follow the first drawn section | Reveal tests |
| View menu and Shortcuts page | Read the preference | unchanged code | Present tests |

Required inventories:
- Every reader of `SidebarOrder`, `SidebarSection.allCases`, `numberedFooter` and `footer`.
- Every drop type the sidebar takes today.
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
| Unit | Order, storage, moves, keys, drop rules | `SidebarSectionOrderTests` |
| Rendered | Headings and rows from top to bottom, wide and as a rail | `RenderedViewProbe` |
| Visual | Capture first, App first, a drag, at 100 and 150 percent | `ScreenshotReferenceRenderTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|---|---|---|---|
| Joined version with packets 134 to 136 | Internal | In test | Build goes on, the join waits |
| Shared heavy build slot | External | In use by the tests | Compile waits |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a present sidebar test fails for a reason of this packet.
- **Procedure**: revert its commits. Earlier code skips the section names in the saved value, so the row order stays.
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
