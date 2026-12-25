---
title: "Reorder sidebar items and sections"
description: "A person drags sidebar rows or whole sections, or uses their menus and VoiceOver actions, and the app keeps both orders."
trigger_phrases:
  - "reorder sidebar items"
  - "sidebar order"
  - "move sidebar item"
  - "move sidebar section"
  - "reset sidebar order"
version: 1.0.0.0
---

# Reorder sidebar items and sections

## 1. OVERVIEW

A person drags sidebar rows or whole sections, or uses their menus and VoiceOver actions, and the app keeps both orders.

A person changes the order in the dashboard sidebar. The row and section orders survive a relaunch through the `dashboard.sidebar.order.v1` preference.

---

## 2. HOW IT WORKS

`SidebarOrder.tabs` splits the saved string into `DashboardTab` values, keeps the ids that are in `SidebarOrder.defaults`, drops duplicates and appends every missing default. Section tokens such as `section:capture` are not destinations, so an earlier reader skips them. `encode` takes the row array and an explicit section order, writes every section token once before the row tokens and repairs unknown, repeated or missing sections without dropping one. A value without tokens keeps Library, Capture, App. `sectionOrder` reads the tokens, `allSections` draws all three groups, and `sections` and `displayOrder` keep their existing Library and Capture meaning.

A row in `SidebarOrder.defaults` outside the App section gets `SidebarDragSourceModifier` and `SidebarDropModifier`. Dragging shows a capsule marker above or below a row, and the drop calls `SidebarOrder.inserting`, which preserves the section tokens. `SidebarOrder.acceptsDrop` keeps a row inside its own section, and "Move up" and "Move down" step to the neighbours `SidebarOrder.neighbors` finds there.

Each section heading gets `SidebarSectionDragSourceModifier`, and its whole block gets `SidebarSectionDropModifier`. The heading shows an open hand on hover and requests a closed hand through `SidebarDragSession`, while macOS owns the pointer during the system drag. Release, cancellation, a hidden heading and a window without the keyboard restore the arrow. Movable destination rows keep the arrow because a click opens them. The pointer's half chooses the shared row-style mark above or below the block. The section payload `com.skilled.transcriber.sidebar-section` is exported beside `com.skilled.transcriber.sidebar-tab` and `app.transcriber.local-filing`, so row, section, folder and meeting drags never show one another's marks. Rows inside the section keep their own drops, and a shared physical-release guard clears either mark.

App moves with Chat, Terminal and the model preparation card directly above its heading. Search, Start meeting and the header stay at the top, and Settings stays at the foot. The first drawn heading carries `SidebarRowKey.top`, while `rowOrder` and `SidebarRailLogic.scrollingTabs` follow the shown order. `numberedDisplayOrder` places Chat at App's position for the number keys, View menu, Shortcuts page and rail tooltips. Terminal keeps its direct action and Settings keeps Command-comma.

Heading menus and the menus of movable rows offer "Move section up", "Move section down" and "Reset sidebar order", with the missing boundary disabled. Headings take keyboard focus and offer VoiceOver actions and a drag hint. Moves animate with `TranscriberMotion` and honor Reduce Motion. Reset stores an empty string, which restores the default rows and Library, Capture, App.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/sidebar-order.swift` | Shared | line 12: SidebarOrder stores the saved order and computes moves and insertions |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Handler | Reads the saved order and applies the drag and context menu modifiers |
| `native/sources/native-app/app-state.swift` | Shared | Declares the `DashboardTab` ids that the order stores |
| `native/sources/native-app/design-system/atoms/drag-hand-cursor.swift` | Shared | `TranscriberDragHandCursorModifier` and `DragHandCursorOwner` show and clear the section heading pointer |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/window-appearance-tests.swift` | Automated test | Checks `SidebarOrder` restoration, moves, insertion boundaries and persistence |
| `native/tests/transcriber-tests/sidebar-layout-tests.swift` | Automated test | Checks that a drop and a move stay within a section and that the neighbours come from the same section |
| `native/tests/transcriber-tests/sidebar-section-order-tests.swift` | Automated test | Checks section tokens, damaged values, whole-section moves, number keys, payload separation, menus, VoiceOver and picture states |
| `native/tests/transcriber-tests/sidebar-state-shots.swift` | Rendered fixture | Declares Capture first, App first, a section drop mark and Capture first in the rail without using the operator's preference domain |
| `native/tests/transcriber-tests/drag-hand-cursor-tests.swift` | Automated test | Checks the section session boundaries and that movable rows do not take the hand |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/sidebar-order.md`
- Origin: fork-changed (raycast-layout-search-sidebar)

Related references:
- [sidebar.md](sidebar.md) - The sidebar that shows the saved order
- [settings-window.md](settings-window.md) - The settings screen reached from the sidebar
