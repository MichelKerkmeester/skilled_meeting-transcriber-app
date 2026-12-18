---
title: "Feature Specification: Phase 92: chat-skills-menu"
description: "The Chat skills menu as Option A of the approved decision: the sparkle opens a searchable skills popover on the Menu panel, grouped as From your history, Meeting templates and Yours with a line per skill, a preview footer and a one-time tip, the same grouping in the slash list, and a Manage skills sheet in the Chat window."
trigger_phrases:
  - "chat skills menu"
  - "manage skills sheet"
  - "skills popover"
  - "hide a chat skill"
  - "phase 92"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 92: chat-skills-menu

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, design approved as Option A |
| **Status** | Done: closed on 2026-12-18, landed on the integration branch from its refined head; manual and VoiceOver checks in the running app deferred to the operator |
| **Created** | 2026-12-17 |
| **Branch** | `q092`, started from the 091 head `11c23777` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md`, `research/research.md`, `mockups/option-a-grouped-menu.html` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator opened the sparkle in the Chat header and found a flat list of thirteen titles: "user misses context on why these skills are listed, how to manage, etc". The operator approved Option A of `decision.md`: "is approved do make sure we properly update and use design system".

### Problem Statement

The sparkle drew a native borderless menu of bare titles. Bundled history skills, built-in meeting templates and the operator's own templates ran together under one divider. A template's only line was its category word, such as "Team" or "Recruiting", shown as a tooltip at best. Nothing said what a skill is, that picking one sends nothing, where a skill comes from or how to hide, reorder, edit or delete one. Import dropped a `SKILL.md` file's description. The "/" list filtered on id and title only.

### Purpose

Explain skills where they are used: a searchable popover grouped by source with a line per skill and a preview of the highlighted one, the same groups in "/", and a Manage skills sheet in the Chat window, all on the shared Menu panel so search, keys and VoiceOver come from one place, with the new panel parts added to the design system for later lists.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 11c23777:app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift | grep -n 'Menu { skillMenuItems }\|Button(skill.title)'
$ git show 11c23777:app/muesli-native/sources/muesli-core/muesli-history-skill.swift | grep -n 'template.category ?? "Meeting template"'
```

At the base the sparkle is `Menu { skillMenuItems }` with `Button(skill.title)` rows, and a template skill's summary is its category word. REQ-001, REQ-002 and REQ-005 are met when the code commit opens the sparkle through `MuesliMenuTrigger`, every row carries a description line and the catalog gives each skill a source.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- A source for every skill (history, template, yours), a real one-line description for Meeting summary and the five built-in templates, and an optional `description` and `origin` (made or imported) on a custom template, decoded with defaults.
- `chat_hidden_skill_ids` and `chat_skill_order` in the config, and one grouping, order and hiding model in `ChatSkillsMenu`.
- The sparkle as a `MuesliMenuTrigger` on the Menu panel list variant with its filter field: groups with a note, a description line per row, glyph badges (Hidden, Needs a topic, Imported), a preview footer, a one-time tip, and New skill, Import SKILL.md and Manage skills rows.
- The "/" list with the same groups, rows and description match, hidden skills found by a search only, and a Manage row.
- The plus menu's Skills page in the same groups and order.
- The Manage skills sheet: groups with Show in menu and a drag handle, Option-Command arrows to reorder, Space to show or hide, a detail pane with source, line, reads, also used for, tag, instructions and the actions the source allows.
- Import keeps the `description:` line and marks the template imported. The skill editor gains a Description field.
- New Menu panel parts: `MuesliAction.subtitle`, `preview` and `isSearchOnly`, `MuesliActionSection.note`, `MuesliActionPanelNotice`, and shared `MuesliActionRow` and `MuesliActionSectionHeader` views.
- The design-system README, HTML and mapping entries for the described list, with the reference named.
- Swift Testing coverage registered in the gate filters, docs, and the chat reference renders.

### Out of Scope

