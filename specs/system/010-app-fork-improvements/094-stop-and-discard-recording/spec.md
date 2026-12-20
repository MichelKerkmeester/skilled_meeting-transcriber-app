---
title: "Feature Specification: Phase 94 Step B: custom menus everywhere"
description: "Step B of the approved stop-and-discard decision, rescoped by round four: every dropdown, pop-up button, pull-down, scope chip, context menu, picker list, the status item panel and the date fields and calendar become custom design-system controls of the Menu panel v2 family, with a floating host, mark column, drill-in pages, type-to-select, a full keyboard table, an AppKit menu accessibility bridge, a native dropdown guard test and the design-system, catalog, playbook and changelog updates."
trigger_phrases:
  - "custom menus"
  - "menu panel v2"
  - "stop and discard step b"
  - "no native dropdowns"
  - "custom date field"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 94 Step B: custom menus everywhere

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator rule: no native dropdowns and only custom design-system components |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head, manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `q094b`, started from the q095 head `5a5d227e` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md` section 7, `round-4/menu-panel-v2.md`, `round-4/conversion-map.md`, `round-3/inventory.md`, `round-3/ordering.md`, `round-3/design-system-menu.md`, and the 107 architecture analysis |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator overruled round three's native menus: "regarding dropdowns, make sure we dont use any native swift components anywhere and only use our custom design system components". The operator also chose "Make them custom" for date fields and the graphical calendar, dropping exception E5, and set the component rule: follow the tiered hybrid in the 107 architecture analysis and register every new or changed component in `app/design-system/components.json` with its tier and enum axes and a README entry under the five headings. The reference rule asks for Untitled UI first and shadcn/ui, Radix Primitives, React Aria or Base UI where Untitled UI has none, translated into the app's own tokens.

### Problem Statement

The app still opened native SwiftUI `Menu`, menu-style `Picker`, `NSPopUpButton`, `NSMenu`, `.popover` choice lists and `DatePicker` across 100 dropdown surfaces and date fields. Those draw in the system accent, cannot use the app's tokens or row metrics, and had many different chosen marks, casings, orders and folder pickers.

### Purpose

One custom Menu panel family for every menu, pop-up, pull-down, chip, context menu, picker list and the status item panel, with a floating borderless host so a panel crosses window edges as a native one does. One custom date field and calendar over the person's locale calendar and first weekday. A guard test that fails a new native dropdown, and design-system, catalog, playbook, changelog and architecture docs kept aligned.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ rg -c 'NSMenu\(|NSPopUpButton|Menu \{|\.pickerStyle\(\.menu\)|\.popover\(|DatePicker\(' app/muesli-native/sources/muesli-native-app | wc -l
20
```

At the start of the run the round-three inventory search found 49 native dropdown surfaces plus the status menu, the notification chevron and the date pickers. The B1 guard test records that starting allowlist and fails both a new native dropdown and a stale allowlist entry. At the end the allowlist holds only the menu bar menus in `app-delegate.swift` and the content popovers that are cards, editors and sliders rather than choice lists.

<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- Step B of `decision.md` section 7, in commits B1 to B15 in order: B1 Menu panel v2 core, B2 triggers, B3 context menus, B4 status bar panel, B5 menu bar fixes, B6 notification chevron, B7 settings pop-ups, B8 export format, B9 scope chips, B10 inline menus, B11 pickers, B12 popover pickers, B13 narrow meeting header, B14 Command-K copy and order pass, B15 design-system docs.
- The custom date field and calendar with locale calendars, first weekday, keyboard entry and VoiceOver, converting every `DatePicker`.
- The remaining native exceptions only: the macOS menu bar menus, the system text editing menu, save and open panels, `NSAlert`, and the share and contact pickers.
- The design system: `Menu panel`, `Pop-up button`, `Pull-down button`, `Date field` and `Calendar` in `components.json`, the README Menus subsection and five-heading entries naming Untitled UI, Base UI, React Aria and Radix Primitives, the HTML specimens and rewritten Status bar panel section, the shadow ledger row and component token note in `mapping.md`.
- Docs: catalog entry `app-shell/custom-menu-panel.md`, root catalog section and fork row, `app/fork/features.tsv` row, playbook MUE-280, the changelog `Custom Menu Panel` section, `ARCHITECTURE.md` and refreshed catalog anchors.
- Tests: `MenuPanelV2Tests`, `MenuPanelTriggerTests`, `MenuContextV2Tests`, `StatusPanelMenuTests`, `NotificationChevronMenuTests`, `SettingsDefinitionOrderTests`, `ExportFormatTests`, `DateFieldCalendarTests`, `FolderSectionsTests`, `ActionCopyOrderTests` and `NativeDropdownGuardTests` in `TEST_FILTERS`.
- Re-taken reference renders for the changed screens and the full screenshot set, checked with `check_set.py`.

