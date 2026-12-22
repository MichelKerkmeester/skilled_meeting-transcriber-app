---
title: "Implementation Plan: Phase 4: template-transfer-snapshot-fallback"
description: "Copy the dictionary's portable round trip for templates: a codec in `TranscriberCore`, a controller extension in its own file and two buttons in the templates manager."
trigger_phrases:
  - "template transfer snapshot fallback plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 4: template-transfer-snapshot-fallback

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, bash for `scripts/fork.sh` |
| **Framework** | SwiftUI and AppKit file panels in the view, Foundation `JSONEncoder` in the codec |
| **Storage** | The existing `custom_meeting_templates` array in the app config, plus a JSON file the user picks |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with `swift test --filter 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` |

### Overview
Copy the dictionary's portable round trip for templates: a codec in `TranscriberCore`, a controller extension in its own file and two buttons in the templates manager. Change four lines of `snapshot(for:)` so a stored prompt is used when only the name is missing. Prove both with unit tests and one export and import in the installed app.

### Patch
- **File**: `transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch`
- **Size estimate**: M, about 150 source lines and 110 test lines in 2 changed and 2 new source files
- **Applies after**: every patch with a lower number. It is saved in the authoring clone on top of them.
- **Patch 0001**: Not applicable. The import and export functions live in a new extension file, so `TranscriberController.swift` has no hunk. `Models.swift` is read at line 2386 and not changed.

