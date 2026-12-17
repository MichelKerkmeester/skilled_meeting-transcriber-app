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

In this fork the page replaces the old Manage Templates modal as the template management surface. A name match on import replaces the prompt, skeleton or icon of an existing template. The old modal remains only for the Chat skill editor sheet.

A user opens the Templates page from the Templates row under Library in the sidebar, from "Manage Templates…" in the "Meeting notes" section of the "Meetings" pane of Settings, from the Meetings action panel, or from the template menu of a meeting.

---

## 2. HOW IT WORKS

### List and detail

The page uses the app's list and detail layout. The left column shows the "Starters" section with Auto and the five built-ins read-only in fixed order, and the "Custom" section with the saved array order. Rows carry a Default badge and a Skeleton badge; the custom context menu offers Duplicate, Move up, Move down and Delete, and drag reorder stays within the Custom section. The header shows the custom and starter count, "New template" and an actions menu with Import and Export.

### Viewing and editing

A starter opens read-only with its prompt and skeleton, a "Duplicate to edit" action and "Set as default" when it is not the default. A custom template opens an editor with "Name", an "Icon" disclosure, "Set as default", an "Output skeleton" editor with a placeholder insert menu, live validation, a placeholder legend and an opt-in "Add skeleton from headings", a "Prompt" editor and a "Preview" panel with two invented fixtures and an instruction-tail disclosure. "Save" and "Cancel" live in the editor header; a dirty draft asks before switching selection or starting another action. Save trims the name and texts, validates placeholders, refuses an empty name or an empty prompt and skeleton, and writes through `updateConfig`. A skeleton-only template shows that the skeleton is sent alone.

### Create, duplicate, delete and default

"New template" opens an unsaved draft with a fresh UUID on Save and an optional "Start from a starter" menu. Duplicate copies a starter or custom template into a new draft named with a unique "Copy" suffix, copies the icon, prompt and skeleton and never the default flag. Delete asks for confirmation, keeps saved meeting snapshots and resets a deleted default template to `MeetingTemplates.autoID`. Setting the default calls `updateDefaultMeetingTemplate(id:)` and reads back in Settings and every template menu.

### Import and export

The page's Import opens a JSON file panel and reports added, updated and skipped counts in a page banner, including the names of templates whose prompt, skeleton or icon changed and the first invalid-skeleton reason. Export writes the version 2 envelope with all custom templates and no starters to `muesli-templates.json`. The decoder accepts v2, the legacy bare array and the config shape, and refuses a newer version with a message. An invalid-skeleton entry is skipped and counted; a second import while one runs is refused. The Chat skill editor sheet still uses `MeetingTemplatesManagerView` with its `initialDraft` path.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Handler | line 43: MeetingTemplatesManagerView draws the list, the editor and the file panels |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 4449: createCustomMeetingTemplate stores a new custom template |
| `muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Handler | line 288: TemplatesPage draws the list, detail, editor, preview, file panels and banners |
| `muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Handler | line 14: MeetingTemplatesPageLogic holds the pure duplicate, reorder, dirty, validation and selection helpers |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 4503: duplicateCustomMeetingTemplate and the move helpers update the custom template array |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7169: showMeetingTemplatesManager selects the Templates destination |
| `muesli-native/sources/muesli-native-app/meeting-template-file-operations.swift` | Handler | Runs the import and export tasks and reports the result |
| `muesli-native/sources/muesli-native-app/sidebar-order.swift` | Handler | line 12: SidebarOrder places Templates under Library beside Meetings |
| `muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift` | Handler | line 43: MeetingTemplatesManagerView remains the Chat skill editor sheet |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift` | Automated test | Checks the Templates sidebar row, duplicate naming, reorder bounds, dirty guard, save validation, default reset, selection reconciliation, import banners and narrow threshold |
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
