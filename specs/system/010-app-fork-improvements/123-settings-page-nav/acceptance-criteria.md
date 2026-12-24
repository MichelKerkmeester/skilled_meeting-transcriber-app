---
title: "Acceptance Criteria: Settings page navigation"
description: "Closure gate for the Settings page header, adaptive navigation, full-width search header, form in cards, loading placeholder, Meetings title and About rows."
trigger_phrases:
  - "settings page acceptance criteria"
  - "settings page closure gate"
importance_tier: "important"
contextType: "implementation"
---
# Acceptance Criteria: Settings page navigation

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

Level 2 | Settings page | 2026-12-21

<!-- /ANCHOR:metadata -->

<!-- ANCHOR:criteria -->
## 2. CRITERIA

- [x] CHK-001 [P0] Navigation switches at 1024 logical points. Met: `settings-page.swift:145` and `:470`, renders 23h and 23k, test `navigationThreshold`.
- [x] CHK-002 [P0] Search stays in a full-width header at both widths with results, no results and Back to results. Met: `settings-page.swift:659` and `:840`, renders 23i, 23j, 23l, 23m and 26d.
- [x] CHK-003 [P0] The Settings header holds Find, Ask and Actions, and Actions lists Find, zoom and the sections. Met: `settings-page.swift:556` and `:566`. Render 23n shows Find, the three zoom commands and the first sections as whole rows above a More below line, and the test `oneActionsButton` reads the rest of the panel.
- [x] CHK-004 [P0] Panes use the form in cards and show the loading placeholder during the first scan. Met: `setting-row.swift:56` and `:326`, `settings-view.swift:167`, `controller.swift:1832`, renders 23o and 23p.
- [x] CHK-005 [P1] The Meetings title stays put and the Jump to section panel checks the last section. Met: `settings-view.swift:2655` and `:2691`, render 28c.
- [x] CHK-006 [P1] About shows one version line and license rows. Met: `about-acknowledgements.swift:828`, `about-view.swift:262`, render 23-about.
- [x] CHK-007 [P0] Build and two gates pass. Met: evidence in `implementation-summary.md`.
- [x] CHK-008 [P1] Renders reviewed and the four checkers pass. Met: evidence in `implementation-summary.md`.
- [x] CHK-009 [P0] The Settings screen has one Actions button and one owner of Command-K, on every section and over an open Jump to section panel. Met: `settings-page.swift:152` and `:227`, tests `oneActionsButton`, `actionsKeyOpensOnePanel` and `actionsKeyReplacesJumpPanel`, renders 22, 31 and 31e.
- [x] CHK-010 [P1] No action panel cuts a row at rest, and a longer list says that it continues. Met: `listFit(edges:cap:)` in `action-panel.swift`, test `listFit`, renders 01b, 04b, 12b, 17c, 19e, 23n and 31e.
- [x] CHK-011 [P1] Command-F shows only on the control it triggers. Met: `SidebarShortcuts.search(on:)` for the row and `searchHelp(on:)` for the icon rail's tooltip, tests `findKeyIsShownOnce` and `sidebarSearchNamesItsKey`, render 23h.
- [x] CHK-012 [P0] Find puts the caret in the settings search from the header, Command-F and the Actions panel, on Shortcuts too, and closes an open Actions or Jump to section panel. Met: `find()` in `settings-page.swift`, the bound picker field in `search-bar.swift`, tests `findTakesTheKeyboard` and `findClosesJumpPanel`. The key itself is sent to the main window, never shown, in `findKeyInTheMainWindow`: `recent-history-window-controller.swift` and `findsInSettings` in `controller.swift`. Each test failed with its fix taken out.
- [x] CHK-013 [P1] Closing the Actions panel gives the caret back to the running settings search, else to the field that held it, else to the section's own filter. Met: `SettingsPanelLogic.returnsFocusToSearch` and `SettingsCaretKeeper`, tests `panelReturnsFocusToSearch`, `panelReturnsFocusToItsField` (Models and Shortcuts, own field and empty settings search), `panelReturnsFocusToShortcuts` and `panelNavigationKeepsCaretWithTheSection`.
- [x] CHK-014 [P1] The reference pictures name no app of the render host, and each panel caption says what its picture shows. Met: renders 15, 15b, 15c, 15d and 15e, and the manifest rows of the re-taken panels.
- [x] CHK-015 [P1] Find, Actions and a click in a text field end a shortcut recording and change no shortcut. Met: `cancelShortcutCapture` in `controller.swift`, `ShortcutCaptureClick` in `hotkey-shortcut-recorder.swift`, tests `keyboardTakersEndRecording`, `panelRecordingSurvivesTheClose`, `clicksInFields`, `controllerEndsRecording` and `clickInFieldEndsRecording` for both recorders.
- [x] CHK-016 [P2] Every document that names Command-F for the global search names the Settings exception. Met: `app/design-system/README.md` layout and Global search sections, `design-system.html`, the catalog and the playbook.
- [x] CHK-017 [P1] Command-F and Edit > Find answer in the window that has the keyboard and never pull the main window forward from another one. Met: `find(from:everywhere:)` and `findOwner(of:)` in `controller.swift`, `validateMenuItem` in `app-delegate.swift`, tests `findMenuItem` (eight cases through the real Edit menu) and `findKeyInTheMainWindow` (popover, sheet and reopened window cases).
- [x] CHK-018 [P2] No document says that Escape or Command-W closes Settings or calls it a window of its own, and the picture index names the commit and time of every re-take. Met: `user-guide.md` items 9 and 12, `app/design-system/README.md`, `design-system.html`, the catalog, `screens/index.md`.

<!-- /ANCHOR:criteria -->

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Every row is Met with the evidence above and in `implementation-summary.md`.

<!-- /ANCHOR:closure -->
