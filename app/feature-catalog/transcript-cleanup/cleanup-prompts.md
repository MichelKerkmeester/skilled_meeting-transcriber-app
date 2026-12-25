---
title: "Cleanup prompts manager"
description: "Users write the cleanup instructions as named presets and choose which preset the cleanup model receives."
trigger_phrases:
  - "cleanup prompts manager"
  - "cleanup presets"
  - "manage cleanup presets"
  - "custom cleanup prompt"
version: 1.0.0.0
---

# Cleanup prompts manager

## 1. OVERVIEW

Users write the cleanup instructions as named presets and choose which preset the cleanup model receives.

The manager opens as a sheet from the "Manage presets…" button under the "Cleanup preset" row in the "Dictation cleanup" section of the "Dictation" settings pane.

---

## 2. HOW IT WORKS

### Presets and editor

The sheet is titled "Manage cleanup presets" and carries the line "Create reusable prompts for local and cloud dictation cleanup." It lists "Built-in presets" and "Custom presets" under gray sentence-case headings. `TranscriptCleanupPrompts.builtIns` holds "Default Cleanup", which carries `PostProcessorOption.defaultSystemPrompt`. The active preset is marked "Active". Each row clips its prompt to three lines, with blank lines dropped, and a longer prompt carries a "Show full prompt" button that expands it and a "Show less" button that folds it again.

A row offers "Use" only while its preset is inactive. An active built-in row offers only "Duplicate" and an inactive built-in row adds "Use". An active custom row offers only "Edit" and "Delete" and an inactive custom row adds "Use" to them. "Default Cleanup" is active by default, so a first open shows only "Duplicate" on its row. "New preset" opens an editor that takes the title of the sheet, with a "Name" field and a "Prompt" field. The "Create preset" and "Save changes" buttons rest until the draft can be saved. An empty name, a name that repeats another preset, an empty prompt or an edit that changes nothing keeps the button disabled. A taken name is named while it is typed: "Use a unique preset name." A field that had text and lost it asks for text under the field: "Enter a preset name." for the name and "Enter cleanup instructions for this preset." for the prompt. Duplicate seeds the editor with the source prompt and '<name> Copy'. If that name is taken, it tries '<name> Copy 2' through '<name> Copy 99', then falls back to '<name> Copy ' plus the first four characters of UUID().uuidString.

### What saving changes

`createTranscriptCleanupPrompt` appends the preset to `customTranscriptCleanupPrompts` through `updateConfig`, makes it the active preset (`activeTranscriptCleanupPromptId`) and writes its prompt to `postProcessorSystemPrompt`, which is the text the cleanup request carries. `updateTranscriptCleanupPrompt` stores the edited name and prompt, and also refreshes `postProcessorSystemPrompt` when the edited preset is active. `selectTranscriptCleanupPrompt` sets the active preset and writes its text to `postProcessorSystemPrompt`. `deleteTranscriptCleanupPrompt` removes the preset and, if it was active, falls back to `TranscriptCleanupPrompts.defaultID` with the default prompt. The delete alert states that existing dictations are not affected.

When the selected cleanup model uses trained instructions, the section shows a "Cleanup prompt" row with "Built in" instead of this manager.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/transcript-cleanup-prompts-manager-view.swift` | Handler | line 101: TranscriptCleanupPromptsManagerView draws the preset list, the editor and the delete alert |
| `native/sources/native-app/controller.swift` | Handler | line 4376: selectTranscriptCleanupPrompt stores the active preset and copies its text into the cleanup prompt |
| `native/sources/native-app/models.swift` | Shared | line 1677: TranscriptCleanupPrompts resolves a preset id to its name and prompt |
| `native/sources/native-app/settings-view.swift` | Handler | line 1686: cleanupPromptSettings shows the "Cleanup preset" row and opens the manager |
| `native/sources/native-app/settings-definitions.swift` | Shared | Declares the `cleanup_preset` setting over `TranscriptCleanupPrompts.presets(custom:)` |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Checks that a saved custom preset survives a config round trip and that a deleted preset resolves to the default |

---

## 4. SOURCE METADATA

- Group: Transcript cleanup
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `transcript-cleanup/cleanup-prompts.md`
- Origin: upstream

Related references:
- [transcript-cleanup.md](transcript-cleanup.md) - Sends the transcript through the selected preset
- [cleanup-source.md](cleanup-source.md) - Supplies the cleanup model releases this preset runs on
