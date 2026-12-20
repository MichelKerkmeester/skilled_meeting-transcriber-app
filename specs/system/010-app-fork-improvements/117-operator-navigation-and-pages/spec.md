---
title: "Feature Specification: Phase 117: operator navigation and pages"
description: "Six operator navigation and page fixes after testing the installed app: the sidebar meeting folder tree returns under the Meetings row, mouse back and forward and trackpad swipe route to the active page, Insights joins the Capture sidebar rows with a saved-order migration, Settings becomes a regular main window page with section navigation and section history, the floating chat window drags from any non-interactive point, and dropdown anchoring measures its trigger live and scales with zoom and the anchor screen."
trigger_phrases:
  - "operator navigation and pages"
  - "sidebar folder tree restore"
  - "mouse back and forward navigation"
  - "insights sidebar row"
  - "settings normal page"
  - "chat window drag anywhere"
  - "dropdown anchoring"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 117: operator navigation and pages

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator requests from testing the installed app on 2026-12-20 |
| **Status** | Done: closed on 2026-12-20 in the land lane, built, gated twice, re-rendered and checked, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-20 |
| **Branch** | `land`, clone of the integration head `4f407c7c` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Supersedes** | The sidebar folder removal in requirement R6 of 112-merged-meetings-browser by operator decision |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator tested the installed app on 2026-12-20 and asked for six changes. Quotes from the operator:

> "Restore full tree (Recommended)"

> "settings should not be a modal just make that a normal page view"

The remaining four requests were filed the same day: mouse back and forward buttons as in a browser, Insights visible in the sidebar, the floating chat panel dragged from anywhere non-interactive, and dropdowns placed correctly near edges, after scrolling, at other zoom levels, in floating panels and after a window resize.

### Problem Statement

The merged meetings browser removed the sidebar folder tree on purpose in packet 112 requirement R6, so the operator lost the nested folder tree that the browser's column 1 does not replace for quick folder jumps. Insights has never had a sidebar row and could only be reached from the stat strips on Dictations, Time Turner and the activity feed. Settings opens as a separate 940 by 640 window through `openSettings` instead of a page in the main window. Mouse back and forward buttons and trackpad swipes do nothing. The floating chat window can only be dragged by its header. Dropdowns read a cached trigger frame and unzoomed placement offsets, which misplaces them after scrolling, at zoom levels other than 100 percent, on another display or in a floating panel.

### Purpose

One packet restores the sidebar folder tree under Meetings with folder click, selection, folder reorder and meeting drops, adds one app-level mouse and swipe history router, makes Insights a Capture sidebar destination with saved-order migration, turns Settings into a regular main window page with in-page section navigation and section history while every deep link lands on its section, makes the chat window drag from any non-interactive point, and fixes the shared dropdown anchoring at the source with placement math tests. Every changed surface gets aligned docs, feature catalog and playbook entries, a pending changelog bullet and re-taken fixture renders, and the packet closes on two passing gates, zero checker violations and strict validation.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
# At the 117 base head 4f407c7c
$ rg -n 'static let defaults' -A 2 app/muesli-native/sources/muesli-native-app/sidebar-order.swift
16:    static let defaults: [DashboardTab] = [
17:        .timeTurner, .dictations, .vidshots, .meetings, .templates, .people, .meetingChat, .dictionary
18:    ]

