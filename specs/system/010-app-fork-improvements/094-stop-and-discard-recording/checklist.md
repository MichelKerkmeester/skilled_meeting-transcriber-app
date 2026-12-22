---
title: "Checklist: custom menus everywhere"
description: "The working checklist for Step B: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "custom menus checklist"
  - "stop and discard step b checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: custom menus everywhere

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and screenshots land locally on branch `q094b` with the Spec trailer, never pushed and never installed.

## Foundation and conversion

- [x] CHK-001 The round-three inventory search ran on the q095 clone at `5a5d227e` and seeded the B1 guard allowlist with today's offenders. Met: `native-dropdown-guard-tests.swift`, done-check leg 5.
- [x] CHK-002 B1 added the Menu panel v2 core: mark column, radio and checkbox groups, back row, value on a row, type-to-select, the full keyboard table, the AppKit menu accessibility bridge and the floating `TranscriberMenuPanelWindow` host. Met: `MenuPanelV2Tests`, `menu-panel.swift`, done-check leg 4.
- [x] CHK-003 B2 added `TranscriberPopUpButton`, `TranscriberMenuButton` and the `transcriberMenuButton` modifier, with index selection and chosen-row-over-trigger placement. Met: `MenuPanelTriggerTests`, done-check leg 4.
- [x] CHK-004 B3 moved context menus to the floating host at the pointer with the item outline and showMenu action. Met: `MenuContextV2Tests`, done-check leg 4.
- [x] CHK-005 B4 replaced the status item `NSMenu` with the custom status panel in sentence case and pages. Met: `StatusPanelMenuTests`, done-check leg 4.
- [x] CHK-006 B5 added About and Services to the native App menu while the menu bar menus stay native. Met: `StandardMenuShortcutTests.appMenuOrder`, done-check leg 5.
- [x] CHK-007 B6 converted the notification card chevron to a pull-down with a Record as header and radio capture modes. Met: `NotificationChevronMenuTests`, done-check leg 4.
- [x] CHK-008 B7 replaced the settings, paste shortcut and onboarding pop-ups with `TranscriberPopUpButton` and added the settings definition order test. Met: `SettingsDefinitionOrderTests`, done-check leg 4.
- [x] CHK-009 B8 removed `ExportFormatAccessory` and put the PDF and Markdown choices on the Export page. Met: `ExportFormatTests`, done-check leg 4.
- [x] CHK-010 B9 converted every scope chip and the shared table sort chip. Met: `NativeDropdownGuardTests`, done-check leg 5.
- [x] CHK-011 B10 converted every remaining inline menu to a custom pull-down. Met: `NativeDropdownGuardTests`, done-check leg 5.
- [x] CHK-012 B11 converted every menu-style `Picker` and added the custom date field and calendar, converting every `DatePicker`. Met: `DateFieldCalendarTests`, done-check leg 4.
- [x] CHK-013 B12 added the shared folder list builder and moved the speaker picker, tag picker, template icon grid, chat history list and recap sources onto the custom surface. Met: `FolderSectionsTests`, done-check leg 4.
- [x] CHK-014 B13 removed the narrow meeting header M23 to M26 menus and showed the Actions Command-K button. Met: done-check leg 6.
- [x] CHK-015 B14 applied the Command-K copy and order pass P1 to P11. Met: `ActionCopyOrderTests`, done-check leg 4.
- [x] CHK-016 B15 registered the Menu panel, Pop-up button, Pull-down button, Date field and Calendar in the design system, added the Menus subsection, five-heading entries, HTML specimens and Status bar panel section, and corrected the mapping ledger rows. Met: `DesignSystemManifestTests`, done-check leg 7.
- [x] CHK-017 The catalog entry, root catalog section and fork row, features row, playbook MUE-280, changelog section and ARCHITECTURE paragraph were added and the anchors refreshed. Met: checkers output, done-check leg 8.

## Build and verification

- [x] CHK-018 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 9 and 10.
- [x] CHK-019 Checkers keep their baselines: catalog 1 known finding, playbook 280 and 0, convention 0, README images PASS. Met: done-check leg 8.
- [x] CHK-020 Renders re-taken at the code commit and `check_set.py` passed with plain `python3`. Met: done-check leg 12.
- [ ] CHK-021 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, `decision.md` section 7 and round four
- [x] CHK-103 [P1] q095 gate results read and the checker baseline captured at `5a5d227e`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and component metrics only in the new and changed code, no raw colour
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton`, `.popover` choice list or `DatePicker`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] New suites in `TEST_FILTERS` pass
- [x] CHK-121 [P0] `UIPolishConventionTests`, `DesignSystemManifestTests` and `DesignTokenExportTests` pass
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 2928 tests
- [x] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P1] No colleague name, meeting title or email address in a tracked file
- [x] CHK-131 [P1] No third-party reference image is tracked under the packet
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:documentation -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML and mapping aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:documentation -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live in `app/native/sources/native-app/`
- [x] CHK-151 [P1] Packet docs, scripts, scratch logs and design rounds live in the packet folder
<!-- /ANCHOR:file-org -->

---

## Verification Summary

- All automated checks pass. The only open items are the operator's manual and VoiceOver rows in `scratch/manual.md`.
