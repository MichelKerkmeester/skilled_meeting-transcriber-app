---
title: "Templates manager"
description: "The Templates page lists the read-only starters and the custom meeting templates and lets the user create, duplicate, edit, delete, reorder, export and import them."
trigger_phrases:
  - "templates manager"
  - "templates page"
  - "manage templates"
  - "custom meeting templates"
  - "new meeting template"
version: 1.0.0.0
---

# Templates manager

## 1. OVERVIEW

The Templates page is the dedicated management page for meeting templates. It lists the read-only starters and the custom templates and lets the user create, duplicate, edit, delete, reorder, export and import them, with a preview against invented fixtures.

In this fork the page replaces the old Manage Templates modal as the template management surface. A name match on import replaces the prompt, skeleton or icon of an existing template. The old modal remains only for the Chat skill editor sheet. Opened without an initial draft, that manager view now shows the Meeting templates heading with Done separate, the centered Create your first template empty state with Import and New template, and Export only once a custom template exists.

A user opens the Templates page from the Templates row under Library in the sidebar, from "Manage Templates…" in the "Meeting notes" section of the "Meetings" pane of Settings, from the Meetings action panel, or from the template menu of a meeting.

---

## 2. HOW IT WORKS

### List and detail

The page uses the app's list and detail layout and sits against the sidebar like Meetings, Dictations and People, with the editor column capped at 760 points. The action bar heads the page with a hairline under it. The template list takes about a quarter of the page, between 270 and 320 points, and the editor column sits centred in the space beside it, so a wide window balances its margins on both sides of the editor instead of leaving them all on the right. The left column shows the "Custom" section first, in the saved array order, then the "Starters" section with the note "Read-only. Duplicate one to change it." and Auto and the five built-ins in fixed order. Up and Down walk the rows in that screen order. Rows carry a Default badge, Auto carries a neutral Fallback badge, and a custom template with an output layout carries a Layout badge. The custom context menu offers Duplicate, Move up, Move down and Delete, and drag reorder stays within the Custom section. The action bar shows the custom and starter count, "New template", the primary action and the Command-K panel with Import and Export.

### Viewing and editing

The page labels the stored prompt **Instructions** and the stored skeleton **Output layout**. The names apply on this page and its help text. The stored fields, the file format and the summary call keep their names. A starter opens read-only with "Starter" and, for Auto, "Fallback" badges, "Set as default" when it is not the default and "Duplicate to edit". A callout says starters are read-only, that Duplicate puts a copy under Custom and that the copy does not pick up later changes to the starter. Auto adds a second callout: "Auto is the general fallback. It is used when a meeting has no template and no default is set, and when the default template is deleted. It does not choose a template for you." Its Output layout reads "None. Auto uses the layout written in its instructions."

A custom template opens a guided stack in one column. The icon is a button left of the name field that opens the icon grid in a titled popover. A status line under the name reads, for example, "Custom template · Default for new meetings · Edited, not saved". The "Use for new meetings" switch sits in a card whose line says what it does: on, new meetings are summarised with this template and one meeting can still switch from its Template menu, and off falls back to Auto. While off, the line names the template new meetings use now. Then come **Instructions** ("What the model should write and how"), **Output layout** (Optional) and **Preview**, each with one line of help. The layout help states the rule once: when a layout is set the model must follow it and the instructions guide the content, and with no layout the instructions decide the layout. Two chip groups, "Filled by the app" and "Written by the model", insert a placeholder at the caret of the layout editor, or on its own line at the end when the editor does not hold the caret. The note under the editor says placeholders only work in the layout. Validation stays live. "Save" stays in the detail header above the name, and "Cancel" lives in the action bar with its Escape hint, as on the other edit screens. Escape answers that hint: an open menu or panel closes first, then a dirty draft is discarded exactly like the bar Cancel, and with nothing to discard the narrow layout leaves the detail. A dirty draft asks before switching selection or starting another action. Save trims the name and texts, validates placeholders, refuses an empty name or empty instructions and layout, and writes through `updateConfig`.

### Heading helper and preview

When the layout is empty and the instructions hold level-two or level-three headings, a callout counts them and offers "Create layout from headings" and "Keep instructions only". It states its limit before it is used: only Summary, Action Items and Decisions have a placeholder the model fills, so it names how many other sections would keep only the text written under them. The helper keeps each heading at its level and skips headings inside a fenced code block. With a valid layout the Preview renders it against the two invented fixtures with the fixture switch. With instructions only it lists the sections the instructions ask for and says the exact output depends on the meeting, instead of echoing the instructions. "What is sent to the model" discloses the instruction tail.

