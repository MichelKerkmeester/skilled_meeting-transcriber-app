---
title: "Decision: settings modal"
description: "The design options for Settings as a modal, with Option A approved: a separate Raycast-style settings window with a toolbar of tabs, search, Command-comma to open and Escape to close, and a sidebar that keeps the main pages only."
trigger_phrases:
  - "settings modal decision"
  - "settings window option"
importance_tier: "normal"
contextType: "decision"
---
# Settings as a modal: decision

The operator's request: "i think settings page should be a modal that easily closable and viewable like raycast does", then "same for shortcuts and models", then "only main items can be pages in main window". Findings and sources are in `research/research.md`. The mockups are in `mockups/`, starting at `mockups/index.html`, with PNG renders in `mockups/png/`.

Status: Option A approved by the operator on 2026-12-17 ("is approved do make sure we properly update and use design system"). Built in packet 093 on branch `q093`.

---

## 1. Options

### A. Separate settings window with a top toolbar (recommended)

A Raycast-style window, 940 by 640 points at 100 percent. A fixed toolbar of eight tabs: General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts, About. Search sits at the toolbar's trailing edge. Minimize and zoom are dimmed, Escape or Command-W closes, and it reopens on the last tab. Mockup: `mockups/option-a-window.html`.

- For: it is exactly what Raycast does, which is what the operator named. It opens from the menu bar menu without the dashboard. The main window and the chat window stay usable behind it. It follows Apple's settings window guidance. The Models list keeps its chips, its size column and its detail pane.
- Against: one more window to manage. Main-menu keys such as Command-1 still reach the main window while Settings is key, so the View menu needs a rule (section 5). Zoom needs a choice.

### B. Overlay modal inside the main window

A dark card, 840 by 600 points, over the dimmed main window, with a left list of panes and search at the top of the list, like the web modals of ChatGPT, Plane and ClickUp. Escape, Command-W, the X or a click on the dim closes it. Mockup: `mockups/option-b-overlay.html`.

- For: no new window. Feels light and quick. Inherits the main window's zoom and display.
- Against: it is not what Raycast does. It always drags the main window forward, from the menu bar menu and from the chat window. It blocks the main window while open. At this size the Models detail pane does not fit beside the nav column. It is a web pattern, not a macOS one.

### C. Sheet attached to the main window

A native sheet, 700 by 560 points, hung from the main window's title bar, with a segmented tab strip and a Done button. Mockup: `mockups/option-c-sheet.html`.

- For: cheapest in SwiftUI (`.sheet`). Native look and native modality.
- Against: Apple reserves sheets for short scoped tasks and suggests a window for longer flows. It blocks the main window. It is bounded by the main window, which can be 520 points wide, so Models loses its size column and its pane. Eight tabs crowd the strip. Done implies changes wait for it, but every setting applies at once.

---

## 2. Recommendation

**Option A, the separate settings window.**

The reason: the operator asked for Raycast's behavior, and Raycast's Settings is a separate window that opens with Command-comma and closes with Escape. A window is the only option that also fits how this app is used. It lives in the menu bar, the chat window is a separate window, and many deep links start outside the main window. A window can open from any of them without first raising the dashboard. It is also the only option where the Models list keeps its full row, chips and detail pane.

What would change the recommendation: if the operator wants Settings to appear inside the main window every time, even when opened from the menu bar, B is the fallback. C is not recommended.

---

## 3. What moves where

| Destination | Today | After |
| --- | --- | --- |
| General, Dictation, Meetings, Appearance, Experimental | Main window page with a section list | Settings window tabs, same panes |
| Models | Main window page under App, and a row in the Settings section list | Settings window tab, categories as list groups and the search scope chip |
| Shortcuts | Main window page under App | Settings window tab, same table |
| About | Main window page under App | Settings window tab, last |
| Chat | Opens the chat window | Unchanged |
| Terminal | Opens the chat window in Terminal mode | Unchanged |

The sidebar's update badges move with their rows. The model update badge from the Models row and the app update badge from the About row both show on the Settings row instead, and a click opens the window on the tab that holds the update.

---

## 4. The sidebar after the change

```text
Search            Command-F
Library
  Meetings        (and its folders)
  Templates
  People
  Dictionary
Capture
  Time Turner
  Dictations
  Vidshots
App
  Chat            opens the chat window
  Terminal        opens the chat window
--------------------------------
Settings          Command-comma, opens the settings window
```

The mockup of this is in `mockups/index.html`, "Sidebar after the change".

**Main pages**, kept in the main window, are the ones that hold the operator's own content and are worked in every day: Meetings and its folders, People, Dictionary, Time Turner, Dictations, Vidshots.

**Judgment calls the operator should confirm:**

1. **Templates.** Kept as a main page. It is user-authored content with its own list and editor, opened from meetings. It could be read as configuration for summaries and moved into the Meetings tab, but its editor needs room a settings tab does not have.
2. **Chat.** Kept as a window launcher in the App group. It is not a page now, so the rule does not touch it. The alternative is to drop the row and keep only its number key, but the row is how most people find chat.
3. **Terminal.** Kept beside Chat for the same reason. It could move into the chat window only, since it is a mode of that window.
4. **Insights.** Not in the sidebar today. It is reached from the Today card and returns to Meetings or Dictations. It stays a main page.
5. **The App group heading.** With only Chat and Terminal left, it could be renamed or dropped. The mockup keeps it.

