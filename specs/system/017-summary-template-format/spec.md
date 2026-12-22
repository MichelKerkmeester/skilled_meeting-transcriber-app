---
title: "Feature Specification: Skilled Transcriber canonical Meeting summary format"
description: "Make the reference Meeting layout the default Skilled Transcriber meeting summary format with a deterministic renderer, an updated template prompt and a post-meeting wait."
trigger_phrases:
  - "summary template format"
  - "Skilled Transcriber canonical meeting summary format"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber canonical Meeting summary format

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-15 |
| **Branch** | `scaffold/017-summary-template-format` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Skilled Transcriber meeting summaries followed the template prompt loosely: heading levels, section order and owner or speaker grouping varied by meeting, and the Meeting prompt still used the old sections. A reference document in the operator's tool needed one exact canonical markdown layout for every meeting.

### Purpose
Every meeting summary follows the canonical Meeting layout through a deterministic renderer, the default prompt matches that layout, and the post-meeting hook formats each new summary after the automatic full pass settles.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 scripts/render_summary.py --all --dry-run (before the backfill)
dry run: 174 changed, 0 errors
$ python3 scripts/render_summary.py --all --dry-run (after the backfill)
dry run: 0 changed, 0 errors
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add `scripts/render_summary.py` to render a canonical notes body or full reference document, map speaker labels to names, group action items and quotes, convert bold discussion topics to subheadings, write through `update-notes` after a backup and verify the read-back.
- Update the Meeting prompt in `config.json` and `assets/config-snapshot/meeting-templates.json` with Skilled Transcriber closed and a dated backup.
- Start `render_summary.py --wait-for ID` detached from `scripts/file_new_meeting.py` after each meeting.
- Convert the live library's summaries with `--all --write` and a per-meeting notes backup.
- Add synthetic unit tests, a feature catalog entry, a playbook scenario, the references, the history line and the v1.1.5.0 changelog.

### Out of Scope
- Changing Daily's sections - the canonical layout targets the default Meeting template.
- Changing `meeting-notes/` export headers or the fork app - the renderer and Skilled Transcriber notes are the scope.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/render_summary.py` | Create | Canonical renderer, guarded write and wait-for |
| `scripts/file_new_meeting.py` | Modify | Starts the detached summary formatter |
| `assets/config-snapshot/meeting-templates.json` | Modify | Meeting prompt snapshot |
| `tests/test_render_summary.py`, `tests/test_collect_meetings.py` | Create | Synthetic unit tests |
| `scripts/collect_meetings.py` | Modify | Reads `## ` and `### ` sections and the canonical Discussion Points heading |
| `references/templates-and-vocabulary.md`, `references/system-map.md`, `references/improving-meetings.md`, `references/data-model.md`, `scripts/README.md`, `assets/config-snapshot/README.md` | Modify | Canonical layout and renderer docs |
| `feature-catalog/`, `manual-testing-playbook/`, `references/history-and-open-items.md`, `changelog/`, `SKILL.md` | Create, Modify | Catalog, NOTE-003, history, v1.1.5.0 and version |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | The renderer emits the canonical section order and structure | `tests/test_render_summary.py` exits 0 and the body headings are Meeting Summary, In Short, Action Items, Discussion Points, Decisions Made, Notable Quotes and Meeting Feedback with `* * *` dividers |
| REQ-002 | The renderer is idempotent and writes safely | `--all --dry-run` reports 0 changed after backfill; `--write` saves `notes-backup-ID-YYYY-MM-DD.md`, reads back and confirms the transcript is unchanged |
| REQ-003 | The Meeting prompt and snapshot match the canonical layout | `transcriber-cli skills get` shows the new sections, the snapshot matches, and `status.sh` exits 0 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | The post-meeting hook starts the formatter after the meeting settles | `file_new_meeting.py` compiles and starts `render_summary.py --wait-for ID`; `--wait-for` reports unchanged for a canonical meeting |
| REQ-005 | The skill docs, catalog, playbook and history record the change | NOTE-003 and the summary-renderer catalog entry resolve, the history has a 2026-12-15 line, and the changelog shape check passes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 tests/test_render_summary.py` passes all tests.
- **SC-002**: `python3 scripts/render_summary.py --all --dry-run` reports `0 changed, 0 errors` after backfill and `bash scripts/status.sh` exits 0.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `transcriber-cli meetings get` and `speakers show` | Med | The renderer accepts `--input` and `--speakers-json` saved envelopes for offline tests |
| Risk | The automatic full pass could rewrite a meeting after formatting | Med | The hook's `--wait-for` waiter waits for status completed and 30 seconds of stable transcript and notes hashes |
| Risk | Plain discussion bullets have no topic headings | Low | The renderer keeps bullets under Discussion Points with a warning instead of inventing headings |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None blocking. The operator can decide later whether Daily and `meeting-notes/` exports should adopt the same document wrapper.
<!-- /ANCHOR:questions -->
