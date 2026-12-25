---
title: "Templates manager"
description: "The dedicated Templates page lists read-only starters and custom meeting templates and lets the user create, duplicate, edit, delete, reorder, set default, see a sample result, export and import them."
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

In this fork the page replaces the old Manage Templates modal as the template management surface. A name match on import replaces the prompt, skeleton, icon or description of an existing template. The old modal remains only for the Chat skill editor sheet. Opened without an initial draft, that manager view now shows the Meeting templates heading with Done separate, the centered Create your first template empty state with Import and New template, and Export only once a custom template exists.

A user opens the Templates page from the Templates row under Library in the sidebar, from "Manage templates…" in the "Templates" row of the "Meeting notes" section of the "Meetings" pane of Settings, from the Meetings action panel, or from the template menu of a meeting.

---

## 2. HOW IT WORKS

### List and detail

The page uses the app's list and detail layout and sits against the sidebar like Meetings, Dictations and People, with the document capped at 760 points. The action bar heads the page with a hairline under it. The template list takes about a quarter of the page, between 200 and 268 points, and the document sits centred in the space beside it, so a wide window balances its margins on both sides instead of leaving them all on the right. The left column shows the "Custom" section first, in the saved array order, under a header with Import… and "+ New", then the "Starters · Read only" section with Auto and the five built-ins in fixed order. Up and Down walk the rows in that screen order. Each row carries its metadata on a subtitle line under the name, such as "Default for new meetings", "Custom layout" or "Instructions only". The custom context menu offers Duplicate, Move up, Move down and Delete…, and drag reorder stays within the Custom section. The action bar reads "Templates" with the selected starter's name as its context, "New template" with Shift-Command-N, the primary action, Ask and the Command-K panel with Ask about meetings, Import and Export. While no custom template exists and nothing is open, New template is the bar's filled primary action, and the detail shows "Create your first template" with the same filled button.

### Viewing and editing

The page labels the stored prompt **Instructions** and the stored skeleton **Output layout**. The names apply on this page and its help text. The stored fields, the file format and the summary call keep their names. A starter opens read-only under a "Starter" label with its icon tile and title, "Set as default" when it is not the default or a Default badge when it is, and "Duplicate to edit" in the action bar. A "Read-only starter" notice says to duplicate to customize a copy and that Set as default uses this version for future meetings. Auto shows one callout instead: "Auto is the general fallback. It is used when a meeting has no template and no default is set, and when the default template is deleted. It does not choose a template for you." Its Output layout reads "None. Auto uses the layout written in its instructions." A starter is the same single page as a custom template, read only: its Instructions stand in the same well and type as a copy's, with the heading marks kept as text, the layout shows as the document it makes, with no plus, grip or formatting bar, and the sample result follows it.

A custom template is one document under a "Custom template" or "New template" label, with no mode switch. The icon is a chip with a caret left of a large plain title field, "Untitled template" while empty, which draws the accent ring outside the field with its gap when the keyboard brought the caret there, also over the red edge of a missing name, and moves to Instructions on Return. The "Use for new meetings" switch sits on its own row with the line "Existing meeting notes stay as they are." The switch is staged in the draft and saved with it. Then come **Instructions**, **Output layout** (Optional) and **Sample result**. Edit and sample result share one column, so the sample result always stands under the layout and every well and control of the document ends on one right edge.

