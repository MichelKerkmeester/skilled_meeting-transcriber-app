---
title: "Feature Specification: Phase 83: meeting-templates-page"
description: "A dedicated Templates page with a list and detail layout, structured output skeletons with validated placeholders alongside the prompt, versioned import and export, a prompt-only migration path, two placement options with one recommendation, scope calls for adjacent expansions and a phased build plan. Landed as 0198e971, with the hidden install and manual checks in the running app deferred to the operator."
trigger_phrases:
  - "meeting templates page"
  - "templates page"
  - "structured meeting templates"
  - "template placeholders"
  - "meeting template ux"
  - "manage templates page"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 83: meeting-templates-page

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-15 |
| **Status** | Done: landed as `0198e971` on 2026-12-17, hidden install deferred to the operator and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-16 |
| **Branch** | main, landed as `0198e971` in this clone with no push from the records worker |
| **Parent Spec** | ../spec.md |
| **Phase** | 83 of 83 |
| **Predecessor** | 081-public-readme-and-docs-marketing, by packet numbering |
| **Successor** | None |
| **Owner** | DeepSeek for the data model, migration, placeholder engine, tests, wiring, docs and renders, and for the page visual design under goal D5, which supersedes the Opus medium split named in `plan.md` |
| **Handoff Criteria** | This packet validates with `RESULT: PASSED`, Q1 to Q12 are answered with the 2026-12-17 defaults, every acceptance row is Met, Deferred to the operator or Waived with its reason, and the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the meeting template surface of the app: the custom template model and snapshot, the templates page that replaces the Manage Templates modal as the template management surface, structured output skeletons with placeholders, the placeholder engine, versioned import and export, the built-in starter definitions, and the tests, renders, docs, skill reference alignment and changelog line that follow.

It does **not** change how a summary is generated beyond appending the validated skeleton block to the summarisation instructions. It does not change providers, transports, retries, transcript handling, notes storage, the Chat skill editor sheet that reuses the current modal, or the live skill library. It does not convert existing prompt-only templates in place, touch `meeting-notes/`, read `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`, and it does not edit `muesli-app/design-system/styles/raycast/DESIGN.md` or any other packet.

Paths in this packet are read from the tree on 2026-12-16 with `muesli-app/` present. If packet `074-flatten-app-layout` has landed before the build starts, the same paths sit under `app/`; re-read the line anchors at build start.

**Dependencies**:

- `muesli-app/AGENTS.md`, Typography and design system: Dark only, Inter, semantic `MuesliTheme` roles, `rem` tokens, no system button styles, shared rows and empty states.
- `muesli-app/design-system/README.md`: Settings tab order (`:89-91`), main-window empty states (`:150-158`), page width (`:248-255`), row and action rules (`:333-343`), sidebar density and sections (`:455-466`).
- `specs/system/010-app-fork-improvements/065-meetings-folders-navigation/spec.md:44-50` and `:184-186`: the operator chose C for folders and rejected a new sidebar destination that duplicates navigation.
- `specs/system/018-batch-resummarize-workflow` and `specs/system/019-generic-template-names`: the skill's Meeting and Daily templates, the canonical Meeting layout and the batch re-summarize workflow.
- `scripts/fork.sh:133-149`: the gated `TEST_FILTERS` that must list any new suite.
- `muesli-app/native/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift:1-121`: fixture-only renders, `MUESLI_SCREENSHOT_RENDER=1`, a synthetic `CFFIXED_USER_HOME` and `MUESLI_SCREENSHOT_ROOT`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request (verbatim, 2026-12-15)

> "Meeting template management and creation should also get a dedicated page with a lot better ux. And in general the whole meeting template feature should probably be expanded, improved etc. Besides just a prompt would be nice to have actual templates with placeholders it can use alongside it"

### Screenshot Context

The operator's screenshot, described and not available to this packet, shows the current "Manage Templates" modal with Import, Export, New template and Done buttons at the top and two templates listed below. That matches the 760 by 520 point sheet at `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift:63-101` and `:175-181`.

### Problem Statement

Templates are a first-class part of every summary: the chosen template's prompt is appended verbatim to the system prompt (`meeting-summary-client.swift:699-704`), and the template snapshot is stored on every meeting record (`storage-models.swift:501-505`). Yet the management surface is a small modal that lists only custom templates as icon, name and two lines of raw prompt (`meeting-templates-manager-view.swift:204-239`), edits them in one inline text area (`:242-321`), and offers no duplicate, no reorder, no default marker, no preview and no view of the built-ins. Built-in templates do not appear in the modal at all (`:107-115`). Import and export use an unversioned array of `{name, prompt, icon}` (`custom-meeting-template-codec.swift:56-64`, `:151-167`), and the codec message still speaks only of replacing a prompt or icon (`meeting-template-file-operations.swift:60`).

More importantly, a template is only a prompt blob. The app has no structured output contract: every template relies on prose and markdown headings inside the prompt, so a person who wants a fixed layout with a title, date, attendees, action items, decisions and a summary has to hand-write and maintain that structure in English prose. The skill side already renders notes into a canonical Meeting or Daily layout by parsing section names (`scripts/render_summary.py:70-120`), which shows that the section vocabulary is stable enough to become an explicit skeleton.

### Purpose

Give templates a dedicated, comfortable page in the app's own list and detail language, and give a template a structured output skeleton with placeholders that sits alongside its prompt. The app fills the metadata placeholders it knows, the model fills the content placeholders, validation catches unknown placeholders, and existing prompt-only templates keep working without a rewrite. The import and export file becomes versioned and backward compatible, and the skill's Meeting and Daily templates are aligned with the same section vocabulary rather than becoming a second competing system.
<!-- /ANCHOR:problem -->

---

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

Read on 2026-12-16 from the tree, planning only, no app run and no live library read:

```text
# Model and storage
muesli-core/meeting-templates.swift:8-50      CustomMeetingTemplate: id, name, prompt, icon (Codable, UUID id default, normalized icon)
muesli-core/meeting-templates.swift:53-65     MeetingTemplateSnapshot: id, name, kind, prompt
muesli-core/meeting-templates.swift:68-93     MeetingTemplateDefinition: id, title, category, icon, kind, promptBody
muesli-core/meeting-templates.swift:107-131   auto template prompt
muesli-core/meeting-templates.swift:133-256   five built-ins: one-to-one, customer-discovery, hiring, stand-up, weekly-team-meeting
muesli-core/meeting-templates.swift:258-301   icon options and normalization
muesli-core/meeting-templates.swift:318-405   allDefinitions, resolveDefinition, resolveSnapshot, snapshot(for:)
models.swift:2318, 2404, 2551, 2618, 2778, 2917   AppConfig defaultMeetingTemplateID and customMeetingTemplates in config.json
storage-models.swift:501-505                  MeetingRecord stores selectedTemplateID, Name, Kind, Prompt
dictation-store.swift:161-164, 267-276        meetings.selected_template_* columns and ALTER migrations
muesli-app/database-schema.md:332             applied notes template snapshot: selected_template_*
```

