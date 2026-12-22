---
title: "Implementation Plan: Phase 92: chat-skills-menu"
description: "How the Chat skills menu is built as Option A: a source and a line for every skill, one grouping, order and hiding model, the sparkle and the slash list on extended Menu panel parts, a Manage skills sheet, tests, renders, docs and the build and gate runs."
trigger_phrases:
  - "chat skills menu plan"
  - "manage skills sheet plan"
  - "phase 92 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 92: chat-skills-menu

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS 14.2 and later, Swift Testing |
| **Files** | The skill catalog and templates in the core, the config, a new skills model and sheet, the Menu panel parts, the chat view, chrome and metrics, the skill editor, tests, renders, design system, catalog, playbook, changelog and architecture |
| **Storage** | No table change. Two optional config keys, `chat_hidden_skill_ids` and `chat_skill_order`, and two optional keys on a custom template, `description` and `origin` |
| **Testing** | New `ChatSkillsCatalogTests`, `ChatSkillsSlashTests` and `ChatSkillsPanelTests` in `scripts/fork.sh` `TEST_FILTERS`, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The rules live in a pure type: `ChatSkillsMenu` groups the catalog by source, applies the person's order inside each group, drops hidden skills from an empty query, matches a search on title, line and tag, and writes the preview and badges. The views draw those rows on the shared Menu panel, which gains a description line, a group note, search-only rows, a notice part and a preview footer. The "/" list draws the same shared row and header views under the composer, and the sheet edits the same two config values.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 091 passed its gates, per `~/transcriber-recovery/builds/q091-summary.md`: 2984 tests in 257 suites twice
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults named in the brief: hiding is menu only, Meeting and Daily sit in Yours, the proposed lines are used
- [x] The operator's dropdown and component-reference rules read, and the c107 reference read for 092

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suites running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

| Layer | Owner | Change |
|-------|-------|--------|
| Catalog | `TranscriberHistoryTask.catalog(custom:)` | `Source`, `imported` and a real line for every template |
| Templates | `MeetingTemplateDefinition.summary`, `CustomMeetingTemplate.summary` and `origin` | Built-in lines, optional custom description and origin, kept by a merge |
| Config | `AppConfig.chatHiddenSkillIDs`, `chatSkillOrder` | Two optional stored lists |
| Model | `ChatSkillsMenu`, `ChatSkillGroup` | Groups, order, moves, drops, hiding, matching, preview, badges, editor draft |
| Menu panel | `TranscriberAction`, `TranscriberActionSection`, `TranscriberActionPanel`, `TranscriberContextMenuLayout`, `TranscriberMenuTrigger` | Description line, note, search-only rows, notice, preview, shared row and header, estimate and height cap |
| Chat view | `MeetingChatView`, `ChatSkillsButtonLabel` | Sparkle trigger, "/" list, plus page, sheet |
| Sheet | `ChatSkillsManagerView`, `ChatSkillsManagerKeys` | List, detail pane, drag and keys, edit, duplicate, delete, open in Templates |
| Editor | `SkillEditorDraft`, `MeetingTemplatesManagerView`, `TranscriberController` | Description field, import keeps the description, origin on create |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | The Described List and Skills Menu entry |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read 091's summary, clone and branch from its head, copy the packet, read the c107 and Menu panel references.
2. Core: skill source, template lines, custom description and origin, merge and config keys.
3. `ChatSkillsMenu`: groups, order, moves, drops, hiding, matching and preview.
4. Menu panel parts and the shared row and header views.
5. Sparkle trigger, "/" list, plus page and the Manage skills sheet with its keys.
6. Editor description, import and controller.
7. Suites, focused runs, preview renders, then a full render at the code commit.
8. Docs: catalog and anchors, playbook, changelog, architecture, design system.
9. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Groups by source and a line on every row | `ChatSkillsCatalogTests.groupsBySource` |
| Order inside groups, stale ids ignored | `ChatSkillsCatalogTests.orderInsideGroups` |
| Up and down stay inside a group | `ChatSkillsCatalogTests.moveWithinGroup` |
| Drops land in front, at the end, never across | `ChatSkillsCatalogTests.dropReorders` |
| Hidden leaves the menu, a search finds it, Chat keeps it | `ChatSkillsSlashTests.hiddenOnlyLeavesTheMenu` |
| "/" matches the description and keeps groups | `ChatSkillsSlashTests.slashMatchesDescription` |
| Config keys and old configs | `ChatSkillsSlashTests.configCoding` |
| Custom description and origin, merge | `ChatSkillsSlashTests.templateDescriptionCoding` |
| Import keeps the description | `ChatSkillsSlashTests.importKeepsDescription` |
| Panel filter on the line, search-only rows | `ChatSkillsPanelTests.panelFilter` |
| Estimate and cap with the new parts | `ChatSkillsPanelTests.panelHeights` |
| Preview, badges and detail words | `ChatSkillsPanelTests.rowsAndPreview` |
| Sheet keys | `ChatSkillsPanelTests.managerKeys` |
| No native menu, no raw colour | `ChatSkillsPanelTests.customMenuOnly` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

This packet builds on the 091 commit `11c23777` and its `TranscriberMenuTrigger`, row badges and wider panel.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q092` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. The two config keys and the two template keys are optional, so a build without this packet reads the same config and ignores them.
<!-- /ANCHOR:rollback -->
