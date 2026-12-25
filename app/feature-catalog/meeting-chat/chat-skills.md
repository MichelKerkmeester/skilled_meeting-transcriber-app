---
title: "Chat skills"
description: "The Skills book icon in the Chat header opens a searchable skills menu grouped by source with a line per skill, and Manage skills shows, hides, reorders, previews, duplicates, edits and deletes them."
trigger_phrases:
  - "chat skills"
  - "chat skills menu"
  - "manage skills"
  - "hide a skill"
  - "slash skills"
version: 1.0.0.0
---

# Chat skills

## 1. OVERVIEW

The Skills book icon in the Chat header opens a searchable skills menu grouped by source with a line per skill, and Manage skills shows, hides, reorders, previews, duplicates, edits and deletes them.

A skill is a set of saved instructions. Picking one writes its tag in front of the draft and sends nothing. The menu answers what a skill is, where it comes from, what it does and how to manage it, in the Chat window where the person already is.

---

## 2. HOW IT WORKS

`TranscriberHistoryTask.catalog` gives every skill a source. **From your history** holds the five bundled skills with a `SKILL.md`. **Meeting templates** holds Meeting summary and the five built-in templates. **Yours** holds the person's own templates, made by hand or imported. Each skill carries one line that says what it does. Built-in templates now have a real line in place of their category word, and a custom template has an optional `description` and an `origin` of made or imported, decoded with defaults so an older config still loads.

The Skills book icon is a `TranscriberMenuTrigger` that opens the app's Menu panel with its filter field, not a native menu. The panel lists the groups with a quiet note after each title and a description line under each row. For a skill with `requiresQuery == true` (currently only Project brief), a preview under the list says "Add the project or topic after it. Reads the day's history about the topic you add. Nothing is sent until you send." Ordinary skills such as Hiring have no preview part. The first time it opens, a tip says "Skills are saved instructions." until the person closes it. New skill…, Import SKILL.md… and Manage skills… close the list. The filter matches the title and the description, so a search finds a skill by what it does. The arrow keys, Return, Escape and VoiceOver come from the shared panel. The slot stays one icon button next to the chat settings button, so the model chip keeps its room.

Typing "/" at the start of a composer line shows the same groups and rows under the composer, filtered on the title, the description and the tag. An empty query lists the shown skills, and typed letters also find a hidden one, marked **Hidden**. The panel header names the typed query, reading **Keep /hiring** for `/hiring` and **Keep /sum** for `/sum`. The plus menu's Skills… page uses the same groups and order.

**Manage skills…** opens a sheet in the Chat window. The list groups every skill by source with an **In menu** checkbox column, a drag handle, and the visibility sentence in the detail pane. Option-Command-Up and Option-Command-Down move the selected skill inside its group, Space shows or hides it and Escape closes the sheet. The detail pane shows the source, the line, the visibility sentence (for a hidden skill, "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills."), what it **Reads**, what it is **Also used for**, its tag and its instructions. A built-in skill offers **Duplicate to edit…** and, for a template, **Open in Templates**, beside the editing rule. One of yours also offers **Edit…** and **Delete…**, with a note that a template change also changes meeting summaries. A drag that would land in another group is refused and the row springs back. The instructions box is taller and scrolls with a visible scroll cue, and a skill that cannot be opened or imported says why in an alert. Hidden skills stay searchable in the skills menu and slash search with the **Hidden** badge.

Hiding a skill removes it from the menu, the "/" list and the plus menu only. Chat may still choose a hidden skill by itself, because its own skill list is unchanged. The hidden ids and the order are `chat_hidden_skill_ids` and `chat_skill_order` in the config. An id missing from the order keeps its catalog place after the ordered ones, so a new template appears at the end of its group. Importing a `SKILL.md` now keeps its `description:` line as the skill's line and marks it imported.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/chat-skills-menu.swift` | Shared | line 18: ChatSkillsMenu groups, orders, hides and matches skills and writes the preview |
| `native/sources/native-app/chat-skills-manager-view.swift` | Handler | line 42: ChatSkillsManagerView holds the Manage skills sheet |
| `native/sources/native-app/meeting-chat-view.swift` | Handler | Opens the skills menu from the Skills book icon, shows the "/" list and presents the sheet |
| `native/sources/native-app/design-system/organisms/action-panel.swift` | Shared | line 1267: TranscriberActionRow draws a Menu panel row with its description line |
| `native/sources/transcriber-core/history-skill.swift` | Shared | line 51: catalog gives each skill its source, line and origin |
| `native/sources/transcriber-core/meeting-templates.swift` | Shared | Holds the built-in template lines and a custom template's description and origin |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/chat-skills-menu-tests.swift` | Automated test | Grouping, order, moves and drops, hiding, "/" matching on the description, config and template coding, the import, the panel filter and heights, the sheet keys and no native menu |

---

## 4. SOURCE METADATA

- Group: Meeting chat
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-chat/chat-skills.md`
- Origin: fork-added (chat-skills-menu)

Related references:
- [meeting-chat.md](meeting-chat.md) - Asks and answers questions about saved meetings
- [chat-model-picker.md](chat-model-picker.md) - Chooses the model and settings of a chat
