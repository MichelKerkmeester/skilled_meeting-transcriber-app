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
| AC-002 | REQ-002 | Given the triggers, When a pop-up or pull-down opens, Then `TranscriberPopUpButton` reports selection by index with the chosen row over the trigger and `TranscriberMenuButton` and `TranscriberMenuTrigger` open the List or List with field variant below | `MenuPanelTriggerTests`, done-check leg 4 | Met | - |
| AC-003 | REQ-003 | Given an item with a context menu, When it is secondary-clicked or opened from VoiceOver, Then the floating host opens the Context panel at the pointer, the item keeps a one point Mist outline and the showMenu action opens it | `MenuContextV2Tests`, done-check leg 4 | Met | - |
| AC-004 | REQ-004 | Given the status item, When its button is clicked, Then the custom status panel opens in sentence case with the root order, recording rows, destructive discard apart, Vidshot placement and pages | `StatusPanelMenuTests`, done-check leg 4 | Met | - |
| AC-005 | REQ-005 | Given the menu bar, When it is read, Then the App menu opens with About, What's New, Check for Updates, Settings in its own group, Services, Hide and Quit while the menu bar stays native | `StandardMenuShortcutTests.appMenuOrder`, done-check leg 5 | Met | - |
| AC-006 | REQ-006 | Given the notification card chevron, When it opens, Then a custom pull-down lists the join alternatives then a Record as header with radio capture modes | `NotificationChevronMenuTests`, done-check leg 4 | Met | - |
| AC-007 | REQ-007 | Given the settings, paste and onboarding controls, When a choice is made, Then `TranscriberPopUpButton` selects by index, the disabled custom value stays first and the definitions order test holds | `SettingsDefinitionOrderTests`, done-check leg 4 | Met | - |
| AC-008 | REQ-008 | Given the Export page, When it opens, Then PDF and Markdown are chosen before the save panel opens and no app pop-up sits in the save panel | `ExportFormatTests`, done-check leg 4 | Met | - |
| AC-009 | REQ-009 | Given every scope chip and the table sort chip, When it is clicked, Then a custom pull-down opens with radio marks and the round-three order | `NativeDropdownGuardTests`, done-check leg 5 | Met | - |
| AC-010 | REQ-010 | Given every inline menu, When it opens, Then it is a custom pull-down or list-with-field panel with the mapped sections and order | `NativeDropdownGuardTests`, done-check leg 5 | Met | - |
| AC-011 | REQ-011 | Given a picker or date field, When it opens, Then every menu-style Picker uses `TranscriberPopUpButton` and every DatePicker uses the custom date field or calendar with locale first weekday, keyboard entry, range and VoiceOver labels | `DateFieldCalendarTests`, done-check legs 4 and 5 | Met | - |
| AC-012 | REQ-012 | Given the folder, speaker, tag, icon, history and recap pickers, When they open, Then one folder list builder serves every folder picker, the custom panel surface holds the speaker and tag and icon content and recap sources is a staying-open checkbox pull-down | `FolderSectionsTests`, done-check leg 4 | Met | - |
| AC-013 | REQ-013 | Given the narrow meeting header, When the page narrows, Then the Actions Command-K button replaces the M23 to M26 menus | done-check leg 6 | Met | - |
| AC-014 | REQ-014 | Given the action panels and context menus, When they are read, Then the round-three copy and order pass holds and page openers carry no ellipsis | `ActionCopyOrderTests`, done-check leg 4 | Met | - |
| AC-015 | REQ-015 | Given the design system and docs, When they are read and the checkers run, Then the five components are registered and documented, the Menus subsection and Status bar panel section exist, the catalog entry and playbook MUE-280 and changelog and architecture are aligned and the checkers keep their baselines | done-check legs 7 and 8 | Met | - |
| AC-016 | REQ-016 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the renders are re-taken and `check_set.py` passes with plain `python3` | done-check legs 9 to 12 | Met | - |
| AC-017 | REQ-004, REQ-011 | Given the installed app, When the operator runs the manual pass and VoiceOver checks | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
| AC-018 | REQ-101 | Given a live recording, When the operator opens any recording surface or presses Option-Command-period, Then Stop and discard is offered | `meetingsPanelLive`, `meetingPage`, `meetingMenu`, `statusMenu`, done-check-step-a leg 2 | Met | - |
| AC-019 | REQ-102 | Given the discard sheet, When Return, Escape or Command-Delete is pressed, Then Return and Escape cancel and only Command-Delete or a click on the last button discards | `liveButtons`, `liveKeys`, `liveAnswers`, render `meeting-discard-sheet` | Met | - |
| AC-020 | REQ-103 | Given a confirmed live discard, When it runs, Then nothing is transcribed, summarized, exported or hooked and the confirmation still discards if another stop started while the sheet was open | `MeetingDiscardSheetTests.confirmedDiscardAfterStopStarted`, done-check-step-a leg 1 | Met | - |
| AC-021 | REQ-104 | Given a plain Stop still processing, When the operator discards it, Then the next gate throws, no summary is sent, nothing is saved and the final chunk WAVs are removed | `MeetingStopPhaseTests`, `MeetingStopAbandonGateTests`, render `10c-meeting-processing-discard` | Met | - |
| AC-022 | REQ-105 | Given any surface, When its actions list, Then Stop leads Recording and discard leads Delete, apart from Stop and never an Option alternate | `meetingsPanelLive`, `meetingMenu`, `statusMenu`, renders `02j` and `07d` | Met | - |
| AC-023 | REQ-106 | Given every surface, When read, Then discard has one name in its surface's casing | `oneName`, done-check-step-a leg 2 | Met | - |
| AC-024 | REQ-107 | Given the Stop warning, When Discard instead is chosen, Then the discard sheet opens once the warning has closed | `stopWarningDiscardInstead`, render `today-card-stop-warning` | Met | - |
| AC-025 | REQ-108 | Given written notes, When the sheet opens, Then an unticked keep box decides whether they stay as a note-only meeting | `keepNotesBox` | Met | - |
| AC-026 | REQ-109 | Given a discard, When detection resumes, Then it stays quiet for the rest of the call | `quietPeriod` | Met | - |
| AC-027 | REQ-110 | Given the code, When read, Then the dead menu is gone and no native dropdown is added | done-check-step-a leg 2 | Met | - |
| AC-028 | REQ-111 | Given the design system, When read, Then the action, its order and the sheet are documented with tokens only and the reference named | done-check-step-a leg 5 | Met | - |
| AC-029 | REQ-112 | Given stale files in the microphone chunk, system chunk or microphone repair temp folders, When the app launches, Then cleanup removes them | `MeetingTemporaryAudioCleanupTests.launchCleanupSweepsMeetingAudioFolders` | Met | - |
| AC-030 | REQ-113 | Given the final app tree, When built, gated twice and checked, Then the build prints `ok`, both runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes | done-check-step-a legs 7 to 10, `implementation-summary.md` | Met | See `implementation-summary.md` |
| AC-031 | REQ-101, REQ-102, REQ-104, REQ-105, REQ-108, REQ-109 | Given the installed app, When the operator runs the manual pass and VoiceOver | `scratch/manual.md` seven rows | Deferred to the operator | Needs the installed app on a throwaway recording, never during a meeting the operator cares about |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-016 and the restored Step A rows AC-018 to AC-030 are met with the evidence named. AC-017 and AC-031 are the operator's after an install, when nothing is recording.

The Step A rows are kept beside the Step B criteria so the closed packet still shows both steps at head. Their evidence includes the final chunk cleanup on a discarded stop, the in-flight-stop routing for a confirmed live discard and the launch sweep of the chunk and repair temp folders.
<!-- /ANCHOR:closure -->
