---
title: "Implementation Plan: Phase 84: sidebar-shortcut-renumber"
description: "Derive the sidebar keys from the saved row order instead of a fixed table, and rebuild the View menu items when that order changes. Proven by the sidebar suites, two gate runs, the build and the installed app."
trigger_phrases:
  - "sidebar shortcut renumber plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 84: sidebar-shortcut-renumber

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9 |
| **Framework** | SwiftUI sidebar, AppKit main menu |
| **Storage** | `UserDefaults`, key `dashboard.sidebar.order.v1` (unchanged) |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
`SidebarShortcuts` turns the saved order into numbered rows: `SidebarOrder.displayOrder` plus Chat, Models and Shortcuts, zipped with 1 to 9. The sidebar passes its saved order to every hint and tooltip. `AppDelegate` tags its destination items, and on `UserDefaults.didChangeNotification` it rebuilds them at the top of the View menu when the saved order differs from the one it built from.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate.sh` twice ends `gate exit=0`, and `fork.sh build` ends with `ok`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Derived value from saved state

### Key Components
- **`SidebarShortcuts.destinations(in:)`**: the one source of keys, used by the hints, tooltips and View menu.
- **`AppDelegate.refreshDestinationItems(in:)`**: rebuilds the View menu items when the saved order changed.

### Data Flow
A drag writes the saved order through `@AppStorage`. The sidebar redraws with the new keys, and the defaults change notification makes the delegate rebuild the menu from the same function.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`swift test --filter 'SidebarShortcutTests|SidebarSectionTests|noTimelineRow'` passes 11 tests, then the full gate runs twice. A manual check in the installed app drags a row and reads its hint.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

None beyond the existing app.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: wrong keys or a missing View menu item in the installed app. Revert the fork commit and reinstall the previous app from the dated backup that `fork.sh install` prints.
<!-- /ANCHOR:rollback -->

---