The layout is edited as the formatted document it makes, in the notes block editor: headings, lists and tasks look as such, the plus and the six dot grip stand left of the hovered line, "/" opens the insert menu and the formatting bar shows over a selection. A placeholder, also one in a table or nested list, shows as a chip named Title, Date, Attendees, Summary, Action items or Decisions, while the stored text keeps `{{name}}`. A chip is stepped over and deleted as one, and copy and cut give the stored Markdown. Command-K opens the link field while words are selected, and the page's actions otherwise. The insert menu offers the placeholders and the block types, and the header's "Insert placeholder" menu inserts the chosen one at the caret the editor last held, or on its own line at the end, as an edit that Command-Z takes out again. Ask, Improve, timestamps, owners and copy block link are left out of a layout. "Show as text" shows the stored text in the numbered editor and "Show as document" goes back, and each keeps its caret and undo steps. A layout the document editor cannot hold byte for byte, such as one with old line endings, opens only as text and says so. Opening, scrolling or switching the view changes no byte and marks nothing unsaved, and an edit changes only the edited block. One line at a time stands under the editor: the error, or else a note such as "Leave the layout blank to use only your instructions." Validation stays live. The draft uses the shared edit session in the action bar: the title, "Unsaved" with a warning dot once edited, an error count that jumps to the first problem, one "Cancel" with Escape and one "Save" with Command-S, filled only while the draft can be saved. Escape answers that hint: an open menu or panel closes first, then a dirty draft is discarded and a new draft closes even while it is empty, exactly like the bar Cancel. It does so wherever the caret is, Instructions and Output layout included. In the narrow layout closing a new draft returns to the list, and with nothing to cancel both Escape and Cancel leave the detail for the list. A dirty draft asks before switching selection or starting another action in an inline "Leave this draft?" banner under the header, naming where the user is going, with Keep editing and Discard changes, one above the other on a page under 480 points. Escape, Return and the bar's Cancel keep editing, and saving the draft closes the banner. Discard changes puts the saved template back before it goes where the user was going, the list included. In a tight window "Unsaved" and the error count take a line of their own above the header's buttons. Save trims the name and texts, validates placeholders, refuses an empty name or empty instructions and layout, and writes through `updateConfig`.

### Kept unsaved drafts

An unsaved draft is written to `templates-unsaved-draft.json` beside the library shortly after the last change and at least every two seconds while changes continue. One background queue keeps the writes in order. Normal application termination flushes and waits for the newest draft. Leaving the page hands the newest write to the queue without waiting. A crash or force quit restores only the last successfully written draft and can lose changes still waiting in the 0.15-second debounce or two-second maximum-delay window. Leaving the page asks no question, so a recording or call notice never waits.

Returning to the page restores the draft as Unsaved without consuming the file. The next change writes it again. Save, Cancel, Discard and an edit that returns the draft to the stored template clear it. The kept draft carries the full stored template it began from. If that template is newer, renamed, has a newer description or was deleted, the stored version stays untouched and the kept text opens as a new unsaved template with a free name and one notice. Save checks the same baseline before updating, so an old draft never replaces a newer stored template.

A file that cannot be read is moved aside under a dated name in the same folder, also when it is found while writing, and the current draft is then written in its place. A notice names the path of the moved file and stays until it is closed, whatever is written or cleared after it. A failed move leaves the original untouched and blocks replacement, and the notice then also says that the current draft stays in memory only. A failed write keeps the draft in memory, shows a quiet page notice and tries again with the next change. Picture sessions and tests use no real kept-draft file.

### Heading helper and sample result

When the layout is empty and the instructions hold level-two or level-three headings, a callout counts them and offers "Create layout from headings" and "Keep instructions only". It states its limit before it is used: only a heading that names a summary, actions or decisions gets a placeholder the model fills, so it names how many other sections would keep only the text written under them. The helper keeps each heading at its level and skips headings inside a fenced code block. With a valid layout the Sample result renders it as an invented sample notes card, captioned "Sample meeting", and follows every change while typing. Beside the caption a switch picks the sample, Planning session or Customer call, for a custom template and a starter alike, and What is sent to the model follows the pick. With instructions only it lists the sections the instructions ask for and says the exact output depends on the meeting, instead of echoing the instructions. "What is sent to the model" discloses the instruction tail.

### Create, duplicate, delete and default

"New template" opens an unsaved draft with a fresh UUID on Save and an optional "Start from a starter" menu, drawn with the app's own Menu panel rather than a native pop-up. Duplicate copies a starter or custom template into a new draft named with a unique "Copy" suffix, copies the icon, prompt and skeleton and never the default flag. Delete asks for confirmation, keeps saved meeting snapshots and resets a deleted default template to `MeetingTemplates.autoID`. Setting the default calls `updateDefaultMeetingTemplate(id:)` and reads back in Settings and every template menu.

### Import and export

The page's Import opens a JSON file panel and says that it is running, then reports added, updated and skipped counts in the shared notice at the head of the page, including the names of templates whose prompt, skeleton, icon or description changed and the first invalid-skeleton reason. Export writes the version 2 envelope with all custom templates and no starters to `transcriber-templates.json`. The decoder accepts v2, the legacy bare array and the config shape, and refuses a newer version with a message. An invalid-skeleton entry is skipped and counted; a second import while one runs is refused. The Chat skill editor sheet still uses `MeetingTemplatesManagerView` with its `initialDraft` path.
### Library page review

