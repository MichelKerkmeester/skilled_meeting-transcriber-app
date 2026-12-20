---
title: "Custom Menu panel"
description: "Every dropdown, context menu, picker list, pop-up button, pull-down, chip, status panel and date field is a custom design-system control: the Menu panel v2 family with its floating host, mark column, drill-in pages, type-to-select, full keyboard and AppKit accessibility bridge, plus the custom date field and calendar."
trigger_phrases:
  - "custom menu panel"
  - "custom dropdown"
  - "menu panel v2"
  - "custom date field"
  - "custom calendar"
version: 1.0.0.0
---

# Custom Menu panel

## 1. OVERVIEW

The app's menus, pickers, pop-up buttons, pull-downs, scope chips, context menus, the status item panel and date fields are custom design-system controls, not native SwiftUI or AppKit menus. The one component family is the Menu panel (`MuesliActionPanel` and its model) drawn by the floating host `MuesliMenuPanelWindow`. The custom date field and calendar (`MuesliDateField`, `MuesliCalendarPanelView`) join the same family on the same floating surface.

A person meets the Menu panel on every list and meeting surface through Command-K, on a right click or Control-click, on the status item button, and behind every pop-up button, chip, pull-down, settings row, picker and date field. The only native dropdowns left are the macOS menu bar menus, the system text editing menu, the save and open panels, `NSAlert`, and the share and contact pickers.

---

## 2. HOW IT WORKS

`muesli-menu-panel.swift` holds the v2 model and host. `MuesliMenuPanelVariant` names the four variants: `commandK` stays in its window with a filter field, `context` hides its field until the first typed character reveals it, `list` has no field and fits its content between 220 and 330 points, and `listWithField` is 260 points. `MuesliActionMark` is the mark column value (`none`, `on`, `off`, `mixed`) and `MuesliActionGroupKind` is `plain`, `radio` or `checkbox`, with a `staysOpen` checkbox section for filter sets. `MuesliTypeToSelect` builds the one second typed prefix, and `MuesliMenuPanelKeyboard` maps the full keyboard table: wrapping arrows, Option arrows, Home, End, Page Up, Page Down, Return, Space, Right and Left for pages, Escape and Command-period, ignored Tab, shown key equivalents and typed characters.

`MuesliMenuPanelWindow` is a borderless non-activating `NSPanel` at the pop-up menu level with `canJoinAllSpaces`, `fullScreenAuxiliary`, `transient` and `ignoresCycle`. `MuesliMenuPanelHost` places it through `MuesliMenuPanelLayout` (below a trigger with a 4 point gap and flip above, the chosen row over a pop-up trigger with its title aligned, the top-left at the pointer for a context menu, 4 points under the menu bar for the status item), clamps to the screen visible frame with an 8 point margin, routes keys through a local monitor, and closes on a leaf row, Escape, an outside click, a parent move, resize, sheet or resign, a space or screen change, sleep and app hide. `MuesliMenuAnchorModel.screenFrame` measures the trigger live from its anchor view at click time, so scrolling inside a scroll view, resizing, moving the window or changing zoom never opens the panel at a stale frame. `MuesliMenuPanelLayout.place` takes the zoom factor and scales the gap, margin, status gap, pop-up row offset, pop-up title inset and status padding, so the chosen row and title stay on the trigger at every zoom step. `MuesliMenuPanelLayout.visibleFrame(for:screens:parentVisibleFrame:)` picks the screen whose frame holds the anchor rectangle, falling back to the parent window's screen, and the menu host, the custom panel host and the date panel host all share that choice and the same zoomed placement. `MuesliMenuPanelAccessibilityView` exposes the panel as a real AppKit menu with one menu item per row, mark and shortcut values, submenu children for pages and static section headers.

`MuesliPopUpButton` is the closed control that shows its current value and opens the List variant with the chosen row over the trigger, reporting selection by index. `MuesliMenuButton`, `MuesliMenuTrigger` and the `muesliMenuButton` modifier are the pull-down triggers, with `muesliScopeChip()` as the chip label. `MuesliFolderSections` builds one folder list for the Command-K folder pages and the meeting pill and row pickers. `MuesliCustomPanelHost` presents the speaker picker, the tag picker with its create row and the template icon grid on the same floating surface.

`muesli-date-field.swift` holds the custom date field and calendar. `MuesliCalendarLogic` reads the person's locale calendar (`Locale.calendar`) for month names, weekday symbols and first weekday, builds the padded month grid with selected, today, enabled and range states, clamps and moves days and months within a range, and parses and formats `yyyy-MM-dd` plus the locale medium, short and long forms. `MuesliDatePickerModel` holds the highlighted day, displayed month, range, typed text and invalid state. `MuesliDateField` is the closed typed field with its calendar button, and `MuesliCalendarPanelView` draws the month header, weekday row, day grid and date entry inside `MuesliDatePanelHost` on a `MuesliMenuPanelWindow`. Arrows move a day or week, Page Up and Page Down change month, Return commits, Escape closes and each day reads its full localized date to VoiceOver.