- Taking a hidden skill away from Chat's own skill choice. Hiding is a menu setting, per the brief's default.
- A pin state, a palette or a reworked Templates page (Option B).
- The model chip and chat settings, owned by 091. The sparkle keeps its slot beside the settings button.
- Native dropdowns this packet does not touch, which the app-wide 094 Step B pass converts.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-core/muesli-history-skill.swift` | `Source`, `imported` and the template lines in `catalog(custom:)` |
| `app/muesli-native/sources/muesli-core/meeting-templates.swift` | `summary` on definitions, the built-in lines, `summary` and `origin` on a custom template |
| `app/muesli-native/sources/muesli-core/custom-meeting-template-codec.swift` | A merge keeps a description and origin |
| `app/muesli-native/sources/muesli-native-app/models.swift` | `chatHiddenSkillIDs` and `chatSkillOrder` |
| `app/muesli-native/sources/muesli-native-app/chat-skills-menu.swift` | New: groups, order, moves, drops, hiding, matching, preview, badges, editor draft |
| `app/muesli-native/sources/muesli-native-app/chat-skills-manager-view.swift` | New: the Manage skills sheet and its keys |
| `app/muesli-native/sources/muesli-native-app/muesli-list-components.swift`, `muesli-item-context-menu.swift` | Description line, group note, search-only rows, notice and preview parts, shared row and header, estimate and height cap |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-view.swift`, `chat-popover-chrome.swift`, `chat-popover-metrics.swift` | Sparkle trigger and label, "/" list, plus page, sheet, render draft key |
| `app/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift`, `muesli-controller.swift`, `muesli-skill-query.swift` | Description field and import, description on create, duplicate and set, description match |
| `app/muesli-native/tests/muesli-tests/chat-skills-menu-tests.swift` | New suites `ChatSkillsCatalogTests`, `ChatSkillsSlashTests`, `ChatSkillsPanelTests` |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Three new chat renders and a skills fixture |
| `scripts/fork.sh` | The three suites in `TEST_FILTERS` |
| `app/design-system/README.md`, `muesli-design-system.html`, `styles/mapping.md` | The Described List and Skills Menu entry |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/fork/features.tsv` | Docs aligned with the skills menu |
| `app/assets/screenshots/` | Chat renders and the three new ones |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | The sparkle opens a searchable popover on the Menu panel with its filter field, never a native menu, in the same header slot beside the settings button |
| REQ-002 | Skills are grouped as From your history, Meeting templates and Yours, each row with a one-line description, and the built-in templates have real lines in place of their category word |
| REQ-003 | The highlighted row's preview footer says what it reads and that picking it inserts the tag without sending, and a one-time tip says what a skill is until it is closed |
| REQ-004 | The "/" list uses the same groups and rows, matches on the description, and the plus menu's Skills page uses the same groups and order |
| REQ-005 | Manage skills opens a sheet in the Chat window that shows, hides, reorders, previews, duplicates, edits and deletes, with built-in skills read-only and a note that a template change also changes summaries |
| REQ-006 | Hiding a skill removes it from the menu, the empty "/" list and the plus page only. A search still finds it marked Hidden, and Chat's own skill list is unchanged |
| REQ-007 | The hidden ids and the order are stored in the config and an older config loads without them. Order moves a skill inside its group only |
| REQ-008 | A custom template keeps an optional description and origin, and importing a `SKILL.md` keeps its `description:` line and marks it imported |
| REQ-009 | Drag to reorder has a keyboard twin, and the sheet's rows carry VoiceOver actions to show, hide and move |
| REQ-010 | No new native dropdown, picker, popup or context menu |
| REQ-011 | New parts use theme roles and `rem` only, add no colour role, and are documented in the design-system README, HTML and mapping with the reference named |
| REQ-012 | The new suites run in the gate, the build prints its `ok` line, and both gate runs pass with zero failures at or above 2928 tests |
| REQ-013 | Catalog, playbook, changelog and architecture follow the skills menu, the checkers keep their baselines, and the chat renders are re-taken with `check_set.py` passing |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The popover shows the tip, the groups, a line per row and the preview, in render `19i`.
- **SC-002**: "/sum" shows the same groups with the hidden Hiring template found and marked, in render `19j`.
- **SC-003**: The Manage skills sheet shows the groups, the boxes and handles and a built-in template's detail, in render `19k`.
- **SC-004**: Grouping, order, hiding, matching, coding, import, panel parts and sheet keys are proven by the three new suites.
- **SC-005**: The build prints its `ok` line and two gate runs pass at or above 2928 tests.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A template's description changes the model's skill list too | Chat's own choice of skill could shift | The lines describe what the template already does. Chat reads the first 100 characters, as before |
| Risk | The preview part grows the panel as rows change | The panel could jump in height | Every row of the skills list carries a preview, the action rows included, so the part stays |
| Risk | Drag and drop in a SwiftUI sheet | A drop could misplace a skill | The drop logic is pure and tested, it never crosses groups, and the keyboard twin does the same move |
| Risk | Deleting a template from Chat | A meeting summary loses its template | The sheet confirms with Cancel as the default and says the template is removed from the template picker too |
| Dependency | The 091 head | The branch starts after 091's gates passed | `11c23777`, both 091 gates at 2984 tests |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The layout follows `mockups/option-a-grouped-menu.html`. Component anatomy follows the c107 reference for 092: the Menu panel list with its field, after Untitled UI's advanced dropdown search and Base UI's menu with a filter Input, List and Empty part, with React Aria's Autocomplete for the rule that the field keeps focus. The preview is a footer part. Values come from the design system only:

| Part | Values |
|------|--------|
| Sparkle | `MuesliMenuTrigger` with `ChatSkillsButtonLabel`: the 24 point header square, `backgroundHover` under the pointer, `surfaceSelected` while open |
| Popover | Menu panel 440 wide (`describedPanelWidth`), "Search skills…", groups with a `metadata` `textSecondary` title and an Inter 11 `textTertiary` note |
| Row | 46 point (`actionPanelTwoLineRowHeight`), 13 medium title, Inter 12 `textTertiary` line, neutral `MuesliBadge` tags with glyphs |
| Tip | `MuesliActionPanelNotice` on `surfacePrimary` at `cornerMedium`, Inter 12 |
| Preview | Inter 12 `textSecondary` on `backgroundHover` behind a hairline, up to three lines |
| Sheet | 760 by 600 on `backgroundBase`, a 260 point list, native checkboxes, `MuesliSelectionPlate`, a detail pane of 100 point labels |

Keyboard: the field keeps focus while Up and Down move, Return tags the skill and Escape closes, all from the shared panel. In the sheet Up and Down select, Option-Command-Up and Down reorder, Space shows or hides and Escape closes.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

| ID | Question | Default taken |
|----|----------|---------------|
| Q1 | Does hiding a skill also stop Chat from choosing it by itself? | No. Hiding removes it from the menu and "/" only. Default, pending operator |
| Q2 | Do the operator's own templates show apart from the built-in ones? | Yes, as the Yours group. Default, pending operator |
| Q3 | Built-in template lines | The proposed lines from the mockups, and written lines for the three the mockups left out. Default, pending operator |
| Q4 | When does the one-time tip go away? | When the person closes it. Default, pending operator |
| Q5 | Where does Edit or Duplicate open from the sheet? | The existing skill editor, as a sheet over the Manage skills sheet. Default, pending operator |
<!-- /ANCHOR:questions -->