The Repair and Preview boards govern the page. Template list rows carry secondary metadata on a subtitle line below the name such as "Default for new meetings" instead of badges that squeeze the title. Short Instructions size to their content. An invalid Output layout names the unknown placeholder in an error notice above the document with its Remove line repair, marks its line and token in the document, or in the Line-numbered editor when shown as text, disables Save in the bar, and shows "1 error" in the bar's edit session, which goes to the error when pressed; Remove line clears only the standalone offending line and preserves the draft. The sample result stands under the layout, renders the invented sample notes as a reading-type card with the exact input behind What is sent to the model, and never saves. The narrow layout keeps the "‹ Templates" back link, pins the action bar, restores list focus on Back and guards unsaved changes. The narrow detail header shows the open template's kind label (Starter, New template or Custom template) beside the back link. Instruction-only templates surface the heading decision next to Instructions and name the fillable Summary, Action items and Decisions sections. Auto explains its fallback role once, starter Instructions stand in the same well as a copy's, and Duplicate to edit stays primary with Set as default secondary.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-templates-manager-view.swift` | Handler | line 125: MeetingTemplatesManagerView draws the list, the editor and the file panels |
| `native/sources/native-app/controller.swift` | Handler | line 4465: createCustomMeetingTemplate stores a new custom template |
| `native/sources/native-app/meeting-templates-view.swift` | Handler | line 993: TemplatesPage draws the list, the one-page document, the sample result, file panels and banners |
| `native/sources/native-app/meeting-templates-view.swift` | Handler | line 15: MeetingTemplatesPageLogic holds the pure duplicate, reorder, dirty, validation, selection, list order, heading and copy helpers |
| `native/sources/native-app/meeting-templates-view.swift` | Handler | line 4085: TemplatesDraftKeeper serializes kept-draft writes, restoration, conflict snapshots and file recovery |
| `native/sources/native-app/notes-template-layout.swift` | Handler | What the notes block editor does for a template layout: placeholder chips, the insert menu, read-only starters and the byte check |
| `native/sources/native-app/design-system/molecules/form-parts.swift` | Handler | Shared form section header, callout, insert tag group and popover title |
| `native/sources/native-app/design-system/organisms/item-context-menu.swift` | Handler | TranscriberMenuButton opens the Menu panel from a primary click for Start from a starter |
| `native/sources/native-app/controller.swift` | Handler | line 4540: duplicateCustomMeetingTemplate and the move helpers update the custom template array |
| `native/sources/native-app/controller.swift` | Handler | line 7483: showMeetingTemplatesManager selects the Templates destination |
| `native/sources/native-app/meeting-template-file-operations.swift` | Handler | Runs the import and export tasks and reports the result |
| `native/sources/native-app/sidebar-order.swift` | Handler | line 12: SidebarOrder places Templates under Library beside Meetings |
| `native/sources/native-app/meeting-templates-manager-view.swift` | Handler | line 125: MeetingTemplatesManagerView remains the Chat skill editor sheet |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-templates-page-tests.swift` | Automated test | Checks the Templates sidebar row, duplicate naming, reorder bounds, dirty guard, the leave banner, Escape discard, save validation, default reset, selection reconciliation, import banners, narrow threshold, kept-draft timing and recovery, stored-template conflicts, file failures and keyboard handoff |
| `native/tests/transcriber-tests/notes-template-layout-tests.swift` | Automated test | Checks that the document editor keeps every byte of a layout, chips, placeholders, Undo and the insert menu |
| `native/tests/transcriber-tests/meeting-templates-guided-stack-tests.swift` | Automated test | Checks the custom-first order and keyboard order, the level-two and level-three heading reader, the section count and helper note, the editor, leave and starter copy, the default switch copy, the help lines and placeholder insertion at the remembered caret |
| `native/tests/transcriber-tests/meeting-template-file-operations-tests.swift` | Automated test | Checks the import message, the export file and a refused file |
| `native/tests/transcriber-tests/meetings-navigation-tests.swift` | Automated test | Checks that the Manage Templates entry opens the Templates page and keeps the meetings context |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/templates-manager.md`
- Origin: fork-changed (template-transfer-and-snapshot-fallback)

Related references:
- [meeting-templates.md](meeting-templates.md) - Meeting note templates
- [template-export-import.md](template-export-import.md) - Export and import templates
