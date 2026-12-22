---
title: "Implementation Plan: Phase 117: operator navigation and pages"
description: "How the operator navigation and page fixes land: the restored sidebar folder tree, one app-level page history router, the Insights sidebar row and migration, the Settings page with section history, chat window drag, live and zoom-scaled dropdown anchoring, docs, renders, build and two gates."
trigger_phrases:
  - "operator navigation and pages plan"
  - "sidebar folder tree plan"
  - "page history routing plan"
  - "settings page plan"
  - "dropdown placement plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 117: operator navigation and pages

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `~/transcriber-recovery/q061-work/bin/gate.sh` through `heavy-slot` |
| **Clone** | `/Users/michelkerkmeester/transcriber-recovery/lanes/n117/src`, branch `land` from the integration head `4f407c7c` |

### Overview

One packet carries six operator fixes across navigation and pages. `page-history-routing.swift` holds the pure mouse, swipe, page and action table that one app-level monitor in `controller.swift` routes. `sidebar-view.swift` restores the folder tree under the Meetings row with the design-system tokens and reuse of `FolderDropDelegate`. `sidebar-order.swift` adds Insights to the Capture defaults. `settings-page.swift` replaces the separate Settings window with a main window page carrying its own section navigation and `SettingsSectionHistory`. `chat-window-controller.swift` adds the root window drag strip behind its content. `menu-panel.swift`, `custom-panel.swift` and `date-field.swift` share live anchor frames, zoom-scaled placement math and anchor-screen visible frames. Docs, renders, build and two gates close the packet.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- Every one of the six operator requests has a code surface, a test surface and a render surface named in `spec.md`.
- The catalog, playbook, convention, raw literal and README checks are captured at the `4f407c7c` head as all zero.

### Definition of Done

- Every requirement R1 to R8 is met with observed evidence.
- Build prints its ok line, both gate runs pass with zero failures at or above 3772 tests and equal counts, the renders are re-taken and pass `check_set.py`, the raw literal scan prints raw=0 and all checkers print zero violations.
- Strict validation prints RESULT: PASSED with Status closed and git status is clean.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

- **Folder tree.** `FolderTreePresentation` in the design-system sidebar computes visible folders by depth and collapsed parents. Folder rows call `controller.openFolderBrowser(.folder(id))`, reuse `FolderDropDelegate` for reorder and `dropDestination(for:)` for meeting moves, and share the browser's `openFolderBrowser` state so selection and highlight stay in step. `openFolderBrowser` selects the Meetings page in the browser state so a sidebar click works from any page.
- **Page history routing.** `PageHistoryEvent` maps mouse button 3 to back, button 4 to forward and swipe delta sign to direction. `PageHistoryPage.resolve` picks the browser, document, settings or none from the selected tab and meetings navigation state. `PageHistoryRouter.action` maps directions to folder, meeting back or settings back and forward while blocking text fields, sheets, menus and other windows. The controller installs one local monitor in `start()` and performs the action.
- **Insights row.** `SidebarOrder.defaults` adds `.insights` after `.vidshots` in Capture. `SettingsSectionHistory`-like migration is the existing `tabs(from:)` missing-default append plus section filtering, which puts Insights at the end of Capture for a saved order and keeps every existing relative position. Numbered shortcuts and the View menu derive from the same display order.
- **Settings page.** `SettingsPageView` is the former window content without the window: in-page section navigation with `TranscriberToolbarTabs` and search, switching the existing panes, Models, Shortcuts and About. `AppState.settingsSectionHistory` backs the computed `selectedSettingsTab`, so every tab click, search hit and deep link pushes history and `settingsPageBack`/`settingsPageForward` step it. `openSettings`, `showModels`, `SettingsSearchIndex.open` and the sidebar and menu routes select `.settings` in the main window.
- **Chat drag.** The chat window content places `WindowDragStrip` behind its root view, above the base fill and beneath the SwiftUI controls, and keeps `isMovableByWindowBackground` and `ChatWindowFrameStore` persistence.
- **Dropdown anchoring.** `TranscriberMenuAnchorModel.screenFrame` measures live from the attached anchor view. `TranscriberMenuPanelLayout.place` takes a zoom factor for gap, margin, status gap, pop-up row offset, pop-up title inset and status padding. `visibleFrame(for:screens:parentVisibleFrame:)` chooses the screen holding the anchor. The menu host, custom panel host and date panel host all use the same helper and zoom.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Restore the sidebar folder tree and add Insights to the sidebar defaults with updated sidebar tests.
2. Add the page history router, app-level monitor and Settings page with section history, and remove the separate Settings window path.
3. Add the chat window drag strip and fix the shared dropdown anchoring math and live anchor model.
4. Add and update tests, align catalog, playbook, changelog, design-system and architecture docs.
5. Re-take the affected fixture renders under the render pool, update the screenshot indexes and pass `check_set.py`.
6. Build, run two gates, run all checks, close the packet records and commit with the Spec trailer.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`PageHistoryRoutingTests` covers mouse buttons, swipe directions, active page resolution, page actions and focus blockers, and pins the single app-level monitor. `SidebarSectionTests` and `SidebarPeopleOrderTests` cover the Insights default, shortcut number and saved-order migration. `SettingsWindowTabsTests`, `SettingsWindowRoutingTests` and `SettingsSectionListTests` cover the Settings page, section history, deep links and absence of the window path. `MenuPanelV2Tests` covers zoom-scaled placement, anchor screen selection and live anchor frames. `ChatWindowControllerTests` covers the root drag strip and frame persistence. The existing sidebar, meetings browser and design-system suites cover regressions.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The shared design-system sidebar, `TranscriberMenuPanelLayout`, `TranscriberToolbarTabs`, `TranscriberActionPanel`, the screenshot render harness and the four conversion checkers.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed or installed. Reverting the packet commits restores the previous sidebar, window and anchor behaviour. Saved sidebar orders and the Settings section store tolerate the old and new keys because missing rows are appended and unknown values fall back to General.
<!-- /ANCHOR:rollback -->
