---
title: "Decision: chat skills menu"
description: "The design options for the Chat skills menu, with Option A approved: a searchable sparkle popover grouped by source, one-line descriptions, the same grouping for slash and a Manage skills sheet."
trigger_phrases:
  - "chat skills menu decision"
  - "chat skills menu option"
importance_tier: "normal"
contextType: "decision"
---
# Chat skills menu: decision

The sparkle menu in the Chat header lists thirteen skills as bare titles, mixing five bundled history skills with six built-in meeting templates and the operator's two custom templates. Nothing says what a skill is, where it came from, what it does or how to manage it. Findings and sources are in `research/research.md`. Mockups are in `mockups/`, starting at `mockups/index.html`.

## 1. What both options share

- The sparkle stays one icon button in its current `ChatHeaderBar` slot, so the model selector planned for the same header keeps its room.
- Skills are grouped by source: **From your history** (bundled `SKILL.md` skills), **Meeting templates** (Meeting summary and the five built-ins) and **Yours** (custom and imported templates).
- Every row shows a one-line description. Built-in templates get real descriptions in place of their category word.
- "/" in the composer uses the same groups and also matches on the description.
- Built in is read-only. It can be hidden or duplicated. Yours can be edited and deleted, with a note that a template change also changes meeting summaries.
- Picking a skill still only tags the draft. Nothing is sent.

## 2. Option A: grouped menu, Skills sheet in Chat

A searchable popover replaces the NSMenu, with groups, descriptions and a preview line for the highlighted skill. A Manage skills sheet inside the Chat window lists every skill with a "Show in menu" checkbox and a drag handle, and a detail pane with source, what it reads, what else uses it, its instructions and the allowed actions. A one-time tip explains what a skill is.

| For | Against |
| --- | --- |
| Answers all four gaps where the user already is, in Chat | Adds a second place where templates can be edited, beside the Templates page |
| Every skill stays two steps away, search included | The popover is custom SwiftUI, not a native menu, so it needs its own keyboard and VoiceOver work |
| One new surface (the sheet) plus a rebuilt list | The list grows as the user adds templates, but hiding and search keep it in check |
| Reuses the existing "/" list code for rows and keys | |

## 3. Option B: pinned menu, shared Skills and templates page

The sparkle stays a native menu but holds only pinned and recent skills with descriptions. "Browse all skills…" opens a palette with source tabs and a preview pane. Management moves to the main window, where the Templates page becomes "Skills and templates" with Source, Used in, Pinned and In menu columns.

| For | Against |
| --- | --- |
| One home for both concepts, which matches the code, where every template already is a skill | Sends the user out of the Chat window to manage anything |
| The menu stays short however many templates exist | A rarely used skill is three steps away, and new users have nothing pinned yet |
| Makes the template and summary link explicit through "Used in" | Three new things to build: pin state, a palette and a reworked page |
| | Renames a sidebar page the operator already knows, and touches the Templates page from packet 083, which an open peer packet (090-templates-page-refinement, not read here) is also changing |

## 4. Recommendation

**Option A.** The complaint is about context at the moment of use, and A puts the explanation, the source and the description inside the menu the operator already opens, with management one click away in the same window. B is the cleaner model, but it hides most skills behind an extra step and moves management to another window, which is the part users of ChatGPT's pinned-GPT sidebar complain about. A also builds less: one popover list and one sheet, with no pin state and no page rework. From B, keep one idea for A: the detail pane says which skills also shape meeting summaries.

This is a judgment from the research and the mockups, not from user testing. A quick check with the operator on the three open questions in `research/research.md` §5 could change the details, most likely whether hiding also stops Chat from picking a skill on its own.

## 5. Rough build plan for Option A

All paths under `app/muesli-native/sources/`. Sizes are rough.

1. **Data: source, description, hidden state and order** (small)
   - `muesli-core/muesli-history-skill.swift`: add a `source` value (history, template, yours) derived from what already exists, and a `description` that prefers a real description over the category.
   - `muesli-core/meeting-templates.swift`: add a description line to `auto` and the five `builtIns`.
   - `CustomMeetingTemplate` in `muesli-core/meeting-templates.swift`, with its codec in `muesli-core/custom-meeting-template-codec.swift`: add optional `description` and `origin` (made or imported) fields, decoded with defaults so old configs load.
   - `muesli-native-app/models.swift`: add `chat_hidden_skill_ids` and `chat_skill_order` to `AppConfig`, near `customMeetingTemplates`.
2. **Import keeps the description** (small)
   - `muesli-native-app/meeting-templates-manager-view.swift`, `SkillEditorDraft(importing:)`: read the `description:` frontmatter line as well as `name:`, and mark the origin as imported.
3. **Grouped, searchable popover** (medium)
   - `muesli-native-app/meeting-chat-view.swift`: replace `skillsMenuButton`'s `Menu` with a popover anchored to the same button. Build it from the row view in `skillSuggestions`, add section headers, the description line, the preview footer and a one-time tip stored in UserDefaults. Keep New skill…, Import SKILL.md… and add Manage skills….
   - `muesli-native-app/muesli-skill-query.swift`: match on description too, and return grouped results in the user's order with hidden skills left out of the empty query.
4. **Manage skills sheet** (medium)
   - New file `muesli-native-app/chat-skills-manager-view.swift`: list with groups, "Show in menu" checkboxes and drag to reorder, detail pane, Duplicate…, Edit…, Delete… and Open in Templates. Edit and Delete reuse `MeetingTemplatesManagerView` and `controller.deleteCustomMeetingTemplate(id:)`.
   - `muesli-native-app/meeting-chat-view.swift`: present it with `.sheet`, next to the existing `skillEditor` sheet.
5. **Chrome and copy** (small)
   - `muesli-native-app/chat-popover-chrome.swift`: no layout change. Only copy and identifiers in `ChatPopoverCopy` and `ChatPopoverIdentifiers`.
6. **Model discovery** (decision first)
   - `muesli-native-app/chat-skill-tool-session.swift`: leave as is if hidden means "menu only". Filter hidden ids out of the catalog if the operator wants hidden to mean unavailable.
7. **Tests and docs**
   - Unit tests for grouping, description matching, hidden filtering and the import description. A screenshot reference for the popover and the sheet in `muesli-tests`.
   - Feature catalog entry `app/feature-catalog/meeting-chat/meeting-chat.md`, the manual testing playbook, and the app changelog, as fork packets require.

Not in scope: the model selector and chat settings, which a parallel packet owns.
