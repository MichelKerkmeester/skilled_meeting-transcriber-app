---
title: "Feature Specification: Skilled Transcriber library optimize and export"
description: "The meetings recorded in the app get a cleaner transcript, every summary is checked against its transcript, and every meeting's notes are exported into a folder tree that mirrors Skilled Transcriber, with new exports filed on their own."
trigger_phrases:
  - "library optimize and export"
  - "Skilled Transcriber export tree"
  - "Skilled Transcriber summary review all meetings"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber library optimize and export

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-03 |
| **Branch** | none (private folder, local git with no commits) |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
On 2026-12-02 the operator asked to analyze the library's meetings, optimize their transcriptions and summaries, and export every meeting, with the exports in a folder structure that mimics Skilled Transcriber. The meetings recorded in the app carry transcripts in which call audio heard through the laptop appears twice, and many summaries hedge on who said what or carry misheard names. Skilled Transcriber exported only the newest meetings, flat in one folder, and never re-exports after notes change.

### Purpose
Every meeting with notes has a reviewed summary and an export in the folder that matches its Skilled Transcriber folder, and new meetings keep landing in the right place without a session.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ bash scripts/status.sh            (2026-12-03, before any change)
ok    database: 147 meetings, 3 unfiled, quick_check ok
ok    recordings: 143 meetings with audio, none missing
ok    export: on, notes to meeting-notes/
$ ls meeting-notes | wc -l
7
$ sqlite3 -readonly transcriber.db "select count(*) from meetings where deleted_at is null and formatted_notes like '%## %'"
142
```
The 19 meetings recorded in the app since 2026-11-30 split into 5 without usable audio and 14 with audio. Six of the 14 already used `parakeet-v3`; eight still had the older `parakeet-unified` transcript.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Re-transcribe the 14 meetings recorded in the app that have audio, with `parakeet-v3`, after backing up the database, each summary and each transcript.
- Review every meeting summary against its transcript through cli-codex, apply each checked result with `update-notes`, and read it back.
- Add `scripts/export_notes.py` and write all 142 exports into a tree that mirrors Skilled Transcriber's folders.
- Extend `scripts/file_new_meeting.py` to start the export move after filing.
- Update the references, the user guide, the catalog, the playbook and the history to match.

### Out of Scope
- Imported meetings' transcripts - settled 2026-11-28: they are never re-transcribed.
- The five meetings with no usable audio - nothing to transcribe or export.
- Creating or renaming folders - the operator's, in the app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/export_notes.py` | Create | The export tree: format, paths, write, sweep, wait |
| `assets/export-footer.txt` | Create | Skilled Transcriber's export footer, byte for byte |
| `scripts/file_new_meeting.py` | Modify | Starts the export move after filing |
| `references/filing.md`, `system-map.md`, `improving-meetings.md`, `cli-capabilities.md`, `history-and-open-items.md` | Modify | Current folder names, export tree, re-transcribe route, decisions |
| `SKILL.md`, `AGENTS.md`, `USER-GUIDE.md`, `README.md`, `changelog/` | Modify | Script list, hook boundary, guide, counts, v1.1.3.0 |
| `feature-catalog/`, `manual-testing-playbook/` | Modify | One entry and one scenario for the export tree |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | No transcript or summary is lost | A backup of the database, each summary and each re-transcribed transcript exists before its change |
| REQ-002 | A summary changes only where its transcript proves it | Every applied change quotes a transcript line found by substring search; headings are unchanged; the read-back matches and the transcript hash is unchanged |
| REQ-003 | Every meeting with notes has one export in its mirrored folder | `export_notes.py --all` reports 0 left in place, and a rerun reports 0 changes |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | New exports move into their folder without a session | FIL-003 on a copy shows the hook starting the export move, and the live folder untouched |
| REQ-005 | The export matches Skilled Transcriber's own byte for byte | `cmp` of a rewritten export against Skilled Transcriber's export prints nothing |
| REQ-006 | The record matches the new state | `status.sh` passes; history, filing rules and system map name the current folders |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: All 14 re-transcriptions end with `meeting_status = completed`, and their last line falls at the end of the original's speech.
- **SC-002**: Every reviewed summary is applied, unchanged or refused with a reason. Every refusal is resolved or reported.
- **SC-003**: `find meeting-notes -name '*-notes.md' | wc -l` prints 142, and no export is left at the top level for a filed meeting.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Code Mode with the `peekaboo` manual, for the app's Re-transcribe menu | Without it the operator clicks 14 times | Node 24 beside 26 and the manual, on the operator's yes; System Events confirms the dialog |
| Risk | A reviewer swaps a name the transcript does not prove | High | The checker refuses a change without an exact transcript line; spot checks by the session |
| Risk | Meeting content leaves the Mac | Med | The operator's one-task exception; inputs carry no email addresses; no web access for the reviewer |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None. The operator's answers are in `decision-record.md`.
<!-- /ANCHOR:questions -->
