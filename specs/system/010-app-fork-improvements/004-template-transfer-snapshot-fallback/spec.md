---
title: "Feature Specification: Phase 4: template-transfer-snapshot-fallback"
description: "Custom meeting templates cannot leave the Mac they were written on, and a meeting whose stored template lacks a name loses its stored prompt on re-summarize."
trigger_phrases:
  - "template transfer snapshot fallback"
  - "phase 4 template transfer snapshot fallback"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 4: template-transfer-snapshot-fallback

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recA lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-05 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 4 of 10 |
| **Predecessor** | 003-global-search-terms-cli-search |
| **Successor** | 005-chime-detection-calendar-window |
| **Handoff Criteria** | `transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch` is saved and applied to the tree, the gate filter `CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests` passes and `bash scripts/fork.sh build` ends with its `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 4** of the Skilled Transcriber app fork improvements specification. It covers research items 7 and 8 and ships as one fork patch.

**Scope Boundary**: The template model in `TranscriberCore`, the templates manager view and two new files that mirror the dictionary codec and the dictionary file operations. `AppState.swift` and `TranscriberController.swift` stay untouched.

**Dependencies**:
- Phase 003 only for patch order
- The dictionary codec and file operations as the model to copy: `CustomWordDictionary.swift:34-122` and `DictionaryFileOperations.swift:9-59`

**Deliverables**:
- Patch file `transcriber-app/fork/patches/0006-template-transfer-and-snapshot-fallback.patch`, saved with `git diff --full-index` on top of every earlier patch
- Test filter `CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests` added to the gate in `scripts/fork.sh`
- Patch row in `transcriber-app/fork/README.md` section 2

**Patch decision for files shared with patch 0001**: Not applicable. The import and export functions live in a new extension file, so `TranscriberController.swift` has no hunk. `Models.swift` is read at line 2386 and not changed.

**Upstream overlap**: None of #638, #642, #644, #648, #611, #413 or #526. The research names #790, template sync, as the larger open upstream item this complements.

**Repin conflict risk**: Low. `MeetingTemplates.swift` and `MeetingTemplatesManagerView.swift` are absent from the file lists of #642, #644 and #648 as read on 2026-12-05. The two new files cannot conflict unless upstream adds files of the same name.

**User-visible check after install**: Open the templates manager and choose Export: a JSON file is written. Delete one custom template and choose Import with that file: the message reads `Imported 1 new` and the template is back.

**Worth patching**: Yes for export and import. The snapshot change is small and only matters for older meetings whose stored snapshot is incomplete.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
A custom template lives only in the app config of one Mac (`Models.swift:2386`). `CustomMeetingTemplate` is already a plain `Codable` value (`MeetingTemplates.swift:3-45`), yet the templates manager has no way to write it to a file or read it back (`MeetingTemplatesManagerView.swift:63-80`). On re-summarize, `MeetingTemplates.snapshot(for:)` uses the stored prompt only when the id, the name and the prompt are all present (`MeetingTemplates.swift:376`). A meeting with a stored prompt and no stored name drops that prompt and resolves the id again.

### Purpose
Custom templates can be exported to a JSON file and imported from one, and a stored template prompt is used whenever it exists.

### Research Claims Checked
- Item 7, confirmed. `CustomMeetingTemplate` at `MeetingTemplates.swift:3-45` encodes `id`, `name`, `prompt` and `icon`. `rg -c 'importTemplates|exportTemplates' Sources` finds nothing.
- Item 8, PARTLY CONFIRMED. The research says a partial snapshot re-summarizes with the current default. That holds only when the stored id is empty or `auto` (`MeetingTemplates.swift:321-325`). A stored id of a deleted template resolves to Auto, not to the default (`MeetingTemplates.swift:338-339`). The real loss is narrower: a stored prompt is ignored when the stored name is empty (line 376).
- `MeetingTemplatesDefaultFallbackTests.swift` exists, so the default fallback for a meeting without a stored id is tested upstream behavior. This phase keeps it.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n 376p transcriber-app/native/TranscriberNative/Sources/TranscriberCore/MeetingTemplates.swift
        if !storedID.isEmpty, !storedName.isEmpty, !storedPrompt.isEmpty {
$ grep -rc 'exportTemplates\|importTemplates' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplatesManagerView.swift
transcriber-app/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplatesManagerView.swift:0
$ ls transcriber-app/native/TranscriberNative/Sources/TranscriberCore | grep -c TemplateCodec
0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add a codec that encodes custom templates as a portable JSON array without ids and decodes that array or an app `config.json` holding `custom_meeting_templates`
- Merge imported templates by normalized name: add new ones with fresh ids, update changed ones in place, skip identical ones
- Add Import and Export buttons to the templates manager and show the result message
- Use a stored prompt on re-summarize when the stored name is missing

### Out of Scope
- Template sync across devices - upstream #790 owns it
- Export of built-in templates - they ship with the app and cannot be edited
- A change to the default fallback for meetings without a stored id - it is tested upstream behavior
- New state in `AppState.swift` - upstream PR #648 changes that file and the view can hold the message itself

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Line ranges are those of the pinned tree at `v0.8.6` with patches 0001 and 0002 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `$S/TranscriberCore/CustomMeetingTemplateCodec.swift` | Create | Codec with `decode`, `encode` and `merge`, shaped like `CustomWordDictionaryCodec` |
| `$S/TranscriberApp/MeetingTemplateFileOperations.swift` | Create | `TranscriberController` extension with `importTemplates(from:)` and `exportTemplates(to:)` |
| `$S/TranscriberApp/MeetingTemplatesManagerView.swift` | Modify | Lines 63-80, two buttons, two file panels and a message alert |
| `$S/TranscriberCore/MeetingTemplates.swift` | Modify | Lines 368-389, keep a stored prompt when the name is missing |
| `$T/CustomMeetingTemplateCodecTests.swift` | Create | Round trip, config shape, merge counts and bad input |
| `$T/MeetingTemplateFileOperationsTests.swift` | Create | Import and export messages through the controller |
| `$T/MeetingTemplatesDefaultFallbackTests.swift` | Modify | Test for a stored prompt without a name |
| `scripts/fork.sh` | Modify | Three suites added to the test filter list |
| `transcriber-app/fork/README.md` | Modify | Patch row and patch count |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | An export writes a JSON array of objects with `name`, `prompt` and `icon`, sorted keys, pretty printed, with a trailing newline and no `id`. |
| REQ-002 | An import decodes the portable array or a `config.json` object with `custom_meeting_templates`, and a decode of an encode returns the same names, prompts and icons. |
| REQ-003 | A merge adds a template whose normalized name is new with a fresh id, updates the prompt and icon of an existing name while keeping its id, and skips an identical one. An entry with an empty name or prompt is skipped. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | The templates manager shows Import and Export buttons when no template is being edited, and a message with the counts after each operation. |
| REQ-005 | `MeetingTemplates.snapshot(for:)` returns the stored prompt when the stored id and prompt are present and the stored name is empty. The name falls back to the resolved template's name, or to `Saved template` when the id no longer resolves. |
| REQ-006 | A meeting without a stored id still resolves the configured default template. The existing tests in `MeetingTemplatesDefaultFallbackTests.swift` pass unchanged. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `gate 'CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingTemplatesDefaultFallbackTests'` exits 0 and ends with a `passed` line.
- **SC-002**: After install point B an exported template file restores a deleted template through Import.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `CustomMeetingTemplate` has `package` access | A codec outside the package could not see it | Both new files sit in targets of the same Swift package, like the dictionary codec |
| Risk | An import overwrites a template the operator edited after the export | Med | The merge updates by name and the message states the updated count. `assets/config-snapshot/` holds the system's own record of templates |
| Risk | A template file holds a long prompt someone else wrote | Low | Import only stores text. A prompt is used when the operator selects that template |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: N/A: one small JSON file per user action.

### Security
- **NFR-S01**: The export holds template names and prompts only. It holds no meeting content, no key and no id.

### Reliability
- **NFR-R01**: A failed import changes no stored template.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: No custom templates: Export writes an empty array and the message says 0 templates were exported.
- Maximum input: A file with 500 templates imports in one config update.
- Failure path: A file that is not a template array reports the codec's error and stores nothing.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 13/25 | 2 new source files, 2 changed, 2 new test files, about 260 lines |
| Risk | 5/25 | UI change in one view, no shared contract |
| Research | 5/20 | One claim narrowed by reading the resolver |
| **Total** | **23/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Should an import update an existing template of the same name, or keep both? The plan updates, as the dictionary import does.
- Answered on 2026-12-05: the snapshot half stays, as the final review recommended. It is five lines with a test.
<!-- /ANCHOR:questions -->

---
