---
title: "Implementation Plan: Clear section headings in Models and Shortcuts and a conflict button that acts"
description: "One prominent form of the shared list heading for Models and Shortcuts, and a conflict button that starts the repair or goes to the next conflict."
trigger_phrases:
  - "settings section headings and conflict button plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Clear section headings in Models and Shortcuts and a conflict button that acts

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|---|---|
| **Language/Stack** | Swift with SwiftUI on macOS 14.2 or later |
| **Framework** | The design system of the app, AppKit for panels |
| **Storage** | None changed, the default keys only |
| **Testing** | Swift Testing suites in `app/native/tests/transcriber-tests` |

### Overview
The shared heading gains one prominent form that both pages ask for. The conflict button gets a small rule that picks its next row and starts the present Replace shortcut step. Suites, a pixel test and pictures prove it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [ ] The operator lifted the pause of 2026-12-25, and round 14 of the design loop is joined

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The touched suites print `issues 0`
- [ ] Both pages looked at in pictures at 100 and 150 percent
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One shared component with a named form

### Key Components
- **TranscriberListSectionHeader**: draws the quiet or the prominent form. Without a shared form each page would invent its own heading
- **ShortcutConflictLogic**: names the next conflicted row after the selected one
- **conflictChip**: shows that row, and starts `startRecording` when it is the only one

### Data Flow
The table state already lists the conflicts in table order. The button reads the selected row, asks for the next one and calls `showRow` or `startRecording`.
<!-- /ANCHOR:architecture -->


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
| Unit | Next conflict, one conflict, a hidden row, default keys | `shortcuts-table-tests.swift` |
| Unit | Size and ink of the prominent heading | `design-system-molecule-tests.swift` |
| Visual | Both pages at 100 and 150 percent, narrow, wide and low | `ScreenshotReferenceRenderTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The shared heavy build slot, and the join of round 14 part `l2-settings-models`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a suite of Models or Shortcuts fails for a reason of this packet.
- **Procedure**: revert the commits of this packet. No stored data changes.
<!-- /ANCHOR:rollback -->

---