```text
# Modal, entry points and file transfer
meeting-templates-manager-view.swift:42-519   MeetingTemplatesManagerView sheet
meeting-templates-manager-view.swift:63-101   title, Import, Export, New template, Done
meeting-templates-manager-view.swift:107-115  only customMeetingTemplates() listed; built-ins absent
meeting-templates-manager-view.swift:204-239  row: icon, name, two prompt lines, Edit, Delete
meeting-templates-manager-view.swift:242-321  inline editor: Name, Icon disclosure, Prompt, Save
meeting-templates-manager-view.swift:350-374  save trims name and prompt, both required
meeting-templates-manager-view.swift:449-479  JSON open and save panels, suggested muesli-templates.json
meetings-view.swift:476-488                   sheet presented from Meetings
settings-view.swift:2435-2467                 Settings, Meetings, Meeting notes: Default template and Manage Templates...
meetings-view.swift:1252                      Meetings action panel: Meeting templates...
meeting-detail-view.swift:1291-1368            recording template menu and Manage Templates...
meeting-detail-view.swift:2970-2996            action panel template page and Manage templates...
meeting-chat-view.swift:177-186                same modal reused as Chat skill editor sheet
muesli-history-skill.swift:33-38               custom templates also appear as Chat skills
```

```text
# Import and export
meeting-template-file-operations.swift:15-79  detached decode, merge, config save, completion message, single-import guard
custom-meeting-template-codec.swift:41-64     decode portable array or config shape; encode array of name, prompt, icon
custom-meeting-template-codec.swift:66-141    merge by trimmed lowercased name, replace prompt/icon on match
custom-meeting-template-codec.swift:151-167   PortableTemplate / PortableEncodedTemplate fields

# Summarization path
meeting-summary-client.swift:288-332          summarize takes template: MeetingTemplateSnapshot
meeting-summary-client.swift:241-251          templateSnapshot appends "Write the notes in <language>."
meeting-summary-client.swift:682-705          summaryInstructions appends "Follow this note template exactly:" + template.prompt
meeting-summary-client.swift:707-752          summaryUserPrompt carries title, participants, context, notes, transcript
meeting-summary-client.swift:386, 905, 980, 1039, 1090, 1316, 1390   every backend uses summaryInstructions
muesli-controller.swift:7030-7049             selectRecordingTemplate stores chosen snapshot on the meeting
muesli-controller.swift:7059-7120             resummarize uses snapshot and saves selectedTemplate* fields
muesli-controller.swift:8549, 8962            new recordings start from defaultMeetingTemplate()
audio-file-import-controller.swift:140, 251-256, 287-290   import uses snapshot for summary and storage
muesli-controller.swift:7377, 10543           retranscription and resume regenerate with saved snapshot
```

```text
# Skill side and navigation
references/templates-and-vocabulary.md:51-65   Meeting and Daily templates in config.json and the snapshot
assets/config-snapshot/meeting-templates.json:4-16   two custom entries with id, name, icon, prompt
scripts/render_summary.py:68-120               DIVIDER, SECTION_ORDER, SECTION_ALIASES, canonical Meeting layout
app-state.swift:10-29, 45-63, 210              DashboardTab, SettingsPane, isMeetingTemplatesManagerPresented
sidebar-order.swift:11-13, 49, 90-110          SidebarOrder defaults and footer, SidebarSection library/capture/app
muesli-settings-definitions.swift:748-753      meeting_template setting choices and updateDefaultMeetingTemplate
design-system/README.md:89-91, 455-466         Settings tab order, sidebar section order and row density
```

Facts that shape the design:

1. A template is prompt only. `MeetingTemplateSnapshot` has no output skeleton, and `summaryInstructions` closes with the template prompt after base, note-preservation, manual-note and follow-up instructions (`meeting-summary-client.swift:682-705`). The model decides the headings and their order from that prose.
2. The saved meeting snapshot is prompt plus identity, not a link to the template row: deleting a template keeps old meetings readable (`meeting-templates.swift:376-405`, `meeting-templates-manager-view.swift:168-170`).
3. The modal is shared with Chat: `MeetingChatView` presents the same view as the skill editor and import target (`meeting-chat-view.swift:177-186`, draft import at `meeting-templates-manager-view.swift:22-39`). Changing the template management surface must not break that path.
4. Built-ins (`MeetingTemplates.builtIns`, `meeting-templates.swift:133-256`) are read-only code constants with fixed ids and titles, plus `auto` (`:107-131`). Only `customMeetingTemplates` live in `config.json`, and import/export only carries custom templates.
5. The skill's Meeting and Daily templates are custom entries in the live config with hardcoded ids (`assets/config-snapshot/meeting-templates.json:6-16`, `references/templates-and-vocabulary.md:53-58`). The skill's renderer is the only component that knows the canonical Meeting layout and section aliases (`scripts/render_summary.py:70-120`). The app does not know those names.
6. Navigation: main-window destinations are `DashboardTab` cases in three sidebar sections (`sidebar-order.swift:90-110`), and Settings has five fixed panes (`app-state.swift:45-63`) governed by the design-system tab order (`design-system/README.md:89-91`). Packet 065 rejected a new sidebar destination when the existing sidebar already covered folders (`065-meetings-folders-navigation/spec.md:146-149`, `:184-186`). Templates differ: no sidebar row exists for them today, and management is reachable only through a modal from Settings, Meetings and a meeting.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A dedicated Templates page replacing the modal as the template management surface, reachable from the sidebar and from every existing Manage Templates entry point, with the Chat skill editor sheet left intact.
- List and detail layout with create, duplicate, edit, delete, reorder, default template, import, export and preview against an invented fixture meeting, plus built-in starters shown read-only.
- Structured output skeleton on custom templates: placeholders with a defined syntax and escape rule, an allowed registry split into app-filled and model-filled names, validation of unknown or malformed placeholders, and composition with the prompt in the summarisation request.
- Backward-compatible template storage: optional skeleton on config entries and meeting snapshots, prompt-only templates unchanged and byte-identical in the summarisation instructions, no bulk rewrite of existing prompts.
- Versioned v2 import and export with legacy v1 and config-shape reading, merge-by-name preserved, and v2 fields for skeleton carried through.
- Tests for the model, codec, merge, placeholder engine, instruction composition and preview; fixture-only renders of the new page through `ScreenshotReferenceRenderTests`.
- App feature catalog, manual testing playbook, database schema guide, app changelog line, and skill reference alignment for `references/templates-and-vocabulary.md` and the config snapshot.
- Closing `/local-skilled-alignment` report-only run (CHK-092 style).

