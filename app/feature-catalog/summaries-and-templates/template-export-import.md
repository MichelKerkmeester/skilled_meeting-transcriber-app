---
title: "Export and import templates"
description: "The Templates page exports custom meeting templates to a versioned JSON file and imports them back into the template list."
trigger_phrases:
  - "export and import templates"
  - "import meeting templates"
  - "export meeting templates"
  - "muesli templates json"
version: 1.0.0.0
---

# Export and import templates

## 1. OVERVIEW

The Templates page exports custom meeting templates to a versioned JSON file and imports them back into the template list.

In this fork, the export writes the version 2 format with an optional `skeleton` field, and the import reads v2, the legacy v1 array and the config shape. A user finds the Import and Export actions in the Templates page action menu, and the result appears in a page banner.

---

## 2. HOW IT WORKS

A user opens the Templates page and chooses "Export". The save panel suggests `muesli-templates.json` and allows JSON content. The app writes `{ "format": "muesli-templates", "version": 2, "templates": [...] }` where each entry holds `name`, `prompt`, `icon` and an optional `skeleton` key omitted when nil, and reports the number of exported templates in the page banner. Starters are not exported.

Choosing "Import" opens a panel that accepts a single JSON file. The decoder accepts the v2 object, a legacy bare array of `{name, prompt, icon}` entries and a muesli config file with a `custom_meeting_templates` array. A file with a version above 2 is refused with a message that names the newer version, without touching stored templates. The imported templates merge into the current list by trimmed, lowercased name, preserving existing ids and names. An existing template updates when its prompt, skeleton or icon differs. A new template gets a fresh ID. When templates change, the result banner names the counts of new, updated and skipped templates and lists the names whose prompt, skeleton or icon changed.

An entry with an empty name, an empty prompt and skeleton or a name repeated inside the same file is skipped. An entry whose skeleton fails placeholder validation is skipped and counted, and the banner names the first placeholder error while the rest of the file still imports. Legacy v1 entries carry no skeleton and cannot fail that check. When the file is not a template list, the app reports that it could not import the templates and leaves the list unchanged. A second import is refused while one is still running. If the merged list cannot be saved, the app reports that the templates stay active until Skilled Transcriber quits.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-core/custom-meeting-template-codec.swift` | Shared | line 90: encode writes the version 2 envelope without ids |
| `muesli-native/sources/muesli-core/custom-meeting-template-codec.swift` | Shared | line 56: decode reads v2, the legacy array and the config shape and refuses newer versions |
| `muesli-native/sources/muesli-core/custom-meeting-template-codec.swift` | Shared | line 105: merge compares prompt, skeleton and icon by trimmed lowercased name |
| `muesli-native/sources/muesli-native-app/meeting-template-file-operations.swift` | Handler | line 17: importTemplates runs the detached read, merge, config save and completion message |
| `muesli-native/sources/muesli-native-app/meeting-template-file-operations.swift` | Handler | line 69: exportTemplates writes the current template list to the chosen JSON file |
| `muesli-native/sources/muesli-native-app/meeting-templates-view.swift` | Handler | line 1881: importTemplates opens the page's import panel and exportTemplates opens its save panel |
| `muesli-native/sources/muesli-core/meeting-templates.swift` | Shared | line 9: CustomMeetingTemplate carries its name, prompt, icon and optional skeleton |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/custom-meeting-template-codec-tests.swift` | Automated test | Checks v2 round trip, legacy v1 array, config shape, newer-version refusal, skeleton merge, invalid-skeleton skip and no-change re-import |
| `muesli-native/tests/muesli-tests/meeting-template-file-operations-tests.swift` | Automated test | Checks export and import messages, invalid files, invalid skeleton skip and the single-import guard |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/template-export-import.md`
- Origin: fork-added (template-transfer-and-snapshot-fallback)

Related references:
- [templates-manager.md](templates-manager.md) - Manages custom meeting templates
- [meeting-templates.md](meeting-templates.md) - Meeting note templates