### Unknowns
- Where the result message is held. The plan keeps it in the view's own state. If the controller extension needs observable state, decide then and still leave `AppState.swift` alone.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 5, so every earlier patch is saved
- [ ] The anchor checks in `tasks.md` Phase 1 print the lines this plan quotes
- [ ] `git status --short -- transcriber-app scripts/fork.sh` shows only changes that earlier phases of this packet made

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` exits 0 and its last lines say `passed`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Portable codec copy

### Key Components
- **`CustomMeetingTemplateCodec`**: Encode, decode and merge. Without it templates have no file format.
- **`TranscriberController.importTemplates` and `exportTemplates`**: Run the disk work off the main actor and update the config. A new file keeps `TranscriberController.swift` out of the patch.
- **`MeetingTemplatesManagerView`**: Gains the two buttons and the message.
- **`MeetingTemplates.snapshot(for:)`**: Keeps a stored prompt when the name is missing.

### Data Flow
Export reads the config's custom templates, the codec encodes them and the file is written atomically. Import reads the file, the codec decodes and merges into the current config and the view shows the counts. Re-summarize asks `snapshot(for:)`, which now prefers a stored prompt.
### Design Contract

Added by the final review of 2026-12-05, so the implementation needs no guesswork. The names and the wording below are binding.

- **Access level.** `CustomMeetingTemplate` is a `package` type (`MeetingTemplates.swift:3`), so the codec is `package enum CustomMeetingTemplateCodec` with `package` members. A `public` member would not compile.
- **File shapes.** The portable shape is a JSON array of objects with `name`, `prompt` and `icon`. The config shape is an object whose key `custom_meeting_templates` holds such an array. Both are read through one private `Decodable` struct with `name`, `prompt` and an optional `icon`, so an `id` in the file is ignored.
- **`decode`.** `package static func decode(_ data: Data) throws -> [CustomMeetingTemplate]`. It tries the array and then the config object. When both fail it throws `Error.invalidFormat` with the text `The file is not a valid Skilled Transcriber template list.` Every decoded template gets a fresh id from the initializer.
- **`encode`.** `package static func encode(_ templates: [CustomMeetingTemplate]) throws -> Data`. Pretty printed, sorted keys, a trailing newline and no `id`, as `CustomWordDictionaryCodec.encode` does.
- **`merge`.** `package static func merge(_ imported: [CustomMeetingTemplate], into existing: [CustomMeetingTemplate]) -> MergeResult`, where `MergeResult` holds `templates`, `addedCount`, `updatedCount` and `skippedCount`. The key is the name, trimmed and lowercased. An entry with an empty name or prompt after trimming is skipped. A known key with the same prompt and icon is skipped. A known key with another prompt or icon keeps its id and name and takes the new prompt and icon. An unknown key is appended.
- **Controller.** `MeetingTemplateFileOperations.swift` extends `TranscriberController`, shaped like `importDictionary` and `exportDictionary` in `DictionaryFileOperations.swift`. The message goes to `completion: @escaping @MainActor (String) -> Void` and no `appState` property is added, which keeps `AppState.swift` out of the patch. The import calls `updateConfig { $0.customMeetingTemplates = result.templates }` once.
- **Messages.** Import: `Imported <a> new, updated <u>, skipped <s> templates.` With nothing added or updated: `The selected file did not contain any templates.` for an empty file and `All templates were already present.` otherwise. Export: `Exported <n> templates.` Failures: `Could not import the templates. <error>` and `Could not export the templates. <error>`.
- **Snapshot.** In `snapshot(for:)`, after the branch that needs id, name and prompt, add: when `storedID` and `storedPrompt` are not empty, return `MeetingTemplateSnapshot(id: storedID, name: resolveExactSnapshot(id: storedID, customTemplates: customTemplates)?.name ?? "Saved template", kind: meeting.selectedTemplateKind ?? .auto, prompt: storedPrompt)`.
- **Tests.** The codec tests live in a new suite `CustomMeetingTemplateCodecTests`. The controller tests build their controller as `DictionaryFileOperationsTests.swift:12-19` does, with a temp folder, and wait for the returned task. `storedPromptSurvivesMissingName` builds a meeting with a stored id and prompt and an empty name and expects the stored prompt and the name `Saved template`.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `CustomMeetingTemplate` coding | Producer of the config format | unchanged | `AppConfigTests` in the gate |
| `MeetingTemplates.snapshot(for:)` | Producer of the re-summarize template | update | Test `storedPromptSurvivesMissingName` |
| `skillCatalog` in `HistoryCommand.swift:96-107` | Consumer of `custom_meeting_templates` | unchanged | The config format does not change |
| `assets/config-snapshot/` | The system's record of templates | unchanged | No template text changes in this phase |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup rebuilds the authoring clone and re-reads `MeetingTemplates.swift:368-389` and the dictionary codec. Implementation adds `CustomMeetingTemplateCodec.swift` and `MeetingTemplateFileOperations.swift`, edits `MeetingTemplatesManagerView.swift` and `MeetingTemplates.swift` and saves patch 0006. Verification runs the three template suites and `bash scripts/fork.sh build`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The one command is `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'`. It must exit 0 and end with a `passed` line. `gate` is defined in the `tasks.md` notation block and runs the same sync and `swift test` call as `run_tests` in `scripts/fork.sh`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Codec round trip, config shape, merge counts and bad input in `CustomMeetingTemplateCodecTests`. Snapshot rule in `MeetingTemplatesDefaultFallbackTests` | Swift Testing |
| Integration | Controller import and export messages in `MeetingTemplateFileOperationsTests` | Swift Testing |
| Manual | Export, delete and import one template after install point B | Skilled Transcriber |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Swift toolchain and `swift test` | External | Green | No test can run and the phase stops |
| Network access to `github.com/the upstream project` for the authoring clone | External | Green | The patch cannot be saved with upstream blob ids |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user-visible check waits |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: An import changes or removes a template it should not, or a re-summarize uses a different template than before for a meeting with a complete stored snapshot.
- **Procedure**: Run `git apply --directory=transcriber-app --reverse transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch`, delete that patch file, remove this phase's entries from the test filter list in `scripts/fork.sh` and its row in `transcriber-app/fork/README.md`. Then run `bash scripts/fork.sh build`. If the patch was already installed, the operator quits Skilled Transcriber and the session runs the undo line that `fork.sh install` printed, which restores the dated app backup from `~/Library/Application Support/transcriber-fork/backups/` and the dated config backup. A fresh `bash scripts/fork.sh install` of the rebuilt app is the other route. No later phase touches these files.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 003 for patch order | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 005 |
<!-- /ANCHOR:phase-deps -->

---