### Out of Scope

- Pushing, installing or driving the installed app.
- Converting native switches or segmented controls, which are not dropdowns.
- Adding dropdowns or changing the menu bar menus beyond the round-three order and copy fixes.
- The Step A discard behavior, which already landed in packet 094 before this branch.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/muesli-menu-panel.swift` | New Menu panel v2 variant, layout, keyboard table, accessibility builder, model, floating window and host, `MuesliPopUpButton`, anchor reader and trigger logic |
| `app/muesli-native/sources/muesli-native-app/muesli-date-field.swift` | New `MuesliCalendarLogic`, `MuesliDatePickerModel`, `MuesliCalendarPanelView`, `MuesliDatePanelHost` and `MuesliDateField` |
| `app/muesli-native/sources/muesli-native-app/muesli-custom-panel.swift` | New floating surface and `MuesliCustomPanelHost` for custom picker content |
| `app/muesli-native/sources/muesli-native-app/muesli-folder-sections.swift` | New shared `MuesliFolderSections` folder list builder |
| `app/muesli-native/sources/muesli-native-app/status-panel-menu.swift` | New status panel root and page order builder |
| `app/muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Mark column, group kinds, back row, value on a row, type-to-select, wrapping movement and `muesliScopeChip` updates |
| `app/muesli-native/sources/muesli-native-app/muesli-item-context-menu.swift` | Context requests bridged to the floating host, item outline, showMenu action, pull-down triggers |
| `app/muesli-native/sources/muesli-native-app/status-bar-controller.swift`, `status-panel-menu.swift` | Status item opens the custom status panel instead of an `NSMenu` with pages in sentence case |
| `app/muesli-native/sources/muesli-native-app/app-delegate.swift` | About, Services and the App menu order fixes |
| `app/muesli-native/sources/muesli-native-app/meeting-notification-controller.swift` | Chevron chevron pull-down with a Record as header and radio capture modes |
| `app/muesli-native/sources/muesli-native-app/muesli-setting-control.swift`, `paste-shortcut-control.swift`, `onboarding-view.swift` | Settings, paste and onboarding pop-ups on `MuesliPopUpButton` |
| `app/muesli-native/sources/muesli-native-app/meeting-exporter.swift`, `meeting-chat-exporter.swift`, `meeting-detail-view.swift` | Export page PDF and Markdown choices, `ExportFormatAccessory` removed |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift`, `dictionary-view.swift`, `dictionary-browser-views.swift`, `models-view.swift`, `models-list-layout.swift`, `people-view.swift`, `global-search-panel.swift`, `global-search-layout.swift`, `target-application-icon-view.swift`, `meeting-recording-player-view.swift`, `muesli-inline-table.swift`, `dictations-view.swift`, `meeting-chat-view.swift`, `chat-popover-chrome.swift`, `meeting-detail-view.swift`, `meeting-dropped-speaker-names-view.swift`, `meeting-now-overlay-view.swift`, `meeting-participants-view.swift`, `meeting-speaker-assignment-view.swift`, `meeting-templates-view.swift`, `meeting-templates-manager-view.swift`, `time-turner-view.swift`, `time-turner-page.swift`, `time-turner-recap-view.swift`, `time-turner-todos-view.swift`, `activity-list-components.swift`, `activity-list-layout.swift`, `settings-view.swift`, `shortcuts-view.swift`, `sidebar-view.swift`, `meeting-discard.swift`, `meeting-detail-chrome.swift`, `meeting-list-item-view.swift`, `meeting-media-view.swift`, `feedback-capture-view.swift`, `notch-instruction-preview.swift`, `meeting-chat-scope-picker.swift` | Converted call sites, shared component models and copy and order pass |
| `app/muesli-native/tests/muesli-tests/*` | New suites listed under Tests, guard test, updated old expectations |
| `scripts/fork.sh` | New suites in `TEST_FILTERS` |
| `app/design-system/components.json`, `README.md`, `muesli-design-system.html`, `styles/mapping.md` | Components registered, Menus subsection, entries, HTML specimens, Status bar panel section, shadow and token ledger |
| `app/feature-catalog/app-shell/custom-menu-panel.md`, `feature-catalog.md`, `app/fork/features.tsv`, catalog anchors | New feature entry and refreshed anchors |
| `app/manual-testing-playbook/app-shell/custom-menu-panel.md`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` | Playbook MUE-280, changelog section and architecture paragraph |
| `app/assets/screenshots/` | Re-taken reference renders, indexes and contact sheet |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | B1 builds the Menu panel v2 core: mark column, radio and checkbox groups, back row, value on a row, type-to-select, the full keyboard table, the AppKit accessibility tree, the floating host and round-three row changes, with a native dropdown guard test whose allowlist shrinks to only the menu bar exceptions |
| REQ-002 | B2 builds `MuesliPopUpButton`, `MuesliMenuButton` and the `muesliMenuButton` modifier, with index selection, chosen-row-over-trigger placement and fitted width |
| REQ-003 | B3 moves every item context menu to the floating host at the pointer with a one point Mist outline and showMenu action |
| REQ-004 | B4 opens the status item as the custom status panel in sentence case with event, recent, dictation model, cleanup model, meeting summary backend and Time Turner pages and refresh while open |
| REQ-005 | B5 adds About and Services and the App menu order fixes while the menu bar menus stay native |
| REQ-006 | B6 converts the notification card chevron to a pull-down with a Record as section header and radio capture modes |
| REQ-007 | B7 replaces the settings, paste shortcut and onboarding pop-ups with `MuesliPopUpButton` and adds the settings definition order test |
| REQ-008 | B8 removes `ExportFormatAccessory` and chooses PDF or Markdown on the Export page before the save panel opens |
| REQ-009 | B9 converts every scope chip and the shared table sort chip to pull-downs with radio mark columns and the round-three order |
| REQ-010 | B10 converts every remaining inline SwiftUI menu to a custom pull-down with the round-three order |
| REQ-011 | B11 converts every menu-style `Picker` to `MuesliPopUpButton` and every `DatePicker` to the custom date field and calendar with locale calendars, first weekday, keyboard entry and VoiceOver |
| REQ-012 | B12 moves the folder pickers to one `MuesliFolderSections` builder, moves the speaker picker, tag picker, template icon grid and chat history list to the floating surface, and makes recap sources a staying-open checkbox pull-down |
| REQ-013 | B13 removes the narrow meeting header menus M23 to M26 in favour of the Actions Command-K button |
| REQ-014 | B14 applies the Command-K copy and order pass P1 to P11 and the context menu changes |
| REQ-015 | B15 updates the design system, catalog, playbook, changelog, architecture and reference renders, and keeps the catalog, playbook, convention and README image checkers at their baselines |
| REQ-016 | The build prints `ok`, two gate runs pass with zero failures at or above 2928 tests, `check_set.py` passes with plain `python3`, and `scripts/done-check.sh` fails only on the manual and VoiceOver rows |

### Step A requirements

The Step A stop-and-discard behavior landed before Step B and remains part of this packet.

| ID | Requirement |
|----|-------------|
| REQ-101 | A live recording can be stopped and discarded from the Meetings panel, the context menu, the meeting page panel, the Meeting menu, the status bar menu, the notch and the pill, and Option-Command-period runs it from every window |
| REQ-102 | One sheet asks first. Cancel answers Return and Escape, "Stop and process instead" stops with processing, and "Stop and discard" comes last with Command-Delete |
| REQ-103 | A discarded live recording processes nothing: no transcript, summary, notes export, hook, full pass or completion notice. A confirmed live discard also still applies when another stop starts while the sheet is open |
| REQ-104 | A stop still processing can be discarded until its notes are saved, under the same slot and key as "Discard and stop processing…", and the summary is never sent once the discard is asked before its gate. A discarded stop removes its final chunk WAVs with its other temporary audio |
| REQ-105 | Every surface lists a meeting's actions in one order with Stop first in Recording and discard first in Delete, a separator and at least two rows below Stop, never an Option alternate of Stop |
| REQ-106 | One name for discard everywhere: sentence case in the panels, title case in the native menus |
| REQ-107 | The Stop warning offers "Discard instead…", which opens the discard sheet once the warning has closed |
| REQ-108 | Written notes can be kept as a note-only meeting through an unticked box |
| REQ-109 | After a discard, detection stays quiet for the rest of the call |
| REQ-110 | The dead "More recording actions" menu is removed, and no new native dropdown is added |
| REQ-111 | The design system documents the action, its order and the sheet with tokens only and the reference named |
| REQ-112 | Launch cleanup sweeps the microphone chunk, system chunk and microphone repair temp folders with the other meeting audio temp folders |
| REQ-113 | The build prints `ok`, two gate runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- Every converted dropdown opens a custom Menu panel or custom picker surface, and no new native dropdown exists outside the documented native exceptions.
- Pop-ups, chips, pickers, the status panel, context menus and the date field and calendar behave as specified for pointer, keyboard and VoiceOver, tested in the named suites.
- The design system documents and registers every new or changed component, and catalog, playbook, changelog, architecture and reference renders are aligned.
- `scripts/done-check.sh` fails only on the operator's manual and VoiceOver rows.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| VoiceOver hears buttons instead of a menu | The AppKit bridge exposes menu and menuItem roles and the accessibility tree is tested in `MenuPanelV2Tests` |
| Keyboard gaps lose keys a native menu handled | The keyboard table is pinned by `MenuPanelV2Tests` and the status panel ordering by `StatusPanelMenuTests` |
| A floating panel clips or opens on the wrong display | Pure `MuesliMenuPanelLayout` placement tests cover list, pop-up, pointer and status anchors and clamping |
| A settings pop-up picks a wrong value by label collision | `MuesliPopUpButton` reports selection by index and `SettingsDefinitionOrderTests` checks the definitions |
| A parallel packet adds a native dropdown | `NativeDropdownGuardTests` fails a new match outside the shrinking allowlist |
| Source line shifts break catalog anchors | The catalog anchors were refreshed and the checker is back to its one known agent-terminal finding |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The approved design is `decision.md` section 7, as specified in `round-4/menu-panel-v2.md` and mapped row by row in `round-4/conversion-map.md`, with the round-three ordering rules and the 107 tiered hybrid architecture. The Menu panel is Tier 2, a tested behaviour model plus a data-driven Root with named slots, and the triggers, pop-up button, date field and calendar follow the Untitled UI first reference rule with Base UI, React Aria and Radix Primitives where Untitled UI has no counterpart.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

1. The clone started from the q095 head `5a5d227e` (the newest passing clone) and the q095 packet's prior commits are its history. Default, pending operator.
2. The Dictionary Show filter stays a single-choice radio section instead of a staying-open checkbox section, because the replacement filter is one value, not a multi-select set. Default, pending operator.
3. The chat answer export writes Markdown directly after the save panel format picker removal, because the format is chosen on the meeting Export page for meetings. Default, pending operator.
4. The Meetings list Edit people action opens the meeting page where the people editor lives, because the list has no participants editor of its own. Default, pending operator.
5. The narrow meeting header's Actions button is the new visible Command-K entry beside any edit Done button. Default, pending operator.
6. Mixed marks draw an 8 by 2 point rounded accentText dash because the Phosphor subset has no plain minus glyph. Default, pending operator.
7. The date field uses `yyyy-MM-dd` for its typed example and accepts the locale medium, short and long forms as well. Default, pending operator.
8. The tag picker and speaker picker keep their existing content views on the shared floating surface instead of being rebuilt row by row on `MuesliAction`. Default, pending operator.
9. The content popovers that remain (citation, recording details, insights hover, people editor, recap schedule and Time Turner search, plus the dictionary threshold slider) are not choice lists and stay outside the native dropdown rule. Default, pending operator.
10. The speaker picker row and the tag picker's "On this word" rows keep their own content views and the tag picker adds the create row last, as mapped. Default, pending operator.
<!-- /ANCHOR:questions -->
