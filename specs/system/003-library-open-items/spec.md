---
title: "Feature Specification: Skilled Transcriber library open items"
description: "Five of the operator's open items waited on answers that came on 2026-12-01. This packet carries them out in the library: one meeting's folder, a colleague's vocabulary entry, a post-meeting filing hook, notes auto-export and a model comparison."
trigger_phrases:
  - "library open items"
  - "Skilled Transcriber post-meeting filing hook"
  - "Skilled Transcriber notes auto-export"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber library open items

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-01 |
| **Branch** | none (private folder, local git with no commits) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`references/history-and-open-items.md` listed six open items for the operator, and new meetings sat unfiled until someone asked. On 2026-12-01 the operator answered: one meeting goes to Roadmap Planning, a misheard name belongs to a named colleague, build the filing hook, export notes to a local folder inside this one, rename the daily parent to `Daily`, and compare models on three clips before choosing one.

### Purpose
The library reflects every answer, new meetings file themselves where a rule clearly decides, and the model choice rests on measured clips.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ bash scripts/status.sh   (before)
ok    database: 140 meetings, 7 unfiled, quick_check ok
        Random (20)
ok    vocabulary: 34 custom words
ok    privacy: Time Turner, iCloud sync and the post-meeting hook are off

config.json, named keys only:
meeting_hook_enabled = False
meeting_hook_path =
auto_export_markdown_enabled = False
auto_export_markdown_folder_path =
meeting_transcription_model = FluidInference/parakeet-unified-en-0.6b-coreml
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Move the decided meeting to `Roadmap Planning` with the guarded move.
- Add the custom word for the misheard colleague's name and refresh the vocabulary snapshot.
- Write `scripts/file_new_meeting.py`, test it on a copy and on one live meeting, and turn the hook on.
- Turn on Markdown auto-export of notes to `meeting-notes/`, kept out of git.
- Compare three models on three clips from three meetings and record the result, then `whisper-large-turbo` on the same clips.
- File the six meetings left unfiled before the hook, on the operator's later yes.
- Switch the meeting model to `parakeet-v3` with Skilled Transcriber closed, on the operator's choice after the comparison.

### Out of Scope
- Renaming one daily and deleting another. Both are app steps that stay the operator's.
- `~/MEGA/.megaignore`. It already excludes this folder, and the operator kept it as is.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/file_new_meeting.py` | Create | The post-meeting filing hook |
| `scripts/status.sh` | Modify | Passes the hook and export only at their approved paths |
| `references/filing.md`, `history-and-open-items.md`, `templates-and-vocabulary.md`, `improving-meetings.md`, `system-map.md`, `data-model.md` | Modify | Hook section, settled items, the new custom word, model results |
| `AGENTS.md`, `SKILL.md`, `README.md`, `USER-GUIDE.md`, `.gitignore` | Modify | Boundaries, file map, guide, ignore rule |
| `feature-catalog/`, `manual-testing-playbook/`, `changelog/v1.1.2.0.md` | Create and modify | Hook entry, scenario FIL-003, release bullets |
| `assets/config-snapshot/custom-words.json`, `leaf-manifest.json`, `leaf-aliases.json`, `graph-metadata.json` | Modify | Snapshot and generated metadata |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The hook files only unfiled meetings, by the rules of `filing.md` §2, and never applies rule 11 | Replayed over every meeting on a copy, no filed decision differs from the operator's folder |
| REQ-002 | Every library change has a dated backup and a read-back | Backup paths printed, the CLI shows the decided meeting in Roadmap Planning, config holds the new values after relaunch |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-003 | `status.sh` fails when the hook or export points anywhere else | A fake config with another hook and export path prints two `FAIL` lines and exits 1 |
| REQ-004 | Three clips from three meetings, three models each, recorded in `improving-meetings.md` | The reference names the excerpts per clip |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `bash scripts/status.sh` exits 0 with `hook: on` and `export: on`.
- **SC-002**: A live run of the hook files a new daily into `D. Growth` with Skilled Transcriber open, and the journal records it.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Skilled Transcriber's hook contract: JSON on stdin, file run directly, 30 s timeout | A changed event stops filing | The script checks `schemaVersion` and exits 2, which Skilled Transcriber logs |
| Risk | The hook writes while the app runs | Med | Skilled Transcriber's source writes `folder_id` only through a one-column update, so nothing overwrites it. The hook writes only when the folder is empty and journals every decision |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None. The folder rename stays the operator's open item 2.
<!-- /ANCHOR:questions -->

---