### Out of Scope
- Per-calendar or per-meeting-type auto-selection of templates (see section 6).
- Sharing templates beyond local file import and export, and any cloud or hosted template library.
- Per-template output language, localized skeletons or translated headings.
- Changing providers, summary retries, transcript capping, notes rendering, meeting storage other than the optional snapshot column, or the chat skill editor flow.
- Editing the live library templates in `config.json` or `meeting-notes/`; the operator migrates their own templates after review.
- Changing `muesli-app/design-system/styles/raycast/DESIGN.md`, `muesli-app/design-system/styles/mapping.md` or any theme token.
- Any other packet, including `wednesday-queue.md`.

### Files to Change (planned for the later build)

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/sources/muesli-core/meeting-templates.swift` | Modify | Optional `skeleton` on `CustomMeetingTemplate`, `MeetingTemplateDefinition` and `MeetingTemplateSnapshot`; built-in starter skeletons; snapshot fallback carries skeleton |
| `muesli-app/native/muesli-native/sources/muesli-core/meeting-template-skeleton.swift` | Create | Placeholder registry, tokenizer, validator, app-fill renderer, model-placeholder legend, instruction composer, preview renderer |
| `muesli-app/native/muesli-native/sources/muesli-core/custom-meeting-template-codec.swift` | Modify | Versioned v2 encode and decode, legacy array and config shape decoding, unknown-version refusal, merge comparing skeleton |
| `muesli-app/native/muesli-native/sources/muesli-core/storage-models.swift` | Modify | Optional `selectedTemplateSkeleton` on `MeetingRecord` |
| `muesli-app/native/muesli-native/sources/muesli-core/dictation-store.swift` | Modify | Migration adding nullable `selected_template_skeleton`, read and write on the meeting paths, legacy nil read |
| `muesli-app/native/muesli-native/sources/muesli-native-app/models.swift` | Modify | Config decode and encode of optional `skeleton` on `custom_meeting_templates`, no change for old configs |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modify | Create and update accept skeleton; duplicate and reorder helpers; default and delete rules; page navigation; pass template context to summarisation |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-summary-client.swift` | Modify | `summaryInstructions` appends skeleton block when present; prompt-only output unchanged; `templateSnapshot` preserves skeleton; accept title, date and attendees context |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-session.swift`, `audio-file-import-controller.swift` | Modify | Pass meeting title, start date and participant names into summarisation template context |
| `muesli-app/native/muesli-native/sources/muesli-native-app/app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift` | Modify | Templates destination under Library, page state, sidebar row and order test updates |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Create | The dedicated page: list, detail, editor, preview, empty states, import and export actions |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-templates-manager-view.swift`, `meeting-template-file-operations.swift` | Modify | Remove template management from the old modal path or keep it only as Chat skill editor; import and export messages cover skeleton |
| `muesli-app/native/muesli-native/sources/muesli-native-app/settings-view.swift`, `meetings-view.swift`, `meeting-detail-view.swift` | Modify | Manage Templates entries open the page; Settings keeps Default template |
| `muesli-app/native/muesli-native/tests/muesli-tests/*` | Create, Modify | Model, codec, file operation, placeholder, instruction and page logic tests; add new suites to `scripts/fork.sh` `TEST_FILTERS` |
| `muesli-app/native/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Modify | Fixture templates and the new Templates page shots |
| `muesli-app/feature-catalog/summaries-and-templates/*`, `feature-catalog.md`, `muesli-app/manual-testing-playbook/summaries-and-templates/*`, `muesli-app/database-schema.md` | Modify | Document the page, skeleton, placeholders, v2 format and snapshot column |
| `muesli-app/assets/screenshots/screens/index.md` and `dark/` | Modify | Generated shot rows and PNGs from the render run |
| `muesli-app/changelog/` pending fork file | Modify | One line naming the Templates page and structured templates, following the current version scheme |
| `references/templates-and-vocabulary.md`, `assets/config-snapshot/meeting-templates.json` | Modify | Skill reference alignment: document skeleton and v2 format, align Meeting and Daily with the placeholder vocabulary |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:options -->
## 4. THE DEDICATED TEMPLATES PAGE

### Option A: A Templates destination in the sidebar under Library (recommended)

The main window gains a Templates page, reached from a sidebar row "Templates" in the Library section beside Meetings, People and Dictionary. The page uses the app's list and detail pattern: a list column on the left, a detail and editor pane on the right. Settings, Meetings, the meetings action panel and a meeting's template menu keep their entries and now open this page instead of a sheet. Settings keeps "Default template" and gains a link row "Templates" that opens the page.

| Pros | Cons |
|------|------|
| Templates are library objects shared by Meetings and Chat, so they sit with the other library lists (People, Dictionary) | Adds one sidebar destination and an order entry to `SidebarOrder` defaults and tests |
| A full page gives room for a list, an output skeleton editor and a live preview side by side | Needs a narrow-window behaviour at the 520 point minimum and at 200 percent zoom |
| Matches the app's established keyboard list, action panel, 28 point rows and section headers | The modal remains only for the Chat skill editor, so two template surfaces coexist in code until a later cleanup |
| Works when opened from a meeting without losing the meeting page | Needs a note in `065`'s terms: unlike a Folders page, no sidebar row duplicates templates today |

### Option B: A Templates page inside Settings

Settings gets a Templates pane, or the Meetings pane pushes a full-height Templates sub-page with a back control. The modal is retired for templates; Settings keeps the default picker.

| Pros | Cons |
|------|------|
| No new sidebar destination; Settings already owns the default template and the Manage Templates entry | Settings is governed by the fixed tab order General, Dictations, Meetings, Appearance, Experimental (`design-system/README.md:89-91`); a sixth pane or a pushed sub-page breaks that convention |
| The page is naturally near the meeting summary settings | Settings is a narrow single-column form; a two-pane list, editor and preview fights the `SettingsRow` language |
| Fewer navigation files change | Opening from a meeting would jump to Settings and lose the meeting context, the exact friction the modal has today |

### Recommendation In The Raycast List Style

```text
Templates page
  Sidebar destination under Library     List, detail, skeleton editor, preview     Recommended
  Settings pane or pushed sub-page      Single-column form                         Not recommended
```

**Why A.** The request asks for a dedicated page with better UX for managing and creating templates. A modal is cramped because templates now need three things side by side: the list, the prompt and output skeleton editor, and a preview. Settings is a single-column form surface and its tab order is fixed by the design system. The sidebar already treats People and Dictionary as library destinations, and templates are the third library object the app edits. The 065 decision does not forbid this: it rejected a Folders destination because the sidebar already listed folders with counts and a filter path (`065-meetings-folders-navigation/spec.md:146-149`); the sidebar has no Templates row at all.

### Page Layout

| Region | Behaviour |
|--------|-----------|
| Header | The shared `MuesliActionBar` replaces `PageHeader` (revised by the UI review fixes, 2026-12-17): count line "2 custom, 6 starters", New template with Command-N, a primary action that is Save, Edit template or Duplicate to edit for the selection, and Actions with Command-K. The Command-K panel holds Duplicate, Set as default, Move up, Move down and Delete for the selected template, plus New template, Import templates and Export templates. No search bar, because section 6 leaves search out until the custom list grows |
| List column | About 260 to 280 points wide at normal width. Two sections with `MuesliListSectionHeader`: "Starters" (Auto and the five built-ins, read-only, fixed order) and "Custom" (the operator's templates in their saved array order). Rows are 28 to 36 points: icon, name, a default badge or star on the default template, and a skeleton badge on custom rows with an output skeleton (revised by the UI review fixes, 2026-12-17: starter rows drop the Skeleton chip, custom rows keep it, every row has a full-name tooltip and VoiceOver labels still state whether a template has a skeleton). Search is omitted until the custom list exceeds a practical size. If added later it uses the shared search bar. Selection is single, keyboard Up and Down moves selection, Return opens the editor focused on the name |
| Detail: viewing a starter | Icon, title, category, kind badge, "Read-only starter", the prompt and skeleton in reading typography, a "Duplicate to edit" primary action and "Set as default" when it is not the default (revised by the UI review fixes, 2026-12-17: this stays a button because starter detail is read-only and the spec allows a switch or a button, and one control for every case would need a starter switch that cannot be turned off). No delete or edit |
| Detail: viewing or editing a custom template | Name field, a labelled "Set as default" switch in its own row under Name and above the Icon disclosure (revised by the UI review fixes, 2026-12-17), then two stacked or tabbed editors: "Output skeleton" with placeholder insertion, live validation and a "Placeholders" legend, and "Prompt" as the existing text editor. A "Preview" tab or lower panel renders a chosen fixture meeting. The Icon disclosure label shows the selected glyph and its name. The skeleton editor, prompt editor, preview and instruction tail share `TemplateEditorChrome` with `cornerMedium` and the boxed field edge from `MuesliFieldStyle.edge`, `borderStrong` at rest, accent when focused and destructive when invalid, matching the Name field. The instruction tail is 12 pt in the same box as the preview. The placeholder legend is a `Grid` at full width so the filler and description columns line up and the card reaches the editors' right edge |
| Editor actions | Save appears only when the draft is dirty and Cancel appears when the draft is dirty or new (revised by the UI review fixes, 2026-12-17: Cancel stays on an untouched new draft because without it the only way out of a new draft is to pick another row). The action bar primary action is Save for a dirty or new draft, Edit template for a stored custom row and Duplicate to edit for a starter, and the Command-K panel holds Duplicate, Set as default, Move up, Move down, Delete, Import templates and Export templates. A dirty draft asks before switching selection, navigating away or closing |
| Create | "New template" selects an unsaved draft in the detail pane named empty; Save validates a non-empty name and at least one of prompt or skeleton; a new UUID is assigned on save. A "Start from a starter" option copies a built-in or existing template into the draft |
| Duplicate | Copies a starter or custom template to a new custom draft named "<Name> Copy" with a unique suffix, fresh UUID, same icon, prompt and skeleton, never the default flag; opens the draft for editing before saving |
| Edit | Selecting a custom row loads it into the detail pane. Changes stay local until Save. Save trims the name and both texts, validates placeholders and writes through `updateConfig`; existing meetings keep their saved snapshot |
| Delete | Destructive action with the existing confirmation alert wording about saved meeting snapshots; deleting the default resets `defaultMeetingTemplateID` to Auto as today (`muesli-controller.swift:4437-4444`) |
| Reorder | Drag and drop within the Custom section only, plus Move up and Move down in the context menu and team action panel for keyboard and accessibility. Order is the array order of `customMeetingTemplates` in `config.json`; starters stay fixed |
| Default template | Default badge in the list and detail. Setting it calls the existing `updateDefaultMeetingTemplate(id:)` path (`muesli-controller.swift:4408-4413`). The Settings picker and the page read the same value and stay in sync |
| Import | Opens the existing JSON panel. Keeps merge-by-name semantics and the running-import guard. A result banner or alert reports added, updated and skipped counts and names updated templates, including skeleton changes. Unknown newer-version files are refused with a clear message |
| Export | Exports all custom templates in the v2 format through the save panel, suggested name `muesli-templates.json`. Starters are not exported. Reports the count |
| Preview against a fixture meeting | Deterministic local render, no provider call and no network. The person picks one of two invented fixture meetings, for example "Fixture Planning Session" with participants "Fixture Owner, Fixture Reviewer" and date 2026-10-14, or "Fixture Customer Call" with one participant and no date. The preview fills app placeholders with the fixture values, shows model placeholders as labelled sample content from the fixture, and displays the final system-prompt tail that would be sent. The fixture data lives in code or tests, never in the live library |
| Empty states | No custom templates: Custom section uses `MuesliEmptyState` with title "No custom templates yet", a short detail and "New template" and "Import" actions; starters stay visible. No selection: detail pane reads "Select a template or create one". No placeholders in a skeleton: neutral helper "This skeleton has no placeholders". Skeleton-only template: prompt tab shows "No prompt instructions; the output skeleton is sent alone" |
| Narrow window | Below the list and detail threshold the page shows one column: the list, and a selected template opens the detail with a Back control, matching the meetings document pattern at 860 points (`assets/screenshots/screens/index.md:49`). At 520 by 600 the action bar stays below the editor with the count, New template and the Actions panel, and all targets stay at least 28 points (revised by the UI review fixes, 2026-12-17) |
| Accessibility | List rows read name, kind, default and skeleton presence; the skeleton editor and validation messages are labelled and announced; drag reorder has Move up and Move down alternatives; focus returns to the row after save or cancel; selection never changes font weight |

Revised by the UI review fixes, 2026-12-17: when no custom templates exist and no selection exists, the page preselects Auto so the detail pane no longer shows a second empty state beside the empty list, and the narrow layout still opens on the list.

### Empty, Loading and Error States

- Config save failure: stay on the draft, keep the edits, show the error beside the Save action.
- Import of a file with no templates or all duplicates: keep the existing plain messages (`meeting-template-file-operations.swift:38-47`) and show them in the page banner instead of a modal alert.
- A template deleted elsewhere while selected: selection reconciles to the nearest custom row or the first starter.
- Preview never reads the operator's meetings; it uses the same invented fixture data as the tests.
<!-- /ANCHOR:options -->

---

<!-- ANCHOR:placeholder-design -->
## 5. STRUCTURED TEMPLATES WITH PLACEHOLDERS

### 5.1 Data Model

`CustomMeetingTemplate` keeps `id`, `name`, `prompt`, `icon` and gains one optional field:

```text
skeleton: String?      // markdown output skeleton with placeholders; nil or absent for prompt-only templates
```

- `CustomMeetingTemplate` decoding uses `decodeIfPresent` for `skeleton`; encoding omits the key when nil so prompt-only entries in `config.json` stay byte-for-byte compatible and no config migration runs.
- `MeetingTemplateDefinition` gains `skeleton: String?` (default nil) and `MeetingTemplateSnapshot` gains `skeleton: String?` (default nil), so existing initialisers keep compiling.
- `MeetingRecord` gains `selectedTemplateSkeleton: String?`, stored in a nullable `selected_template_skeleton` column added by the existing `ALTER TABLE meetings ADD COLUMN` migration style (`dictation-store.swift:267-276`). Older rows read as nil and behave as prompt-only. `muesli-app/database-schema.md` is updated alongside.
- `MeetingTemplates.snapshot(for:)` (`meeting-templates.swift:376-405`) uses the stored prompt and skeleton when present; if the skeleton key is missing on an older stored meeting it stays nil and the prompt is used as today.
- A template is valid when its name is non-empty and at least one of `prompt` or `skeleton` is non-empty. Existing templates always have a prompt, so they stay valid. The controller's create and update methods accept `skeleton: String? = nil` so current call sites keep compiling.

### 5.2 Placeholder Syntax and Escape Rule

- A placeholder is `{{name}}` with no whitespace inside: two opening braces, a lowercase identifier matching `[a-z][a-z0-9_]*`, two closing braces. Examples: `{{title}}`, `{{action_items}}`.
- Placeholders are recognised only in the skeleton. The prompt keeps its current verbatim role, so a legacy prompt containing braces is never reinterpreted.
- Escaping: `{{{{` produces a literal `{{` and `}}}}` produces a literal `}}`, scanned left to right before placeholder matching. A lone `{` or `}` is literal. To write a literal `{{title}}` in output, write `{{{{title}}}}`.
- Malformed input (an unclosed `{{`, an empty `{{}}`, whitespace inside braces such as `{{ title }}`, uppercase or symbols in the name) is a validation error, not literal text, so typos are caught instead of sent to the model.

### 5.3 Placeholder Registry: App Fills vs Model Fills

| Placeholder | Filled by | Source | Empty behaviour |
|-------------|-----------|--------|-----------------|
| `{{title}}` | App | Meeting title passed to summarisation, already used in `summaryUserPrompt` (`meeting-summary-client.swift:716`) | "Untitled meeting" only in a preview fixture with no title; real meetings always have a title |
| `{{date}}` | App | Meeting start date formatted with the app's existing date presentation, injected formatter for tests | "Date not recorded" when a meeting has no start date |
| `{{attendees}}` | App | Participant roster names after the existing sanitising and limits of `participantNamesForPrompt` (`meeting-summary-client.swift:754-793`), comma separated | "None noted." (same phrase as `baseSummaryInstructions`, `meeting-summary-client.swift:237`) |
| `{{summary}}` | Model | A concise overview of the meeting, 2 to 3 sentences, written in the configured output language | Model writes "None noted." when the meeting holds nothing for it |
| `{{action_items}}` | Model | Markdown task list, one `- [ ]` line per action item, with owner and timing when mentioned | "None noted." |
| `{{decisions}}` | Model | Markdown bullet list of decisions reached, with owner in parentheses when mentioned | "None noted." |

The first pass registers exactly these six names. Adding a placeholder later means adding it to the registry, the legend and the tests; unknown names are rejected in the editor and on import.

### 5.4 Validation

- One pure validator returns diagnostics with ranges and codes: `unknownPlaceholder(name)`, `malformedPlaceholder`, `unclosedPlaceholder`.
- The editor shows the name and the nearest allowed placeholder in its diagnostics, turns the field edge red and disables Save while any error exists. The helper line reads "1 placeholder error blocks saving." or "N placeholder errors block saving." (revised by the UI review fixes, 2026-12-17). Open for the operator: marking the bad token inside the editor needs an attributed `NSTextView` editor, because SwiftUI `TextEditor` on macOS 14.2 cannot style ranges. The diagnostics already name each bad token, and the edge turns red. The operator decides whether a custom editor is worth that cost.
- Import v2 skips an entry whose skeleton fails validation and counts it as skipped with the placeholder error in the result message; the rest of the file still imports. Legacy v1 entries have no skeleton and cannot fail this check.
- An empty or whitespace-only skeleton is normalised to nil on save, so a template that clears its skeleton becomes prompt-only.
- Skeleton length is bounded to a practical editor limit, proposed 16 KB per template, matching the existing 64 KB import file ceiling (`meeting-templates-manager-view.swift:26`) and reported as a validation error over the limit.

### 5.5 How Skeleton and Prompt Combine in the Summarisation Request

For a prompt-only template (skeleton nil), `summaryInstructions` returns exactly the string it returns today: base and note instructions plus "Follow this note template exactly:" and the prompt (`meeting-summary-client.swift:682-705`). This is pinned by a byte-equality test so no existing template changes behaviour.

For a structured template, the app fills app placeholders in the skeleton deterministically before sending, then appends one skeleton block after the prompt block in the system instructions:

```text
<baseSummaryInstructions + existing note, manual note and follow-up instructions>

Follow this note template exactly:

<template prompt, omitted with its heading when prompt is empty>

Write the notes in <configured output language>.        (appended by templateSnapshot as today)

Use this output skeleton exactly. Keep every heading, list marker and literal line in order. Do not add headings outside the skeleton. Replace each model placeholder with the meeting content; do not output its braces. If a model placeholder has no content, write "None noted."

<app placeholders already substituted: title, date, attendees>

Model placeholders:
- {{summary}}: a concise 2 to 3 sentence overview of why the meeting happened and what it concluded.
- {{action_items}}: markdown task list lines starting "- [ ]", with owner and timing when mentioned.
- {{decisions}}: markdown bullet lines of decisions reached, with owner in parentheses when mentioned.

Output skeleton:
<the skeleton text, app placeholders substituted>
```

- The model-filled placeholders stay visible as `{{summary}}`, `{{action_items}}` and `{{decisions}}` in the skeleton so the model knows where each block goes, and the short legend tells it what to write. The model returns the completed markdown; the app does not post-process it beyond existing manual-note retention and transcript cap notices.
- The app receives one new context value (`title`, `date`, `attendees`) through `summarize` and `summaryInstructions`. Callers that already have the meeting (`muesli-controller.swift` resummarize, regenerate, retranscription and resume; `meeting-session.swift`; `audio-file-import-controller.swift`) pass title, start date and participant names. Defaults keep existing tests compiling.
- `templateSnapshot(_:outputLanguage:)` (`meeting-summary-client.swift:241-251`) preserves the skeleton field and still appends the language sentence at the end.
- The skill renderer's section aliases (`scripts/render_summary.py:72-90`) stay the canonical Meeting and Daily layout. Starter skeletons and the skill snapshot use those same section names so a structured template's output still renders through `render_summary.py`.

### 5.6 Backward Compatibility and Migration

1. Existing prompt-only custom templates: `skeleton` is nil, config JSON is unchanged, summarisation instructions are byte-identical, and the page shows them with an empty Output skeleton tab. Nothing is rewritten in bulk.
2. Optional opt-in help: in the skeleton tab, "Add skeleton from headings" builds a skeleton from the template's existing markdown headings when present, for example `## Action Items` becomes a heading with `{{action_items}}` under it, or a default starter skeleton is offered. It writes only on Save.
3. Existing meetings: stored `selectedTemplatePrompt` keeps working. New structured snapshots also store `selected_template_skeleton`; old rows read nil.
4. Import accepts: v2 object, legacy bare array of v1 entries, and app config object with `custom_meeting_templates`. Export writes v2 only. Unknown higher version is refused with a message naming the version.
5. Merge by trimmed lowercased name is unchanged. An existing template is updated when its prompt, skeleton or icon differs; IDs and names are preserved. Result lines say "prompt, skeleton or icon" where they said "prompt or icon".
6. Removal of a template still leaves existing meetings with their saved snapshot; deleting the default resets it to Auto.

### 5.7 Versioned Import and Export Format (v2)

```json
{
  "format": "muesli-templates",
  "version": 2,
  "templates": [
    {
      "name": "Fixture Follow-up",
      "icon": "square.and.pencil",
      "prompt": "Use a concise, factual tone and keep owners next to tasks.",
      "skeleton": "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Action Items\n{{action_items}}\n\n## Decisions\n{{decisions}}\n"
    }
  ]
}
```

- v2 fields per entry: `name` (required), `icon` (optional, normalised as today), `prompt` (required unless skeleton is present), `skeleton` (optional; omitted for prompt-only entries).
- Decoder checks `format` and `version` when the root is an object with `version`; version 1 or a bare array is read as legacy; a version above 2 is refused with a message such as "This template file was made with a newer version of Muesli."
- The app config shape `{ "custom_meeting_templates": [...] }` stays readable and can carry the optional `skeleton` key once Muesli saves it.
- `CustomMeetingTemplateCodec` tests cover v2 round trip, v1 array import, config shape import, unknown version refusal, merge with skeleton change, and no-change re-import.

### 5.8 How App Templates and Skill Templates Relate Today and After

Today the app knows `auto` and five hardcoded built-ins (`meeting-templates.swift:107-256`), while the skill's canonical Meeting and Daily templates are two custom entries in the operator's `config.json` with fixed ids (`assets/config-snapshot/meeting-templates.json:4-16`, `references/templates-and-vocabulary.md:51-65`). The skill renderer normalises model output into those layouts by section names (`scripts/render_summary.py:70-120`) and the batch workflow regenerates summaries from them (`specs/system/018-batch-resummarize-workflow/spec.md:36-42`). The two sides meet only through section words in prose.

After this packet, both sides share one explicit vocabulary. App templates gain an optional skeleton; the skill reference documents the placeholder syntax, the six registered names and the v2 file; the snapshot's Meeting and Daily entries gain skeletons whose headings match `render_summary.py`'s section order and aliases; the built-in starter skeletons use the same headings. The app still does not load skill files and the skill still does not parse app source, so no runtime coupling is added. The skill's own Meeting and Daily remain the operator's custom templates in the live library until the operator converts them with the editor or replaces them from the updated snapshot; this packet does not write the live library.
<!-- /ANCHOR:placeholder-design -->

---

<!-- ANCHOR:expansions -->
## 6. OTHER EXPANSIONS

| Expansion | Scope | Reason |
|-----------|-------|--------|
| Per-calendar or per-meeting-type auto-selection | Out | Needs a mapping model (calendar id or event pattern to template), conflict precedence, settings UI, readback and privacy review for calendar data. None of that is required to make templates structured and pleasant to manage; the page and skeleton earn their place first. A follow-up packet can add the mapping and reuse the same default and resolution rules (`meeting-templates.swift:322-348`) |
| Built-in starter templates | In (limited) | Auto and the five existing built-ins appear read-only in the page with Duplicate and Set as default. The five built-ins gain optional skeletons matching their existing headings; Auto stays prompt-only to keep default behaviour byte-identical. No new built-ins are added this packet, so the operator's custom "Meeting" and "Daily" names do not collide with a built-in of the same name |
| Sharing | Out (file export and import stays in) | Local v2 export and import already covers moving templates between Macs. Link sharing, a template gallery or sync needs a backend or iCloud schema and a privacy call; none is needed for the request |
| Language | Out (existing output language stays unchanged) | `meetingSummaryOutputLanguage` already appends one sentence to the template prompt (`meeting-summary-client.swift:241-251`). Per-template language, translated skeleton headings and localized legends need product decisions about whether headings translate with content; defer until the skeleton format has real use |
| Placeholder loops, conditionals or custom fields | Out | The six registered placeholders cover the request; a template expression language would add a parser surface and failure modes before the simple form is proven |
| Template categories, tags or search | Out | With two to a few dozen templates the list reads without them; add search only when the list grows |
<!-- /ANCHOR:expansions -->

---

<!-- ANCHOR:requirements -->
## 7. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The request is recorded verbatim, with the current model, storage, modal, import and export, and summarisation path cited by file and line. |
| REQ-002 | Two page placement options are written with pros and cons, a recommendation in the Raycast list style, and the recommended page layout covering list, detail, create, duplicate, edit, delete, reorder, default, import, export, preview against a fixture meeting and empty states. |
| REQ-003 | Structured templates add an optional output skeleton alongside the prompt, with a defined placeholder syntax, escape rule, the six registered placeholders split into app-filled and model-filled, validation of malformed and unknown placeholders, and the composition rule in the summarisation request. |
| REQ-004 | Prompt-only templates keep working with byte-identical instructions; import and export are versioned v2 while reading legacy array and config shapes; merge by name keeps its existing behaviour. |
| REQ-005 | Other expansions are listed with an in or out scope call and a reason: auto-selection, built-in starter templates, sharing, language. |
| REQ-006 | A phased plan names DeepSeek for the data model and migration, placeholder engine and tests, Opus medium for the page visual design only, fixture-only renders through `ScreenshotReferenceRenderTests` with a synthetic `CFFIXED_USER_HOME`, docs, skill reference alignment, the app changelog line and a closing `/local-skilled-alignment` report-only run (CHK-092 style), with concrete first tasks. |
| REQ-007 | Open questions carry Q ids and a recommended default for each. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-008 | The skill reference alignment states how app templates and skill templates relate today and after the packet, and keeps the Meeting and Daily snapshot aligned with the renderer's section vocabulary. |
| REQ-009 | The plan names every file, test suite, `scripts/fork.sh` `TEST_FILTERS` entry and record the build will touch. |
| REQ-010 | This packet validates with `RESULT: PASSED` and changes no file outside its folder. |

### P2 - Optional (defer with a documented reason)

| ID | Requirement |
|----|-------------|
| REQ-011 | A generated skeleton helper from existing prompt headings, offered as an opt-in editor action. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 8. SUCCESS CRITERIA

- **SC-001**: The packet validates with `RESULT: PASSED`, contains the seven named files and no em dash, and leaves every other file and packet untouched.
- **SC-002**: A reader can find, without re-opening the app source, where templates live, how the modal works today, where the prompt goes, where the skill templates live, and why the sidebar option is recommended.
- **SC-003**: The placeholder design names exact tokens, the app-filled and model-filled split, the escape rule, the validation errors and the instruction text shape, with a byte-equality promise for prompt-only templates.
- **SC-004**: The v2 file shape and the accepted legacy shapes are written down, including version checking and merge semantics.
- **SC-005**: Phases name owner, files, verification and records, and the first tasks are concrete enough to start without another research pass.
- **SC-006**: Every open question has an id and a default; Q1 and the other defaults can be accepted or overridden before the build.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:nfr -->
## 9. NON-FUNCTIONAL REQUIREMENTS

### Performance
- The placeholder scan is linear over the skeleton text, and app-filled substitution runs once per summary request before the provider call.
- Preview runs locally and synchronously over small strings, with no provider call, no file read and no database write.
- The page reads config from `appState`; list rendering is lazy and reorder only rewrites the config array.

### Security and Privacy
- Preview uses invented fixture meetings only and never reads the operator's library.
- No new network call, credential, permission or analytics event. The summary request still goes only to the provider configured today.
- Imported templates are plain JSON text with a size ceiling; the skeleton is sent to the configured summary provider as instructions, and the existing base instructions already tell the model to treat captured context as quoted source, so skeleton literal text is treated as template instruction authored by the operator, never as meeting content.

### Reliability
- A malformed or unknown placeholder cannot be saved or imported into a template.
- A failed config save keeps the editor draft and shows the error beside Save.
- Unknown future export versions are refused without touching stored templates.
- A second import while one runs stays refused.

### Accessibility
- List, editor, placeholder validation and reorder are fully keyboard reachable; reorder has Move up and Move down alternatives.
- Validation messages are associated with the editor field and announced on save attempt.
- Layout follows Reduce Motion, the semantic color roles and the Dark-only rule.

### Compatibility
- Prompt-only summarisation instructions are byte-identical to before.
- Old config files and old stored meeting snapshots decode without migration writes.
- The Chat skill editor sheet keeps its current create, edit and import behaviour.
<!-- /ANCHOR:nfr -->

---

<!-- ANCHOR:edge-cases -->
## 10. EDGE CASES

| Case | Expected |
|------|----------|
| Prompt-only template opens in the editor | Output skeleton tab is empty with helper text and "Add skeleton from headings" when headings exist; Save stays valid; instructions unchanged |
| Skeleton-only template | Valid when name and skeleton are non-empty; prompt block is omitted from instructions; helper says the skeleton is sent alone |
| Both prompt and skeleton empty | Save refuses with the existing prompt error wording extended to mention the skeleton |
| Unknown placeholder such as `{{owner}}` | Editor marks it and disables Save; import v2 skips that entry and reports it |
| Escaped braces `{{{{title}}}}` | Renders as literal `{{title}}` in the preview and in the instructions sent to the model |
| Unclosed or spaced braces | Validation error naming the position; never sent |
| Template with `{{summary}}` repeated twice | Valid; the model fills both occurrences; preview shows sample content in both |
| App placeholder when data is missing | Title falls back only in fixture preview; date and attendees use the documented empty phrases; real meetings always have a title |
| Existing meeting whose template was later given a skeleton | The stored snapshot has no skeleton, so it stays prompt-only until regenerated with the template |
| Deleting the default custom template | Default resets to Auto; list badge moves to Auto |
| Duplicating a template named "Fixture Follow-up" twice | Names become unique copies; IDs differ; editing one does not touch the other |
| Importing own v2 export | All skipped, no change |
| Importing a v1 array | Read as legacy prompt-only templates and merged as today |
| Importing a version 3 file | Refused with a newer-version message; existing templates unchanged |
| Import file with one valid and one invalid skeleton entry | Valid entry imports; invalid entry counted as skipped with the placeholder error |
| Reorder with a selection and unsaved draft | Reorder is refused or blocked while dirty; selection and draft stay put |
| Narrow window and 200 percent zoom | Single-column page with Back; actions stay reachable; text never shrinks below design minimums |
| Templates list empty | Starters section remains; Custom shows the `MuesliEmptyState` with New template and Import |
| Chat skill editor opened while Templates page exists | The old modal path still edits and saves a custom template as a Chat skill, or the entry routes to the page if the team decides to unify (not in this packet) |
| Skill Meeting or Daily template opened in the page | Shown as a custom template; if converted, its headings stay readable by `render_summary.py` |
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## 11. COMPLEXITY ASSESSMENT

| Signal | Value |
|--------|-------|
| Files touched | 1 new core engine, 4 core model and store files, 1 new page view, about 8 app files, tests, renders, docs and 2 skill files |
| Estimated change | Medium to large: roughly 900 to 1,500 lines across model, engine, page and tests |
| Data or schema change | Optional config key `skeleton`; optional nullable database column `selected_template_skeleton`; versioned file format |
| New dependency | None |
| Level | 2 for the single packet shape; the build naturally splits into two phase children if the operator wants smaller landings: data model, migration and placeholder engine first, page and renders second (see `plan.md` section 4) |
| Risk | Medium: the page touches navigation and the placeholder engine touches every summary backend, but prompt-only output stays byte-identical and the engine is pure and unit tested |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:risks -->
## 12. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Skeleton instructions change summary quality or produce extra headings | Existing prompt-only templates must not change, and structured templates could be followed loosely | Byte-equality test for prompt-only; clear skeleton block with explicit "do not add headings" instruction; preview shows the exact instruction tail |
| Risk | The model fills model placeholders with the braces left in or invents headings | Messy notes output | Legend states not to output braces; test prompt wording; post-generation stripping of leftover placeholder tokens is deliberately not done in v1, noted in Q3 default, and output is judged on the fixture preview and manual run |
| Risk | Navigation duplication complaints from 065 | A second new destination after the Folders decision feels inconsistent | Templates have no existing sidebar row; keep one destination and let Settings open the same page; record the distinction in the spec |
| Risk | Old modal and new page diverge as two editors | Chat skill edits write through a different surface | Keep the old modal only for the Chat skill draft path, reuse the same controller methods including skeleton default nil; schedule cleanup separately |
| Risk | Database snapshot column missed on one meeting write path | Old meetings lose the skeleton on regenerate | Central migration test for insert, update, resume and import write paths, plus snapshot fallback test |
| Risk | Skill Meeting and Daily names collide with a new built-in | Duplicate names in pickers and confusion | Do not add Meeting or Daily built-ins this packet; only align vocabulary and snapshot |
| Risk | Live library conversion happens by accident while testing | Operator data changes | No build task touches `meeting-notes/`, `config.json` or Application Support; preview and tests use invented fixtures |
| Dependency | `MeetingSummaryClient.summaryInstructions` and every provider path | Engine must compose through one function | Add context defaults and pin integration tests for at least OpenAI-style, ChatGPT and local calls or the shared `summaryInstructions` helper |
| Dependency | `scripts/fork.sh` `TEST_FILTERS` | A new suite not listed never runs in the gate | Add the new suite names in the same commit as the tests |
| Dependency | `ScreenshotReferenceRenderTests` with `CFFIXED_USER_HOME` | Renders refuse the real home | Use the documented command with `MUESLI_SCREENSHOT_RENDER=1` and a synthetic home; extend `Fixture` config seeding only with invented templates |
| Dependency | Packet 074 path rename and 078 visible name | Paths and labels may differ before build | Re-read paths and screenshot index at build start; write current paths in any doc you touch |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 13. OPEN QUESTIONS

| ID | Question | Why it matters | Proposed default | Recorded answer (2026-12-17) |
|----|----------|----------------|------------------|-------------------------------|
| Q1 | Is the Templates page a sidebar destination under Library (Option A) or a Settings pane or sub-page (Option B)? | Decides navigation files, narrow layout and how meetings reach it | Option A: sidebar destination under Library, Settings keeps Default template and links to the page, and a shortcut key may be assigned later | Default taken under the overnight directive, 2026-12-17: Option A, sidebar destination under Library, Settings keeps Default template and links to the page. |
| Q2 | Is the placeholder syntax `{{name}}` with `{{{{` and `}}}}` escapes, recognised only in the skeleton, with names matching `[a-z][a-z0-9_]*`? | Every template, validator and import test depends on one grammar | Yes, exactly that grammar and escape rule, and the prompt text stays verbatim | Default taken under the overnight directive, 2026-12-17: `{{name}}` with `[a-z][a-z0-9_]*`, escapes `{{{{` and `}}}}`, skeleton only and the prompt verbatim. |
| Q3 | Which placeholders are registered for v1 and who fills each? | Too few limit layouts, too many expand the contract and the legend | The six named: app fills `{{title}}`, `{{date}}`, `{{attendees}}`, model fills `{{summary}}`, `{{action_items}}`, `{{decisions}}`, and no extra names without a registry change | Default taken under the overnight directive, 2026-12-17: the six named placeholders with the app and model split, and no extra names without a registry change. |
| Q4 | Must every template keep a prompt, or may a skeleton stand alone? | Decides Save validation and the instruction block shape | Name plus at least one of prompt or skeleton. Skeleton-only is allowed and omits the prompt block, and empty both is refused | Default taken under the overnight directive, 2026-12-17: name plus at least one of prompt or skeleton, skeleton-only allowed and empty both refused. |
| Q5 | Do edits save explicitly or automatically? | Autosave suits short fields but a skeleton edit benefits from Cancel and preview of the draft | Explicit Save and Cancel with dirty guard, preview renders the draft live, and Save writes config through the existing controller | Default taken under the overnight directive, 2026-12-17: explicit Save and Cancel with dirty guard and a live draft preview (revised by the UI review fixes, 2026-12-17: Save appears only when the draft is dirty and Cancel also stays on an untouched new draft). |
| Q6 | Are built-in and Auto templates reorderable or editable? | They are code-defined and shared across every install | No: read-only in Starters, fixed order, Duplicate creates an editable custom copy, and Set as default is allowed. Custom templates alone reorder via saved array order | Default taken under the overnight directive, 2026-12-17: starters and Auto read-only, Duplicate and Set as default allowed, and custom templates alone reorder. |
| Q7 | Do the five built-in starters receive skeletons in this packet? | Changes instruction text for built-in users, adding test updates | Yes for the five built-ins, each skeleton matching its existing headings. Auto stays prompt-only for byte-identical default behaviour, and no Meeting or Daily built-ins this packet | Default taken under the overnight directive, 2026-12-17: five built-in starter skeletons matching their headings and Auto prompt-only. |
| Q8 | What happens to existing prompt-only templates? | Operator has prompt-only templates in the live library | No bulk rewrite: skeleton nil, config and instructions unchanged, and the editor offers an opt-in "Add skeleton from headings" or starter skeleton that writes only on Save | Default taken under the overnight directive, 2026-12-17: no bulk rewrite, skeleton nil and an opt-in skeleton helper that writes only on Save. |
| Q9 | What does import do about conflicts and version differences? | Overwriting a tuned template without warning is costly, compatibility matters | Keep merge-by-name semantics and report counts and names in a page banner. Accept v1 array, config shape and v2. Refuse unknown higher versions. No per-template confirm dialog in v1 | Default taken under the overnight directive, 2026-12-17: merge by name with counts in a page banner, v1 array and config shape and v2 accepted, and newer versions refused. |
| Q10 | What does the preview use and how honest is it about model placeholders? | Preview must not call a provider or read the library | Two invented fixture meetings. App placeholders filled for real from fixture values. Model placeholders show labelled sample content and the exact instruction tail. No provider call | Default taken under the overnight directive, 2026-12-17: two invented fixtures, real app placeholder fill, labelled model sample content, the exact instruction tail and no provider call. |
| Q11 | Does the Templates page also replace the Chat skill editor sheet? | The modal is shared with `MeetingChatView` and custom templates appear as Chat skills | Not in this packet: the old sheet stays only for the Chat skill draft flow, the page owns template management, and unifying them is a later cleanup | Default taken under the overnight directive, 2026-12-17: the old sheet stays only for the Chat skill draft flow. |
| Q12 | Does the app changelog get a new release file or one line in the pending one? | Version scheme may move with 073 and 078 before this build lands | Add one line to whatever pending fork changelog file exists at build time, and create no release file only for this change unless the then-current scheme requires it | Default taken under the overnight directive, 2026-12-17: one section in the pending fork changelog file and no new release file. |
<!-- /ANCHOR:questions -->

---

<!-- ANCHOR:context -->
## 14. CONTEXT

This packet was written on 2026-12-16 from the repository tree only. It read app source, tests, design-system documentation, feature catalog, skill references and the two skill packets 018 and 019. It did not read `meeting-notes/`, `config.json`, `local-settings.json`, `~/Library/Application Support/Muesli` or `~/Library/Application Support/CleanShot`. The screenshot described by the operator was not available and is recorded only as a description. Every example template, fixture meeting and person in this packet is invented ("Fixture Follow-up", "Fixture Planning Session", "Fixture Customer Call", "Fixture Owner", "Fixture Reviewer"). No local screenshot or mockup exists in this packet folder.

Related documents outside this packet: `specs/system/010-app-fork-improvements/065-meetings-folders-navigation/spec.md` (navigation decision), `specs/system/010-app-fork-improvements/071-models-list-row-fields/` (packet shape), `specs/system/018-batch-resummarize-workflow/spec.md` and `specs/system/019-generic-template-names/spec.md` (skill template history), `muesli-app/design-system/README.md` and `muesli-app/assets/screenshots/screens/index.md` (visual rules and the current 38/40 sheet shots).
<!-- /ANCHOR:context -->
