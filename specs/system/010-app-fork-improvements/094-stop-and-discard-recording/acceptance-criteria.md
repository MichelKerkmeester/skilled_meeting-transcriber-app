---
title: "Acceptance Criteria: Custom menus everywhere"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "custom menus acceptance criteria"
  - "stop and discard step b acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Custom menus everywhere

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/094-stop-and-discard-recording` Step B |
| **Scope** | Commits B1 to B15, the custom date field and calendar, design system, docs and renders |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Menu panel v2 core, When rows carry marks, pages open and keys arrive, Then the mark column, radio and checkbox groups, back row, value text, type-to-select, wrapping keyboard table, accessibility tree and floating host all work and the guard test fails a new native dropdown | `MenuPanelV2Tests`, `NativeDropdownGuardTests`, done-check leg 4 | Met | - |
| AC-002 | REQ-002 | Given the triggers, When a pop-up or pull-down opens, Then `MuesliPopUpButton` reports selection by index with the chosen row over the trigger and `MuesliMenuButton` and `MuesliMenuTrigger` open the List or List with field variant below | `MenuPanelTriggerTests`, done-check leg 4 | Met | - |
| AC-003 | REQ-003 | Given an item with a context menu, When it is secondary-clicked or opened from VoiceOver, Then the floating host opens the Context panel at the pointer, the item keeps a one point Mist outline and the showMenu action opens it | `MenuContextV2Tests`, done-check leg 4 | Met | - |
| AC-004 | REQ-004 | Given the status item, When its button is clicked, Then the custom status panel opens in sentence case with the root order, recording rows, destructive discard apart, Vidshot placement and pages | `StatusPanelMenuTests`, done-check leg 4 | Met | - |
| AC-005 | REQ-005 | Given the menu bar, When it is read, Then the App menu opens with About, What's New, Check for Updates, Settings in its own group, Services, Hide and Quit while the menu bar stays native | `StandardMenuShortcutTests.appMenuOrder`, done-check leg 5 | Met | - |
| AC-006 | REQ-006 | Given the notification card chevron, When it opens, Then a custom pull-down lists the join alternatives then a Record as header with radio capture modes | `NotificationChevronMenuTests`, done-check leg 4 | Met | - |
| AC-007 | REQ-007 | Given the settings, paste and onboarding controls, When a choice is made, Then `MuesliPopUpButton` selects by index, the disabled custom value stays first and the definitions order test holds | `SettingsDefinitionOrderTests`, done-check leg 4 | Met | - |
| AC-008 | REQ-008 | Given the Export page, When it opens, Then PDF and Markdown are chosen before the save panel opens and no app pop-up sits in the save panel | `ExportFormatTests`, done-check leg 4 | Met | - |
| AC-009 | REQ-009 | Given every scope chip and the table sort chip, When it is clicked, Then a custom pull-down opens with radio marks and the round-three order | `NativeDropdownGuardTests`, done-check leg 5 | Met | - |
| AC-010 | REQ-010 | Given every inline menu, When it opens, Then it is a custom pull-down or list-with-field panel with the mapped sections and order | `NativeDropdownGuardTests`, done-check leg 5 | Met | - |
| AC-011 | REQ-011 | Given a picker or date field, When it opens, Then every menu-style Picker uses `MuesliPopUpButton` and every DatePicker uses the custom date field or calendar with locale first weekday, keyboard entry, range and VoiceOver labels | `DateFieldCalendarTests`, done-check legs 4 and 5 | Met | - |
| AC-012 | REQ-012 | Given the folder, speaker, tag, icon, history and recap pickers, When they open, Then one folder list builder serves every folder picker, the custom panel surface holds the speaker and tag and icon content and recap sources is a staying-open checkbox pull-down | `FolderSectionsTests`, done-check leg 4 | Met | - |
| AC-013 | REQ-013 | Given the narrow meeting header, When the page narrows, Then the Actions Command-K button replaces the M23 to M26 menus | done-check leg 6 | Met | - |
| AC-014 | REQ-014 | Given the action panels and context menus, When they are read, Then the round-three copy and order pass holds and page openers carry no ellipsis | `ActionCopyOrderTests`, done-check leg 4 | Met | - |
| AC-015 | REQ-015 | Given the design system and docs, When they are read and the checkers run, Then the five components are registered and documented, the Menus subsection and Status bar panel section exist, the catalog entry and playbook MUE-280 and changelog and architecture are aligned and the checkers keep their baselines | done-check legs 7 and 8 | Met | - |
| AC-016 | REQ-016 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the renders are re-taken and `check_set.py` passes with plain `python3` | done-check legs 9 to 12 | Met | - |
| AC-017 | REQ-004, REQ-011 | Given the installed app, When the operator runs the manual pass and VoiceOver checks | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-016 are met with the evidence named. AC-017 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
