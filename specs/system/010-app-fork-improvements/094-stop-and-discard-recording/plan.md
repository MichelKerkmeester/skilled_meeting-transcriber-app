---
title: "Implementation Plan: Phase 94 Step B: custom menus everywhere"
description: "How Step B lands in commits B1 to B15: the Menu panel v2 core and guard test, the triggers, context menus, status panel, menu bar fixes, notification chevron, settings pop-ups, export format, scope chips, inline menus, pickers and the custom date field, folder and popover pickers, narrow meeting header, Command-K copy and order pass, and the design-system and docs pass with renders, build, gates and done-check."
trigger_phrases:
  - "custom menus plan"
  - "menu panel v2 plan"
  - "stop and discard step b plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 94 Step B: custom menus everywhere

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/native`, targets `TranscriberCore` and `TranscriberApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run twice by `~/transcriber-recovery/q061-work/bin/gate.sh` |
| **Clone** | `~/transcriber-recovery/land/q094b/src`, branch `q094b` from the q095 head `5a5d227e` |

### Overview

`menu-panel.swift` holds the variant, placement, keyboard, accessibility, model, window and host of the Menu panel v2, plus `TranscriberPopUpButton`. `date-field.swift` adds the custom date field, calendar logic, model, panel view and host. `custom-panel.swift` and `folder-sections.swift` serve the custom picker content and the one folder list. `status-panel-menu.swift` builds the status panel pages. Every call site in the conversion map is converted in its B commit, the guard test's allowlist shrinks after each commit, and the final docs and renders pass closes the packet.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] q095 passed its gates at `5a5d227e`, per `~/transcriber-recovery/builds/q095-summary.md`
- [x] `decision.md` section 7, `round-4/menu-panel-v2.md`, `round-4/conversion-map.md`, `round-3/inventory.md`, `round-3/ordering.md`, `round-3/design-system-menu.md` and the 107 architecture analysis read before writing code
- [x] The round-three inventory search re-run on the q095 clone and the guard allowlist seeded with today's offenders

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

```text
TranscriberActionPanel (list-components.swift)
  TranscriberAction, TranscriberActionSection, TranscriberActionMark, TranscriberActionGroupKind
  TranscriberActionPanelState, TranscriberActionPanelLogic, TranscriberTypeToSelect
  Mark column, back row, value on a row, chevron beside key cap, accentText check
        |
TranscriberMenuPanelModel + TranscriberMenuPanelLayout + TranscriberMenuPanelKeyboard
  + TranscriberMenuPanelAccessibilityView + TranscriberMenuPanelWindow + TranscriberMenuPanelHost
  (menu-panel.swift, floating borderless non-activating NSPanel at popUpMenu)
        |
Triggers: TranscriberPopUpButton | TranscriberMenuButton | TranscriberMenuTrigger | transcriberMenuButton | transcriberScopeChip
        |
Surfaces: Command-K panels (in-window) | context menus (floating) | status panel (floating)
  | settings and pickers (Pop-up) | chips and inline menus (pull-down) | folder list | tag and
  speaker and icon panels (TranscriberCustomPanelHost)
        |
Date family: TranscriberCalendarLogic + TranscriberDatePickerModel + TranscriberCalendarPanelView
  + TranscriberDatePanelHost + TranscriberDateField (date-field.swift)
        |
NativeDropdownGuardTests: scans sources, allowlist shrinks to the menu bar and content popovers
```

The Menu panel is Tier 2: a pure value model and logic plus a data-driven Root with named slots. `TranscriberPopUpButton`, `TranscriberMenuButton` and `TranscriberMenuTrigger` are the trigger controls. The date field and calendar are Tier 2 in the same family.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. B1: Menu panel v2 core (marks, groups, back row, value, type-to-select, keyboard table, accessibility tree, floating host), round-three row changes and the guard test.
2. B2: `TranscriberPopUpButton`, `TranscriberMenuButton` and the `transcriberMenuButton` modifier.
3. B3: context menus move to the floating host at the pointer, item outline and showMenu action.
4. B4: status bar panel replaces the status item `NSMenu`.
5. B5: native App menu About and Services and order fixes.
6. B6: notification card chevron pull-down.
7. B7: settings, paste and onboarding pop-ups and the settings definition order test.
8. B8: export format moved to the Export page and `ExportFormatAccessory` removed.
9. B9: scope chips and the shared table sort chip.
10. B10: remaining inline menus.
11. B11: pickers to `TranscriberPopUpButton`, the custom date field and calendar and every `DatePicker`.
12. B12: folder list builder, speaker picker, tag picker, template icon grid, chat history list and recap sources checkbox pull-down.
13. B13: narrow meeting header Actions button and M23 to M26 removal, wide re-transcribe pull-down.
14. B14: Command-K copy and order pass P1 to P11 and context menu copy.
15. B15: design system, catalog, playbook, changelog, architecture, refreshed renders, build, two gates and done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `MenuPanelV2Tests`: mark column, type-to-select, wrapping and page movement, keyboard table, list and pop-up and context and status placement, checkbox stays-open, pages and accessibility tree.
- `MenuPanelTriggerTests`: index selection, width, divider sections, variant resolution, chosen-row anchor.
- `MenuContextV2Tests`: request replacement, pointer conversion, context field reveal.
- `StatusPanelMenuTests`: root order, recording block, destructive discard apart, Vidshot placement, empty recent page, check updates.
- `NotificationChevronMenuTests`: join alternatives, Record as header, radio marks.
- `SettingsDefinitionOrderTests`: neutral choice leads, numeric and named scales ascend.
- `ExportFormatTests`: Export page choices and format mapping.
- `DateFieldCalendarTests`: locale first weekday, grid states, month and day movement, typed parsing, picker model.
- `FolderSectionsTests`: one folder list, current folder click does nothing.
- `ActionCopyOrderTests`: meeting page copy, meetings list order, global search copy and order.
- `NativeDropdownGuardTests`: probe failure and no native dropdown outside the allowlist.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

q095 head `5a5d227e` on top of q087, which includes Step A, packet 095 Phosphor icons, 107 component manifest, the design token export, the 091 to 093 chat and settings changes and the 088 to 089 inline table and table chips. No external library is added. Untitled UI, Base UI, React Aria and Radix Primitives are reference documents downloaded in the 107 context folder and are not embedded in the app.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed. Drop branch `q094b` or revert its commits to return to `5a5d227e`. No data migration runs, no stored setting changes shape and the database keeps its existing values. Reverting restores the native SwiftUI and AppKit menus and date pickers.
<!-- /ANCHOR:rollback -->
