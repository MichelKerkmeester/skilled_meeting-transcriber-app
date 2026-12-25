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

A person meets it on every list row, Today card, the Up next line, chip, sidebar row, search result and template row that has item actions. The floating panel starts at a derived screen point, then flips and clamps inside the screen's visible frame.

---

## 2. HOW IT WORKS

### The modifier and the registry

`.transcriberItemContextMenu` attaches a background `TranscriberSecondaryClickRegion` that takes no hit test, so primary clicks, double clicks and drags still reach the row. The region registers its window frame and press closure with `TranscriberSecondaryClickRegistry`, which keeps one local event monitor per window for right clicks and Control-clicks. Later registrations are topmost, a press in no region is ignored, a press during a drag is ignored, and a right click on selectable text keeps the native text range menu. The monitor is removed when the last region of a window is dismantled. A disabled item or one with no actions registers no region.

### Placement, presenter and keys

`TranscriberContextMenuHostBridge.present` builds a `TranscriberMenuPanelRequest` and presents it through `TranscriberMenuPanelHost`. The request stores the secondary click's `pointX` and the item anchor. The floating panel's top-left starts at the derived screen point whose x is that `pointX` and whose y comes from the item anchor's `minY`, not from the pointer's y. `TranscriberMenuPanelLayout.place` then flips and clamps the panel inside the screen's visible frame with the 12-point context margin. `TranscriberContextMenuCoordinator` keeps one optional request and one `TranscriberActionPanelState`, so a second request replaces the first. The live host closes on an outside click, Escape, window resize, window resign or sheet presentation and installs no scroll-wheel monitor for this item-menu path. The surface's `onClose` restores focus to its search field.

Shift-F10 and the context-menu key map to the item menu command, the panel owns arrows, Return and Escape through its key monitor, and the region exposes a Show actions accessibility action so VoiceOver reaches the same menu. The panel keeps the search field identifier `actionPanel.query`, searches, pages and runs every action the item already defines. The item title draws as the first group header in the anchored menu, and Command-K draws the item title above its item group and the page name above the global group.

### Surfaces

Meetings rows, Today cards and the Up next line, the Activity and Dictations rows, People rows, Dictionary, Models, Shortcuts, the Chat index, history and composer skill rows, browser folder rows, sidebar tabs, the meeting page, transcript bubbles, the speaker chip, search results and template rows adopt the modifier with their existing item-action builders. Insights and voice samples have no item actions: Insights uses page buttons, and a voice sample plays from its person's row, whose menu deletes it.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Handler | TranscriberContextMenuHostBridge.present derives the screen point and presents through the live floating host |
| `native/sources/native-app/design-system/organisms/menu-panel.swift` | Shared | TranscriberMenuPanelLayout.place flips and clamps the floating panel inside the screen visible frame with the context margin |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Shared | line 151: register keeps one visible region and its press closure for the window registry |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Shared | line 209: trigger opens the item menu from its Show actions accessibility action |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Shared | line 268: TranscriberSecondaryClickRegion reports a secondary click without taking hit tests |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Handler | line 349: TranscriberContextMenuCoordinator holds one request and one TranscriberActionPanelState |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Handler | line 608: TranscriberItemContextMenuPresenter draws the catcher and the anchored action panel |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Shared | line 712: transcriberItemContextMenu attaches the anchored menu to an item view |
| `native/sources/native-app/design-system/molecules/list-row.swift` | Shared | line 44: actionPanelWidth holds the panel width in TranscriberListMetrics |
| `native/sources/native-app/design-system/organisms/action-panel.swift` | Shared | line 830: TranscriberActionPanel draws the shared panel and its section headers |
| `native/sources/native-app/list-keyboard.swift` | Handler | line 39: TranscriberListCommand carries the context menu command |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | line 545: TranscriberItemContextMenuPresenter mounts once over the window |
| `native/sources/native-app/meetings-row-shell.swift` | Handler | line 90: transcriberItemContextMenu attaches the meeting item actions to a row |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/item-context-menu-tests.swift` | Automated test | Checks the request, region registry, command mapping and coordinator state cases |
| `native/tests/transcriber-tests/item-context-menu-convention-tests.swift` | Automated test | Checks the native menu scan and the 21 surveyed surfaces with probe cases |
| `native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Automated test | Draws the seven anchored context menu fixture pictures |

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
