---
title: "Implementation Plan: Settings page navigation"
description: "How the Settings page gains its header, adaptive navigation, full-width search header, form in cards and loading placeholder, and how the change is verified."
trigger_phrases:
  - "settings page navigation plan"
  - "settings adaptive navigation"
  - "settings render review"
importance_tier: "normal"
contextType: "general"
---
# Implementation Plan: Settings page navigation

<!-- SPECKIT_LEVEL: 2 -->
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core + level2-verify | v2.2 -->



---

<!-- ANCHOR:summary -->
## 1. SUMMARY

Rework the existing `SettingsPageView` instead of adding a new screen. The page reads the window width from the dashboard, picks the side list or header tabs, and keeps the search header and pane at stable positions. Shared molecules (`TranscriberActionBar`, `TranscriberToolbarTabs`, `TranscriberListRow`, `TranscriberActionPanel`, `TranscriberCard`) carry the look.

<!-- /ANCHOR:summary -->

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

Release build through `scripts/app.sh build`, the lane gate twice with equal counts, render review of every changed screen, the four checkers and strict packet validation.

<!-- /ANCHOR:quality-gates -->

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

The dashboard passes its detail width through the `settingsWindowWidth` environment value. `SettingsPageMetrics.usesList(width:factor:)` decides the layout. A new `SettingsGroupStyle.formCard` draws groups as cards, and `isForm` keeps the form-only rules shared. The controller flags the availability scan on `AppState`, and the pane shows `SettingsFormSkeleton` while the first scan runs.

`SettingsKeyOwner` names the one part of the page that takes the list keys: the open panel, else a search, else the section. A section hands its commands to the page through the `settingsSectionActions` preference, and `SettingsPanelLogic` answers the keys. The shared action panel measures its drawn rows once per list and stops on a whole row (`TranscriberActionPanelLogic.listFit`).

Every Find raises `settingsSearchFocusRequest`, the counter Command-F already used. The page closes its panel and focuses the search on it. When the panel closes for another reason, the page focuses its search while a query runs, else gives the caret back to the field that held it (`SettingsCaretKeeper`), else raises `settingsSectionFocusRequest` for the section.

The main window's key monitor sees Command-F before the menu does. Both call `find(from:everywhere:)` on the controller. `findOwner(of:)` names the window that answers, and in the main window `TranscriptFind.commandFTarget` names the target. A shortcut recorder registers its own cancel with `beginShortcutCapture(onCancel:)`, so the page ends any recording through `cancelShortcutCapture`.

<!-- /ANCHOR:architecture -->

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Header, adaptive navigation and search header. 2. Results header, empty state and form in cards. 3. Loading placeholder, Meetings title and About rows. 4. Tests, renders and docs. 5. Review fixes: one Actions panel, whole rows, one Command-F, behavior tests and honest renders. 6. Second review: one Find route, focus returns, the rail tooltip, a pinned paste destination and true captions. 7. Third review: Command-F in the main window, recordings that let go of the keys, the caret back in every field and the Settings exception in every document. 8. Fourth review: Find stays in the window that has the keyboard, the documents call Settings a page, and the picture index names the source of every re-take.

<!-- /ANCHOR:phases -->

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Unit tests cover the width threshold, metrics, result targets, the results header labels, the About idle block, the panel keys and the panel fit. The page is hosted in a hidden window and driven by real key events to prove one Actions button, one Command-K, the navigation switch and the loading placeholder. Render presets draw wide, narrow, search, no results, actions, loading and the Meetings jump panel.

<!-- /ANCHOR:testing -->

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Existing SwiftUI theme tokens, the app controller and the lane package cache.

<!-- /ANCHOR:dependencies -->

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Revert the lane commits in reverse order. No data or settings migration is involved.

<!-- /ANCHOR:rollback -->

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

Navigation and the form style land before renders, and renders land before the docs that link them.

<!-- /ANCHOR:phase-deps -->
