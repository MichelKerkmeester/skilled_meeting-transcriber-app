---
title: "Feature Specification: Phase 93: settings-modal"
description: "Settings as a separate Raycast-style window, Option A of the approved decision: a toolbar of eight tabs with one search, Command-comma to open, Escape or Command-W to close, the last tab on reopen, every deep link through one route, and a sidebar that keeps the main pages and one Settings row."
trigger_phrases:
  - "settings window"
  - "settings modal"
  - "settings toolbar tabs"
  - "raycast settings window"
  - "phase 93"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 93: settings-modal

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, design approved as Option A |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `q093`, started from the 092 head `418aa70b` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a-window.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked: "i think settings page should be a modal that easily closable and viewable like raycast does", then "same for shortcuts and models", then "only main items can be pages in main window". The operator approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

Settings, Models, Shortcuts and About were pages of the main window. Command-comma only switched the main window's page, so opening Settings from the menu bar or from Chat dragged the dashboard forward and replaced the page the operator was on. Settings and Models shared a 190 point section list with a native section menu in narrow windows, and every caller wrote app state and then switched the main window's tab, about 30 call sites with no single route. The sidebar's App group carried five fixed rows.

### Purpose

Open Settings, Models, Shortcuts and About in one separate window with a toolbar of tabs and one search, as Raycast does, so it opens from anywhere, closes with Escape and leaves the main window on its page. Route every caller through one function and keep only the main pages in the sidebar. Add the tab list to the design system so later windows reuse it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 418aa70b:app/muesli-native/sources/muesli-native-app/preferences-window-controller.swift | grep -n 'openHistoryWindow(tab: .settings)'
$ git show 418aa70b:app/muesli-native/sources/muesli-native-app/sidebar-order.swift | grep -n 'static let footer'
```

At the base `PreferencesWindowController.show()` opens the main window on the settings tab and the footer is `[.meetingChat, .models, .shortcuts, .settings, .about]`. REQ-001, REQ-004 and REQ-006 are met when the code commit opens a `SettingsWindowController` window, routes callers through `openSettings` and the footer is `[.meetingChat, .settings]`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- A separate Settings window, 940 by 640 points at 100 percent, that follows the main window's zoom, with minimize and zoom dimmed, centred on the screen of the window in front.
- A toolbar of eight tabs, General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts and About, and a search over the settings index and the Shortcuts table with hit counts on the tabs.
- Command-comma, the app menu, the menu bar menu and the sidebar's Settings row open it, Escape or Command-W closes it, and it reopens on the last tab.
- One route, `openSettings(_:anchor:source:)`, for every caller, including the feature tour, the permission flows, Chat's provider link, the meeting page, People, Time Turner, iCloud, App formatting, the menu bar menu and `muesli-cli ui navigate`.
- The sidebar keeps the main pages, Chat and Terminal, and one Settings row at the foot with the merged update badge.
- `muesli-cli ui` reads the window as `--window settings`.
- The shared `MuesliToolbarTabs` component with its tokens, states, keys and usage in the design-system README, HTML and mapping, after Untitled UI's Tabs.
- Swift Testing coverage registered in the gate filters, docs, and the settings renders.

### Out of Scope

- Changing what any setting does or how it is written. The panes are the same views.
- Templates as a settings tab. Templates stays a main page.
- Rebuilding the pop-ups inside the panes. They are untouched native controls that the app-wide 094 Step B pass converts.
- A flash on the found row and the "Opened from Chat" crumb, both optional polish in the decision.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/settings-window.swift` | New: tabs, last tab store, metrics, Escape and title rules, window search, content, results, window and controller |
| `app/muesli-native/sources/muesli-native-app/muesli-toolbar-tabs.swift` | New: the shared tab list, its tab, badges and keys |
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift` | Destinations gain Shortcuts and About, `open` routes to the window, the page layout drops the section list and its native menu |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | `openSettings`, `presentSettingsWindow`, moved pages redirected, tour and permission routes |
| `app/muesli-native/sources/muesli-native-app/app-state.swift` | `selectedSettingsTab`, `settingsOpenedFrom` and the window presenter |
| `app/muesli-native/sources/muesli-native-app/sidebar-view.swift`, `sidebar-order.swift` | The Settings foot row with the merged badge, the footer and keys |
| `app/muesli-native/sources/muesli-native-app/settings-view.swift`, `muesli-search-bar.swift` | Shown inside the window, Escape on an empty field can close the window |
| `meeting-chat-view.swift`, `people-view.swift`, `meeting-detail-view.swift`, `time-turner-view.swift`, `dashboard-icloud-sync-button.swift`, `muesli-controller+dictation-formatting.swift`, `status-bar-controller.swift` | Callers through the one route |
| `app/muesli-native/sources/muesli-native-app/ui-inspection-server.swift`, `muesli-core/ui-inspection.swift`, `muesli-cli/ui-command.swift` | The `settings` window selector and help text |
| `app/muesli-native/tests/muesli-tests/settings-window-tests.swift` | New suites `SettingsWindowTabsTests`, `SettingsWindowRoutingTests`, `SettingsWindowSearchTests`, `MuesliToolbarTabsKeysTests` |
| Existing tests | Sidebar footer and keys, settings route, permission route, window selector |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Settings shots drawn in the window, zoom and update shots |
| `scripts/fork.sh` | The four suites in `TEST_FILTERS` |
| `app/design-system/` | The Settings Window and Toolbar Tabs entry |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/fork/features.tsv`, `README.md`, `references/user-guide.md` | Docs aligned with the window |
| `app/assets/screenshots/` | Settings, Models, Shortcuts and About renders and every page whose sidebar changed |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | Settings, Models, Shortcuts and About open in one separate window, 940 by 640 points at 100 percent, never as a page of the main window, and the main window keeps its page |
| REQ-002 | The window's toolbar holds the eight tabs in order with a search field at the trailing edge, and the title follows the tab |
| REQ-003 | Command-comma opens or raises it, Escape or Command-W closes it, and it reopens on the last tab |
| REQ-004 | Every deep link into Settings, Models and Shortcuts, `muesli-cli ui navigate` included, goes through one route and lands on its tab, pane or category and heading |
| REQ-005 | One search finds settings and shortcuts, counts hits per tab, Return opens the first hit, and Escape clears a query before it closes |
| REQ-006 | The sidebar keeps the main pages, Chat and Terminal as chat window buttons, and one Settings row at the foot that carries the update badges and opens the tab that holds the update |
| REQ-007 | The window follows the main window's zoom, never below its base size and never past 90 percent of the screen |
| REQ-008 | The tab list has keys (Left, Right, Home, End), a focus ring and VoiceOver reading of name, place and badge |
| REQ-009 | No new native dropdown, picker, popup or context menu, and the page layout's native section menu is gone |
| REQ-010 | The tab list uses theme roles and `rem` only, adds no colour role, and is documented in the design-system README, HTML and mapping with the reference named |
| REQ-011 | The new suites run in the gate, the build prints its `ok` line, and both gate runs pass with zero failures at or above 2928 tests |
| REQ-012 | Catalog, playbook, changelog, architecture and README follow the window, the checkers keep their baselines, and the renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The window shows the toolbar of eight tabs and the General pane, in render `26-settings-general`.
- **SC-002**: A search shows the hit count on a tab and the matching rows, in render `26d-settings-search-floating`.
- **SC-003**: The sidebar shows Chat, Terminal and the Settings foot row with its Update badge, in render `23e-sidebar-settings-update`.
- **SC-004**: Tabs, routing, last tab, Escape, title, zoom, search and keys are proven by the four new suites.
- **SC-005**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Escape closes the window while the shortcut recorder records | A recording is lost | Escape closes only through the responder chain. The recorder's own monitor takes every key while it records, so Escape never reaches the window |
| Risk | A caller still switches the main window to a moved page | A blank or old page shows | `openHistoryWindow(tab:)`, `presentHistoryWindow(tab:)` and `openSidebarDestination` redirect the four moved tabs, and tests check the main page stays |
| Risk | A unit test opens a real window | The visible screen changes during a gate | `presentSettingsWindow` returns before building a window when the controller never started |
| Risk | The feature tour's spotlight lives in the main window | A settings step's spotlight does not show in the window | The tour still opens the window on the right pane. Recorded as a default pending the operator |
| Dependency | The 092 head | The branch starts after 092's gates passed | `418aa70b`, both 092 gates at 2998 tests |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a-window.html`. The tab list follows Untitled UI's Tabs in the "button-gray" type for anatomy, React Aria's Tabs for the keys and Radix Tabs for the part names. Values come from the design system only:

