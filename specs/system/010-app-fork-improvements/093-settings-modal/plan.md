---
title: "Implementation Plan: Phase 93: settings-modal"
description: "How Settings becomes a separate Raycast-style window as Option A: a window controller and content over the existing panes, a shared toolbar tab list, one route for every caller, a sidebar with one Settings row, tests, renders, docs and the build and gate runs."
trigger_phrases:
  - "settings window plan"
  - "settings modal plan"
  - "phase 93 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 93: settings-modal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI and AppKit on macOS 14.2 and later, Swift Testing |
| **Files** | A new window file and a new shared tab list, the settings page layout and destinations, the controller, app state, sidebar, callers, UI inspection, tests, renders, design system, catalog, playbook, changelog, architecture and README |
| **Storage** | No config or table change. One UserDefaults key, `settings.window.tab.v1`, for the last tab, local presentation like the zoom |
| **Testing** | New `SettingsWindowTabsTests`, `SettingsWindowRoutingTests`, `SettingsWindowSearchTests` and `TranscriberToolbarTabsKeysTests` in `scripts/fork.sh` `TEST_FILTERS`, `ScreenshotReferenceRenderTests` renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The panes stay the views they were. A new `SettingsWindowController` hosts `SettingsWindowContent`, which draws a toolbar of `TranscriberToolbarTabs` and a search field over the open tab. Every caller goes through `TranscriberController.openSettings`, which sets the tab, pane, Models category and heading through `SettingsSearchIndex.open` and then asks the window to come forward through a presenter the controller installs on app state. A controller that never started opens no window, so tests reach the whole route without one. The four moved `DashboardTab` cases stay and redirect to the window, so saved and scripted names still work.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 092 passed its gates, per `~/transcriber-recovery/builds/q092-summary.md`: 2998 tests in 260 suites twice
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults named in the brief: Templates stays a page, Chat and Terminal open the chat window, the window follows the zoom, Insights stays
- [x] The operator's dropdown and component-reference rules read, and the c107 reference read for 093

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suites running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

| Layer | Owner | Change |
|-------|-------|--------|
| Window | `SettingsWindowController`, `SettingsPanelWindow` | 940 by 640 window, zoom, dimmed buttons, Escape through the responder chain, last tab |
| Content | `SettingsWindowContent`, `SettingsWindowResults` | Toolbar of tabs and search, the open tab's page, the results of a search |
| Rules | `SettingsTab`, `SettingsWindowStore`, `SettingsWindowMetrics`, `SettingsWindowEscape`, `SettingsWindowTitle`, `SettingsWindowSearch`, `SettingsUpdateBadge` | Plain values a test reaches without a window |
| Shared part | `TranscriberToolbarTabs`, `TranscriberToolbarTabButton`, `TranscriberToolbarTab`, `TranscriberToolbarTabsKeys` | The tab list with badges, keys and VoiceOver |
| Route | `TranscriberController.openSettings`, `SettingsSearchIndex.open`, `AppState.settingsWindowPresenter` | One route for every caller |
| Page layout | `SettingsPageLayout` | The form under the page's own search, no section list or native section menu |
| Sidebar | `SidebarView`, `SidebarOrder`, `SidebarShortcuts` | Chat, Terminal and the Settings foot row with the merged badge |
| Inspection | `UIWindowSelector.settings`, `UIInspector` | `--window settings` |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | The Settings Window and Toolbar Tabs entry |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read 092's summary, clone and branch from its head, copy the packet, read the c107 summary and Untitled UI's Tabs.
2. The shared tab list and its keys.
3. The window file: tabs, store, metrics, rules, search, content, window and controller.
4. Destinations, the page layout and the one route in the controller and app state.
5. Callers, the sidebar and the UI inspection selector.
6. Suites, focused runs, preview renders, then a full render at the code commit.
7. Docs: catalog and anchors, playbook, changelog, architecture, README, user guide, design system.
8. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Eight tabs in order, a glyph each | `SettingsWindowTabsTests.tabOrder` |
| Every destination opens its tab | `SettingsWindowTabsTests.destinationTabs` |
| Moved pages open the window, main pages stay | `SettingsWindowTabsTests.movedPages` |
| Last tab kept, unknown value opens General | `SettingsWindowTabsTests.lastTabStore` |
| A deep link selects tab and heading and leaves the main page | `SettingsWindowRoutingTests.deepLink` |
| The Settings row opens the tab that holds the update | `SettingsWindowRoutingTests.updateBadgeRoute` |
| Escape clears, then closes | `SettingsWindowRoutingTests.escapeLayers` |
| Title follows the tab and reads Search | `SettingsWindowRoutingTests.title` |
| Window size with the zoom | `SettingsWindowRoutingTests.zoomedSize` |
| No native menu, no raw colour | `SettingsWindowRoutingTests.customControlsOnly` |
| Search empty, settings hits, shortcut hits | `SettingsWindowSearchTests` |
| Tab keys and VoiceOver place | `TranscriberToolbarTabsKeysTests` |
| Footer, keys and View menu | `SidebarSectionTests`, `SidebarShortcutTests` |
| Permission route keeps the main page | `ComputerUseSettingsTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

This packet builds on the 092 commit `418aa70b`, the shared `TranscriberSearchField`, the zoom model and the `TranscriberItemContextMenuPresenter`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q093` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. No config, database or saved-state format changes. The old sidebar order string still parses, and the one new UserDefaults key is ignored by a build without this packet.
<!-- /ANCHOR:rollback -->