### Create, duplicate, delete and default

"New template" opens an unsaved draft with a fresh UUID on Save and an optional "Start from a starter" menu, drawn with the app's own Menu panel rather than a native pop-up. Duplicate copies a starter or custom template into a new draft named with a unique "Copy" suffix, copies the icon, prompt and skeleton and never the default flag. Delete asks for confirmation, keeps saved meeting snapshots and resets a deleted default template to `MeetingTemplates.autoID`. Setting the default calls `updateDefaultMeetingTemplate(id:)` and reads back in Settings and every template menu.

### Import and export

The page's Import opens a JSON file panel and reports added, updated and skipped counts in a page banner, including the names of templates whose prompt, skeleton or icon changed and the first invalid-skeleton reason. Export writes the version 2 envelope with all custom templates and no starters to `muesli-templates.json`. The decoder accepts v2, the legacy bare array and the config shape, and refuses a newer version with a message. An invalid-skeleton entry is skipped and counted; a second import while one runs is refused. The Chat skill editor sheet still uses `MeetingTemplatesManagerView` with its `initialDraft` path.
### Library page review

The Repair and Preview boards govern the page. Template list rows carry secondary metadata on a subtitle line below the name such as "Default for new meetings" instead of badges that squeeze the title. Short Instructions size to their content. An invalid Output layout names the unknown placeholder in an error notice above the field with its Remove line repair, marks the exact line and token in the shared Line-numbered editor, disables Save in the header and bar, and turns the footer primary into Go to error with the bar reading "1 layout error"; Remove line clears only the standalone offending line and preserves the draft. Preview opens from the persistent Edit and Preview switch in the detail header without saving, renders the invented sample notes as a reading-type card with the Sample meeting switch, the no-model notice and exact input behind What is sent to the model, and preserves the draft and editor position. The narrow layout keeps Back and the switch on one row, pins the action bar, restores list focus on Back and guards unsaved changes. Instruction-only templates surface the heading decision next to Instructions and name the fillable Summary, Action items and Decisions sections. Auto explains its fallback role once, starter Instructions read as reading text while only the literal layout keeps the code well, and Duplicate to edit stays primary with Set as default secondary.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Handler | line 117: MeetingTemplatesManagerView draws the list, the editor and the file panels |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 4429: createCustomMeetingTemplate stores a new custom template |
| `muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Handler | line 673: TemplatesPage draws the list, detail, editor, preview, file panels and banners |
| `muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Handler | line 14: MeetingTemplatesPageLogic holds the pure duplicate, reorder, dirty, validation, selection, list order, heading and copy helpers |
| `muesli-native/sources/muesli-native-app/design-system/molecules/muesli-form-parts.swift` | Handler | Shared form section header, callout, insert tag group and popover title |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` | Handler | MuesliMenuButton opens the Menu panel from a primary click for Start from a starter |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 4495: duplicateCustomMeetingTemplate and the move helpers update the custom template array |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7046: showMeetingTemplatesManager selects the Templates destination |
| `muesli-native/sources/muesli-native-app/meeting-template-file-operations.swift` | Handler | Runs the import and export tasks and reports the result |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Handler | line 12: SidebarOrder places Templates under Library beside Meetings |
| `muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Handler | line 117: MeetingTemplatesManagerView remains the Chat skill editor sheet |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift` | Automated test | Checks the Templates sidebar row, duplicate naming, reorder bounds, dirty guard, save validation, default reset, selection reconciliation, import banners and narrow threshold |
| `muesli-native/tests/muesli-tests/meeting-templates-guided-stack-tests.swift` | Automated test | Checks the custom-first order and keyboard order, the level-two and level-three heading reader, the section count and helper note, the status line, the default switch copy, the help lines and the chip groups |
| `muesli-native/tests/muesli-tests/meeting-template-file-operations-tests.swift` | Automated test | Checks the import message, the export file and a refused file |
| `muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | Automated test | Checks that the Manage Templates entry opens the Templates page and keeps the meetings context |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/templates-manager.md`
- Origin: fork-changed (template-transfer-and-snapshot-fallback)

Related references:
- [meeting-templates.md](meeting-templates.md) - Meeting note templates
- [template-export-import.md](template-export-import.md) - Export and import templates