| Part | Values |
|------|--------|
| Window | 940 by 640 on `backgroundBase`, toolbar 64 on `backgroundDeep` behind `listHairline` |
| Tab | 15 point glyph over an 11 point label, at least 68 by 46, `surfaceSelected` open, `backgroundHover` under the pointer, `cornerMedium`, a 2 point `accent` focus ring |
| Badges | Count: 11 point semibold on a `surfacePrimary` capsule. Dot: 6 point `accent` |
| Search | 190 point field on `surfacePrimary` at `cornerMedium` |
| Sidebar row | Settings at the foot behind a `listHairline`, Command-comma as its hover key, the accent Update badge |

Keyboard: Command-comma opens, Escape or Command-W closes, Left and Right move between tabs and wrap, Home and End jump. In the search, Return opens the first hit, Escape clears a query and a second Escape closes the window.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Templates as a page or a settings tab? | Templates stays a main page. Default, pending operator |
| Q2 | Chat and Terminal | Kept as buttons that open the chat window, under the App heading. Default, pending operator |
| Q3 | Does the window follow the main window's zoom? | Yes, through `MuesliZoom`, up to 90 percent of the screen. Default, pending operator |
| Q4 | Insights | Kept where it is, reached from the Today card. Default, pending operator |
| Q5 | Flash on the found row and the "Opened from Chat" crumb | Not built. The route records the source for a later crumb. Default, pending operator |
| Q6 | Feature tour steps that point at a setting | The tour opens the window on the pane, without the spotlight, which stays in the main window. Default, pending operator |
<!-- /ANCHOR:questions -->
