---
title: "Tasks: Phase 94 Step B: custom menus everywhere"
description: "The task list for Step B, one line per B commit and verification step, each done line naming its evidence."
trigger_phrases:
  - "custom menus tasks"
  - "stop and discard step b tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 94 Step B: custom menus everywhere

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and reading

- [x] T001 q095 passed its gates at `5a5d227e` per `~/transcriber-recovery/builds/q095-summary.md`. The clone starts from that head
- [x] T002 `decision.md` section 7, `round-4/menu-panel-v2.md`, `round-4/conversion-map.md`, `round-3/inventory.md`, `round-3/ordering.md`, `round-3/design-system-menu.md` and the 107 architecture analysis read in full
- [x] T003 Round-three inventory search re-run over the q095 sources and the B1 guard allowlist seeded with today's offenders
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: B1 to B8, core, triggers and the status panel

- [x] T004 B1: Menu panel v2 core, mark column, radio and checkbox groups, back row, value, type-to-select, keyboard table, AppKit accessibility tree, floating host, `NativeDropdownGuardTests` and `MenuPanelV2Tests`
- [x] T005 B2: `TranscriberPopUpButton`, `TranscriberMenuButton`, `transcriberMenuButton` modifier and `MenuPanelTriggerTests`
- [x] T006 B3: context menus to the floating host at the pointer, outline and showMenu action, `MenuContextV2Tests`
- [x] T007 B4: status bar panel, `StatusPanelMenu`, `StatusPanelMenuTests`
- [x] T008 B5: native App menu About and Services
- [x] T009 B6: notification chevron pull-down, `NotificationChevronMenuTests`
- [x] T010 B7: settings, paste and onboarding pop-ups on `TranscriberPopUpButton`, `SettingsDefinitionOrderTests`
- [x] T011 B8: Export page PDF and Markdown choices, `ExportFormatAccessory` removed, `ExportFormatTests`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: B9 to B14, every call site

- [x] T012 B9: scope chips and shared sort chip
- [x] T013 B10: inline menus M1 to M22 without M17
- [x] T014 B11: pickers and custom date field and calendar, every `DatePicker`, `DateFieldCalendarTests`
- [x] T015 B12: `TranscriberFolderSections`, speaker picker, tag picker, template icon picker, chat history list, recap sources, `FolderSectionsTests`
- [x] T016 B13: narrow meeting header Actions button and M23 to M26 removal
- [x] T017 B14: Command-K copy and order pass P1 to P11, `ActionCopyOrderTests`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: B15, design system, docs and verification

- [x] T018 Components registered in `components.json`, README Menus subsection and five-heading entries, HTML specimens and Status bar panel section, mapping ledger rows
- [x] T019 Catalog entry, root catalog section and fork row, features row, playbook MUE-280, changelog section, ARCHITECTURE paragraph, refreshed anchors
- [x] T020 Renders re-taken and `check_set.py` passed with plain `python3`
- [x] T021 Build prints its `ok` line on the final app tree. Evidence: `scratch/build.log`
- [x] T022 Two gate runs pass at or above 2928 tests. Evidence: `scratch/gate1.log` and `scratch/gate2.log`
- [x] T023 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T024 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T024 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` and `round-4/`
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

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
- [x] CHK-102 [P0] Approach defined in `plan.md` and `decision.md`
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

- [x] CHK-120 [P0] New suites `MenuPanelV2Tests`, `MenuPanelTriggerTests`, `MenuContextV2Tests`, `StatusPanelMenuTests`, `NotificationChevronMenuTests`, `SettingsDefinitionOrderTests`, `ExportFormatTests`, `DateFieldCalendarTests`, `FolderSectionsTests`, `ActionCopyOrderTests` and `NativeDropdownGuardTests` pass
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

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Catalog, playbook, changelog, README and ARCHITECTURE aligned
- [x] CHK-141 [P0] Design system manifest, README, HTML and mapping aligned
- [x] CHK-142 [P0] Spec validator reports `RESULT: PASSED`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] New shared components live in `app/native/sources/native-app/`
- [x] CHK-151 [P1] Packet docs, scripts, scratch logs and design rounds live in the packet folder
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- All automated checks pass. The only open items are the operator's manual and VoiceOver rows in `scratch/manual.md`.
<!-- /ANCHOR:summary -->