**Number keys.** Command-1 to Command-9 count rows from the top. Today the App group adds Chat, Models and Shortcuts. After the change it adds Chat only, or Chat and Terminal if Terminal takes a number. That renumbers nothing above it. Packet 084 (sidebar shortcut renumber) owns that logic, so its tests need the new footer.

---

## 5. Behavior details

- **Opening.** Command-comma, the app menu, the menu bar menu, and the Settings row. If the window is open, it comes forward. It opens on the last tab, saved under a new UserDefaults key, and centers on the screen of the key window.
- **Closing.** Escape, Command-W or the red button. Escape is layered: a query clears first, then a second Escape closes. While the shortcut recorder is recording, Escape cancels the recording and never closes the window. A destructive confirmation (Clear history) keeps its own alert.
- **Title.** The window title follows the tab, as Apple asks. "Search" while a query runs.
- **Search.** Command-F. One query over the existing `SettingsSearchIndex` and the Shortcuts table logic, grouped by tab with counts. Return opens the hit, scrolls to its anchor and flashes the row for about a second.
- **Deep links.** One route for every caller: open the window, select the tab, scroll to the anchor or select the Models row, and show a small "Opened from Chat" crumb when a caller names itself. The crumb is optional polish.
- **Main menu keys.** While the settings window is key, the View menu's sidebar keys should either be disabled or bring the main window forward first. The mockup assumes the second.
- **Zoom.** Recommend that the settings window follows the main window zoom, since it holds the same views and `rem` tokens. The alternative is to mark it `transcriberZoomExempt` like the floating panels. Operator's call, low stakes.
- **Size.** Fixed 940 by 640 at 100 percent, growing with zoom up to the screen. Models gets a 600-point list and a 300-point pane, above the 590 points the current layout needs.

---

## 6. Chat settings (packets 091 and 092)

Per-conversation choices (the model for this chat, skills, scope) stay in the chat window, owned by 091 and 092. Global defaults (summary backend, keys, endpoints, the default chat model, downloads) stay in the settings window. Chat's "AI Settings…" opens the settings window on that row through the deep-link route. If 091 adds a global Chat section, it belongs in the settings window, not the main window. This packet did not read or edit 091 or 092.

---

## 7. Rough build plan

Stakes: medium blast radius, fully reversible. The views and settings definitions do not change. The container, the routing and the sidebar do.

1. **Settings window host.** New `settings-window-controller.swift`: an `NSWindow` with an `NSHostingController`, a fixed size, dimmed minimize and zoom, a frame autosave name, Escape and Command-W handling, the title from the tab, and the last tab in UserDefaults. `preferences-window-controller.swift` becomes a thin wrapper over it, or goes away.
2. **Destinations and toolbar.** `settings-section-list.swift`: extend `SettingsDestination` with `.shortcuts` and `.about`. Replace the left section list of `SettingsPageLayout` with a top toolbar of tabs. Merge Shortcuts hits into the window search.
3. **Pane hosts.** `settings-view.swift`, `models-view.swift`, `shortcuts-view.swift`, `about-view.swift`: host inside the window instead of the dashboard. Pass the same environment (`transcriberSettingDefinitions`, zoom metrics). Keep the layout breakpoints in unzoomed points.
4. **One route.** `controller.swift`: add `openSettings(_ destination: SettingsDestination, anchor: String? = nil, source: String? = nil)`. Point `openPreferences`, `openSettingsTab`, `showModels(category:)` and the feature tour's settings and models routes at it.
5. **Callers.** Replace each pair that sets `appState.selectedSettingsPane` and then `appState.selectedTab = .settings` with the route in `meeting-chat-model-picker.swift`, `meeting-chat-view.swift`, `people-view.swift`, `meeting-detail-view.swift`, `time-turner-view.swift`, `dashboard-icloud-sync-button.swift`, `controller+dictation-formatting.swift` and `status-bar-controller.swift`. About 30 call sites in 14 files.
6. **Sidebar.** `sidebar-order.swift`: the footer becomes Chat and Terminal. `sidebar-view.swift`: drop the Models, Shortcuts and About rows, and add the Settings foot row with the merged update badge. Keep the `DashboardTab` cases, so saved state and scripted names still load, and map `.settings`, `.models`, `.shortcuts` and `.about` to the window in `openSidebarDestination` and `DashboardTab.restored`.
7. **Menus.** `app-delegate.swift`: Command-comma calls the window. Add the View menu rule from section 5.
8. **CLI and inspection.** `transcriber-cli/ui-command.swift` and `transcriber-core/ui-inspection.swift` read the page set for screenshots. Teach them the window, or they lose the Settings, Models and Shortcuts captures.
9. **Tests and docs.** The sidebar order and shortcut tests, the settings search index test, the feature tour routes, and the catalogs, playbooks and screenshots the fork keeps aligned with each change. The design reference section "Settings and copy" in `app/design-system/README.md` changes from a page to a window.

Rollback: revert the change. No config, database or saved-state format changes. The old sidebar order string still parses.

---

## 8. Open questions for the operator

1. Option A, the separate window? Or B, if Settings should always sit inside the main window.
2. The five judgment calls in section 4: Templates, Chat, Terminal, Insights, and the App heading.
3. Should the settings window follow the main window zoom?