$ rg -n 'otherMouseDown|swipe|folderBrowserBack' app/muesli-native/sources/muesli-native-app/
app/muesli-native/sources/muesli-native-app/muesli-controller.swift:6921:    func folderBrowserBack() {
app/muesli-native/sources/muesli-native-app/muesli-controller.swift:6928:    func folderBrowserForward() {
(no app-level mouse or swipe monitor)

$ rg -n 'SettingsWindowController|presentSettingsWindow' app/muesli-native/sources/muesli-native-app/muesli-controller.swift
7037:    private var settingsWindowController: SettingsWindowController?
7047:    func openSettings(_ destination: SettingsDestination? = nil, anchor: String? = nil, source: String? = nil) {

$ rg -n 'isMovableByWindowBackground' app/muesli-native/sources/muesli-native-app/chat-window-controller.swift
287:        window.isMovableByWindowBackground = true

$ rg -n 'screenFrame = frame' app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift
1003:        screenFrame = frame
```

Before the change the sidebar listed no folder rows, `SidebarOrder.defaults` omitted `.insights`, Settings opened a separate window, no app-level monitor read mouse buttons 3 and 4 or the swipe gesture, the chat window dragged only from its transparent titlebar area, and the menu anchor cached its trigger frame and placed pop-up rows without scaling the row offset and title inset by the zoom.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Restore the nested, collapsible meeting folder tree under the sidebar Meetings row, ported onto the design-system sidebar with tokens, with a folder click through `openFolderBrowser`, the selected folder highlight, folder rename and delete menus, drop-to-move of meetings onto folders, folder reorder by drag and the Meeting header collapse and new folder controls. The browser's column 1 keeps its folders. This supersedes 112 R6 by operator decision.
- One app-level monitor for `NSEvent` mouse buttons 3 and 4 and the swipe gesture, routed by `PageHistoryRouter` to the active page: folder browser back and forward, meeting document back to its origin, and Settings section back and forward. Text fields, sheets, open menus and other windows ignore the event.
- Add Insights to `SidebarOrder.defaults` in Capture with its existing label and icon, a numbered shortcut, and saved-order migration that appends it once at the end of Capture without losing existing arrangement. Stat strip routes stay.
- Turn Settings into a regular main window page chosen from the sidebar Settings row with in-page section navigation, search and `SettingsSectionHistory` for back and forward. Keep Command-comma and every deep link (`openSettings(.models(...))`, `showModels`, `openSettings(.pane(...))`, `openSettings(.shortcuts)`, `openSettings(.about)`) landing on the right section. Remove the separate window path.
- Let the floating chat window drag from any point that is not an interactive control while keeping typing, text selection and the remembered window frame.
- Fix the shared Menu panel, custom panel and date panel anchoring at the source: live anchor frames from the anchor view, zoom-scaled gap, margin, status gap, pop-up row offset and title inset, and screen selection by anchor position. Add placement math tests and list each reproduced case.
- Align the feature catalog, manual testing playbook, app changelog pending version and design-system docs for every changed surface. Re-take the affected renders (sidebar, meetings browser, Insights, Settings, chat panel) from fixture data only and pass `check_set.py`.
- Verify with a build, two passing gates at or above 3772 tests, the raw literal scan at 0, the convention checker at 0, the catalog and playbook checkers at 0, the README image check passing and strict validation of this packet with Status closed.

### Out of Scope

- Changes to the People page, the Templates page and the shared action bar beyond what the six changes strictly need. The parallel lane n118 owns those files.
- Native dropdown conversion, new settings, database schema or data changes.
- Installing, pushing, history rewrites or creating branches.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | Restored folder tree, folder rows, rename field, folder menu, meeting drops and folder reorder; Settings row selected state |
| `app/muesli-native/sources/muesli-native-app/sidebar-order.swift` | Insights added to the Capture defaults |
| `app/muesli-native/sources/muesli-native-app/page-history-routing.swift` | New: pure mouse button, swipe, active page and action routing |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | App-level history monitor, `backFromMeetingDocument`, Settings page routing and section history, folder browser tab routing, Settings page presenter |
| `app/muesli-native/sources/muesli-native-app/app-state.swift` | `settingsSectionHistory`, computed `selectedSettingsTab`, Settings page back and forward |
| `app/muesli-native/sources/muesli-native-app/settings-page.swift` | Renamed from `settings-window.swift`: Settings page with in-page section navigation, history and no separate window |
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift` | Deep links open the Settings page and select history-tracked sections |
| `app/muesli-native/sources/muesli-native-app/settings-view.swift` | Page visibility follows `selectedTab == .settings` |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | Settings, Models, Shortcuts and About render `SettingsPageView` |
| `app/muesli-native/sources/muesli-native-app/ui-inspection-server.swift` | Settings window selector maps to the main window |
| `app/muesli-native/sources/muesli-native-app/chat-window-controller.swift` | Root window drag strip behind the chat window content |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Live anchor frame, zoom-scaled placement, anchor screen visible frame |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Trigger frame read once per open |
| `app/muesli-native/sources/muesli-native-app/muesli-custom-panel.swift`, `design-system/organisms/muesli-date-field.swift` | Shared anchor screen visible frame and zoom-scaled placement |
| `app/muesli-native/tests/muesli-tests/*` | `PageHistoryRoutingTests`, updated sidebar, settings, menu placement, chat drag, screenshot render and convention tests |
| `scripts/fork.sh` | `PageHistoryRoutingTests` in `TEST_FILTERS` |
| `app/design-system/*`, `app/feature-catalog/*`, `app/manual-testing-playbook/*`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` | Docs for the changed surfaces |
| `app/assets/screenshots/*` | Re-taken fixture renders and updated indexes and contact sheets |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement | Priority |
|----|-------------|----------|
| R1 | The sidebar shows the nested, collapsible meeting folder tree under the Meetings row again, with folder clicks through `openFolderBrowser`, selected folder highlight, folder reorder, meeting drops, rename and delete menus. The browser column 1 keeps its folders. This supersedes 112 R6 by operator decision, and 112 records a dated note. | P0 |
| R2 | Mouse buttons 3 and 4 and the trackpad swipe go back and forward on the active page through one app-level monitor: folder browser back and forward, meeting document back to its origin, Settings section back and forward. Text fields, sheets, menus and other windows ignore the event. Pages with no history do nothing. Routing logic is unit-tested. | P0 |
| R3 | Insights is a sidebar destination in Capture with its label, icon, numbered shortcut and saved-order migration, and the stat strip routes stay. | P0 |
| R4 | Settings is a regular main window page chosen from the sidebar Settings row with in-page section navigation, search, section back and forward history, Command-comma, and every existing deep link landing on the right section. The separate window path is removed. | P0 |
| R5 | The floating chat window drags from any point that is not an interactive control while typing, text selection, controls and links keep working and the remembered frame persists. | P0 |
| R6 | Shared dropdown, menu and popover anchoring measures the trigger live, scales with zoom and chooses the anchor screen, covering near edges, scroll views, zoom levels, floating panels and window resize, with placement math tests. | P0 |
| R7 | Feature catalog, playbook, app changelog pending version, design-system docs and architecture docs describe every changed surface, and renders for sidebar, meetings browser, Insights, Settings and chat panel are re-taken from fixtures and pass `check_set.py`. | P0 |
| R8 | Build prints its ok line, two gates pass with zero failures at or above 3772 tests, raw literal scan prints raw=0, convention checker violations=0, catalog and playbook violations=0, README image check passes, this packet passes strict validation with Status closed and git status is clean. | P0 |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Every named test passes inside two equal gate runs with zero failures at or above 3772 tests.
- All four doc checkers stay at zero violations and the raw literal scan prints raw=0.
- The affected renders are re-taken from fixtures and `python3 app/scripts/check_set.py app/assets/screenshots` prints RESULT: PASS.
- This packet passes the strict validator with Status closed and every machine-state check has observed evidence.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| The sidebar folder tree touches the shared sidebar that other pages rely on | Keep the change inside `sidebar-view.swift`, reuse `FolderDropDelegate` and the existing controller folder methods, and run the responsive sidebar and hit-area suites |
| A separate Settings window may still be referenced by menu, CLI inspection or tests | Route every caller through the controller page methods, remove the window controller, and update `ui-inspection-server.swift` and the settings suites |
| Live anchor measurement could break tests that call `update(frame:window:)` directly | Keep the cached fallback when no anchor view is attached and add a live scroll test |
| Zoom scaling could shift default 100 percent math | Add a `zoom` parameter with default 1 so existing placement tests keep their exact expectations and new tests cover 125 percent |
| Renders change on every screen because the sidebar gains the tree | Re-take the whole set once under the render pool from fixture data and check the set with plain python3 |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The sidebar folder rows follow the shared Raycast sidebar row anatomy with the design-system tokens and `MuesliIcon`, `MuesliStoredIcon`, `MuesliRowFeedback`, `MuesliActionPanel` context menus and `MuesliMotion`. The settings page uses the shared `MuesliToolbarTabs` as its in-page section navigation over the existing panes, Models, Shortcuts and About. Dropdowns keep the one `MuesliMenuPanelLayout` placement table. No new native menu, picker or popover is added.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

Defaults taken pending the operator:

1. Insights joins Capture after Vidshots in the default order, so a saved order gains it at the end of Capture with Command-8.
2. Settings keeps its search inside the page section navigation and saves its last section under the existing `settings.window.tab.v1` store key.
3. A swipe to the right goes back and a swipe to the left goes forward.
4. The chat window drag strip sits behind the SwiftUI content so controls and text selection keep their events.
5. The dropdown screen is chosen from the anchor rectangle on the display list, falling back to the parent window screen.
<!-- /ANCHOR:questions -->
