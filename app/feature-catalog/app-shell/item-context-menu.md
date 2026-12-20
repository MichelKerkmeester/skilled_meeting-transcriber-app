---
title: "Item context menu"
description: "Right-clicking, Control-clicking or pressing Shift-F10 on an item opens the shared action panel anchored to it with only that item's actions, and Command-K labels its item and page groups."
trigger_phrases:
  - "item context menu"
  - "anchored action panel"
  - "right click item actions"
  - "shift f10 actions"
version: 1.0.0.0
---

# Item context menu

## 1. OVERVIEW

Right-clicking, Control-clicking or pressing Shift-F10 on an item opens the shared action panel anchored to it with only that item's actions, and Command-K labels its item and page groups.

A person meets it on every list row, the Up next line, chip, sidebar row, search result and template row that has item actions. The panel opens below the item, flips above near the bottom edge and clamps inside the window.

---

## 2. HOW IT WORKS

### The modifier and the registry

`.muesliItemContextMenu` attaches a background `MuesliSecondaryClickRegion` that takes no hit test, so primary clicks, double clicks and drags still reach the row. The region registers its window frame and press closure with `MuesliSecondaryClickRegistry`, which keeps one local event monitor per window for right clicks and Control-clicks. Later registrations are topmost, a press in no region is ignored, a press during a drag is ignored, and a right click on selectable text keeps the native text range menu. The monitor is removed when the last region of a window is dismantled. A disabled item or one with no actions registers no region.

### Placement, presenter and keys

`MuesliContextMenuLayout.place` computes the panel placement from the item's bottom edge plus a 2 point gap, flips it above when there is no room below, clamps x between the window margins and never lets the panel exceed the action panel's own capped size. `MuesliContextMenuCoordinator` keeps one optional request and one `MuesliActionPanelState`, so a second request replaces the first. `MuesliItemContextMenuPresenter` draws the outside-click catcher and `MuesliActionPanel` at the placement, sends the query and actions through the coordinator, and closes on an outside click, Escape, a scroll, window resize, window resign or sheet presentation. The surface's `onClose` restores focus to its search field.

Shift-F10 and the context-menu key map to the item menu command, the panel owns arrows, Return and Escape through its key monitor, and the region exposes a Show actions accessibility action so VoiceOver reaches the same menu. The panel keeps the search field identifier `actionPanel.query`, searches, pages and runs every action the item already defines. The item title draws as the first group header in the anchored menu, and Command-K draws the item title above its item group and the page name above the global group.

### Surfaces

Meetings rows and the Up next line, the Activity, Dictations and Vidshot rows, People rows, Dictionary, Models, Shortcuts, the Chat index, history and composer skill rows, browser folder rows, sidebar tabs, the meeting page, transcript bubbles, the speaker chip, search results and template rows adopt the modifier with their existing item-action builders. Insights, Time Turner and voice samples have no item actions: Insights uses page buttons, Time Turner is off by design, and a voice sample plays from its person's row, whose menu deletes it.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Shared | line 50: MuesliContextMenuLayout computes below, flip and clamp with place |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Shared | line 150: register keeps one visible region and its press closure for the window registry |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Shared | line 208: trigger opens the item menu from its Show actions accessibility action |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Shared | line 267: MuesliSecondaryClickRegion reports a secondary click without taking hit tests |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Handler | line 348: MuesliContextMenuCoordinator holds one request and one MuesliActionPanelState |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Handler | line 607: MuesliItemContextMenuPresenter draws the catcher and the anchored action panel |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Shared | line 710: muesliItemContextMenu attaches the anchored menu to an item view |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-list-row.swift` | Shared | line 22: actionPanelWidth holds the panel width in MuesliListMetrics |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 412: MuesliActionPanel draws the shared panel and its section headers |
| `muesli-native/sources/muesli-native-app/muesli-list-keyboard.swift` | Handler | line 39: MuesliListCommand carries the context menu command |
| `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Handler | line 482: MuesliItemContextMenuPresenter mounts once over the window |
| `muesli-native/sources/muesli-native-app/meetings-view.swift` | Handler | line 2573: muesliItemContextMenu attaches the meeting item actions to a row |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/item-context-menu-tests.swift` | Automated test | Checks placement, the region registry, the command mapping and the coordinator state cases |
| `muesli-native/tests/muesli-tests/item-context-menu-convention-tests.swift` | Automated test | Checks the native menu scan and the 22 surveyed surfaces with probe cases |
| `muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the six anchored context menu fixture pictures |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/item-context-menu.md`
- Origin: fork-added (item-context-menu)

Related references:
- [meetings-list-keyboard.md](../meetings-library/meetings-list-keyboard.md) - The Meetings list and its action panel
- [dashboard-window.md](dashboard-window.md) - The window that hosts the item menu presenter
- [sidebar-order.md](sidebar-order.md) - The sidebar rows that adopt the anchored menu
