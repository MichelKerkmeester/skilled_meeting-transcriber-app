---
title: "Tasks: Phase 92: chat-skills-menu"
description: "The task list for the Chat skills menu, each done line naming its evidence."
trigger_phrases:
  - "chat skills menu tasks"
  - "phase 92 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 92: chat-skills-menu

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
## Phase 1: Baseline

- [x] T001 091 passed its gates: 2984 tests in 257 suites twice, per `~/transcriber-recovery/builds/q091-summary.md`. The clone starts from its head `11c23777`
- [x] T002 Checker baseline at `11c23777`: catalog 276 entries with the one known agent-terminal finding, playbook 276 and 0, convention 0, README images PASS
- [x] T003 The c107 reference read: the popover is the Menu panel list with its field, the preview a footer part, and drag to reorder needs a keyboard twin
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Core and config

- [x] T004 `TranscriberHistoryTask.Source` and `imported`, and `catalog(custom:)` gives each template its line or a fallback that never is a category word
- [x] T005 `MeetingTemplateDefinition.summary` with the six built-in lines, `CustomMeetingTemplate.summary` stored as `description` and `origin`, kept by `CustomMeetingTemplateCodec.merge`
- [x] T006 `AppConfig.chatHiddenSkillIDs` and `chatSkillOrder` stored as `chat_hidden_skill_ids` and `chat_skill_order`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shared parts and design system

- [x] T007 Menu panel: `subtitle`, `preview`, `isSearchOnly`, `TranscriberActionSection.note`, `TranscriberActionPanelNotice`, the filter on the line, the estimate and the height cap
- [x] T008 Shared `TranscriberActionRow`, `TranscriberActionSectionHeader`, `TranscriberActionPanelNoticeView` and `TranscriberActionPanelPreview`, with the panel drawing them
- [x] T009 Design system README section, the HTML Described List and Skills Menu entry and a mapping row, with Untitled UI, Base UI and React Aria named
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Chat

- [x] T010 `ChatSkillsMenu` in `chat-skills-menu.swift`
- [x] T011 The sparkle as `TranscriberMenuTrigger` with `ChatSkillsButtonLabel`, the native `Menu` and `skillMenuItems` removed
- [x] T012 The "/" list on the shared row and header in the same groups, and the plus page in the same groups
- [x] T013 `ChatSkillsManagerView` with the list, the detail pane, drag and keys, edit, duplicate, delete and Open in Templates
- [x] T014 The editor's Description field, import keeps `description:` and marks imported, the controller stores both
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Tests, renders and docs

- [x] T015 Three new suites with 14 tests in `TEST_FILTERS`
- [x] T016 New renders `19i-chat-skills-menu`, `19j-chat-skills-slash` and `19k-chat-skills-manager`, the full set drawn at the code commit, `check_set.py` passes
- [x] T017 Catalog entry `meeting-chat/chat-skills.md`, root catalog, meeting chat entry, anchors moved, playbook MUE-277, changelog section, architecture, `features.tsv`
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T018 Build prints its `ok` line on the final app tree
- [x] T019 Two gate runs pass at or above 2928 tests
- [x] T020 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T021 Manual and VoiceOver rows in `scratch/manual.md`, after an install when nothing is recording
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T021 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A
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
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A approved in `decision.md`
- [x] CHK-103 [P1] 091 gate results read and the checker baseline captured at `11c23777`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu`, checked by `customMenuOnly`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `ChatSkillsCatalogTests`, `ChatSkillsSlashTests` and `ChatSkillsPanelTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The render fixture uses invented templates in a temporary config
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research/research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