The status item no longer owns an `NSMenu`. `StatusBarController` opens the Menu panel List variant from the status item button on mouse down, using `StatusPanelMenu` to build the root page and pages for upcoming events, recent dictations, dictation model, cleanup model, meeting summary backend and Time Turner in sentence case. The context menu presenter moves item menus to the floating host at the pointer and outlines the open item with a one point Mist border. The notification card chevron opens a List pull-down with a Record as section header and a capture mode radio group. The meeting exporter chooses PDF or Markdown on the Export page before the system save panel opens, so no app pop-up sits inside the save panel.

`NativeDropdownGuardTests` scans the app target for `NSMenu(`, `NSPopUpButton`, SwiftUI `Menu`, `Picker`, `.pickerStyle(.menu)`, `.popover(`, `DatePicker(` and `statusItem.menu` and fails on any match outside the shrinking allowlist. The allowlist now holds only the menu bar menus in `app-delegate.swift` and the content popovers that are cards, editors or sliders rather than choice lists.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 15: MuesliMenuPanelVariant names the four Menu panel variants |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 87: MuesliMenuPanelLayout places a panel and fits a list width |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 282: MuesliMenuPanelKeyboard maps the full keyboard table |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 328: MuesliMenuAccessibilityBuilder builds the menu role tree |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 483: MuesliMenuPanelModel holds the live state of one hosted panel |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 732: MuesliMenuPanelWindow is the borderless non-activating floating host window |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 756: MuesliMenuPanelHost presents and closes the one floating Menu panel |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-menu-panel.swift` | Shared | line 1365: MuesliPopUpButton is the closed pop-up control showing its current value |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 9: MuesliActionMark and MuesliActionGroupKind extend the row and section model |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-action-panel.swift` | Shared | line 419: MuesliActionPanel draws the panel with back row, mark column and value text |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | Shared | line 25: MuesliCalendarLogic holds the locale calendar, grid and typed date rules |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | Shared | line 168: MuesliDatePickerModel holds the open calendar state |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | Shared | line 266: MuesliCalendarPanelView draws the month grid and date entry |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-date-field.swift` | Shared | line 531: MuesliDateField is the closed date field with calendar button |
| `muesli-native/sources/muesli-native-app/muesli-custom-panel.swift` | Shared | line 15: MuesliFloatingPanelSurface draws the Menu panel surface around custom content |
| `muesli-native/sources/muesli-native-app/muesli-folder-sections.swift` | Shared | line 12: MuesliFolderSections builds one folder list for every folder picker |
| `muesli-native/sources/muesli-native-app/status-panel-menu.swift` | Handler | line 34: StatusPanelMenu orders the status panel root and pages |
| `muesli-native/sources/muesli-native-app/status-bar-controller.swift` | Handler | line 181: openStatusPanel opens the status item as the custom floating panel |
| `muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Handler | line 700: chevronMenuSections builds the notification pull-down sections |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Handler | line 607: MuesliItemContextMenuPresenter bridges context requests to the floating host |
| `muesli-native/sources/muesli-native-app/meeting-exporter.swift` | Handler | line 56: MeetingExportFormat names PDF and Markdown for the Export page |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/native-dropdown-guard-tests.swift` | Automated test | Scans the app target for native dropdowns and fails outside the shrinking allowlist |
| `muesli-native/tests/muesli-tests/menu-panel-v2-tests.swift` | Automated test | Checks marks, type-to-select, wrapping movement, the keyboard table, zoom-scaled placement, anchor screen selection, live anchor frames and accessibility |
| `muesli-native/tests/muesli-tests/menu-panel-trigger-tests.swift` | Automated test | Checks pop-up index selection, width, divider sections and anchor placement |
| `muesli-native/tests/muesli-tests/menu-context-v2-tests.swift` | Automated test | Checks request replacement, pointer conversion and the context field reveal |
| `muesli-native/tests/muesli-tests/status-panel-menu-tests.swift` | Automated test | Checks the status panel root order, recording rows, Vidshot placement and empty states |
| `muesli-native/tests/muesli-tests/date-field-calendar-tests.swift` | Automated test | Checks locale first weekday, grid states, navigation, typed parsing and the picker model |
| `muesli-native/tests/muesli-tests/folder-sections-tests.swift` | Automated test | Checks the shared folder sections and that a click on the current folder does nothing |
| `muesli-native/tests/muesli-tests/settings-definition-order-tests.swift` | Automated test | Checks neutral choices lead and scales ascend across the settings definitions |
| `muesli-native/tests/muesli-tests/export-format-tests.swift` | Automated test | Checks the Export page choices and format mapping |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/custom-menu-panel.md`
- Origin: fork-added (custom-menu-panel)

Related references:
- [item-context-menu.md](item-context-menu.md) - The context menu moved onto the floating host
- [menu-bar-menu.md](menu-bar-menu.md) - The status item panel
- [app-menus.md](app-menus.md) - The native menu bar menus kept as the one exception
- [theme.md](theme.md) - Tokens the Menu panel draws with
