---
title: "Implementation Summary"
description: "Skilled Transcriber meeting summaries now follow a deterministic canonical Meeting layout, the default template prompt matches it, and the post-meeting hook formats each new summary after the automatic full pass settles."
trigger_phrases:
  - "summary template format implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/017-summary-template-format"
    last_updated_at: "2026-12-15T17:10:00Z"
    last_updated_by: "opencode"
    recent_action: "Canonical renderer and template update complete"
    next_safe_action: "Confirm whether Daily and meeting-notes exports should adopt the same document wrapper"
    blockers: []
    key_files:
      - "scripts/render_summary.py"
      - "scripts/file_new_meeting.py"
      - "tests/test_render_summary.py"
      - "assets/config-snapshot/meeting-templates.json"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "017-summary-template-format"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 017-summary-template-format |
| **Completed** | 2026-12-15 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every meeting summary now follows the canonical Meeting layout. `scripts/render_summary.py` renders the body or the full reference document deterministically, and the default Meeting prompt matches the same section order.

### Skilled Transcriber canonical Meeting summary format

The renderer parses the existing `formattedNotes`, maps `Speaker N` and `Local speaker N` labels to names from `transcriber-cli speakers show ID`, groups action items by owner, turns bold discussion topics into `#### **Topic**` subheadings, groups quotes by speaker, and puts Sentiment & Tone first inside Meeting Feedback. The document scope adds the reference date title, meeting title, Date/Duration/Words/Template header and dividers. `--write` saves `notes-backup-ID-YYYY-MM-DD.md`, calls `transcriber-cli meetings update-notes`, reads the notes back and confirms the transcript is unchanged. `--wait-for ID` lets the post-meeting hook format a new summary after the automatic full pass settles. Existing notes were converted with `--all --write`.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `scripts/render_summary.py` | Created | Canonical renderer, guarded write and wait-for |
| `scripts/file_new_meeting.py` | Modified | Starts `render_summary.py --wait-for ID` detached after filing |
| `tests/test_render_summary.py`, `tests/test_collect_meetings.py` | Created | Synthetic renderer and section-parsing tests |
| `assets/config-snapshot/meeting-templates.json` | Modified | Updated Meeting prompt and snapshot date |
| `scripts/collect_meetings.py` | Modified | Reads both `## ` and `### ` headings and the canonical Discussion Points heading |
| `references/templates-and-vocabulary.md`, `references/system-map.md`, `references/improving-meetings.md`, `references/data-model.md`, `scripts/README.md`, `assets/config-snapshot/README.md` | Modified | Canonical layout, renderer docs and entries |
| `feature-catalog/`, `manual-testing-playbook/notes-and-templates/summary-format.md`, `manual-testing-playbook/manual-testing-playbook.md` | Created, Modified | Catalog entry and NOTE-003 scenario |
| `references/history-and-open-items.md`, `changelog/v1.1.5.0.md`, `changelog/README.md`, `SKILL.md` | Modified, Created | Timeline row, release notes and version 1.1.5.0 |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Skilled Transcriber was closed for the template edit, a dated `config.json` backup (`config-backup-2026-12-15-1757.json`) was taken, the Meeting prompt was replaced only in `custom_meeting_templates`, the file was parsed back and replaced, Skilled Transcriber was relaunched and `transcriber-cli skills get` showed the new prompt. The renderer was built and tested on synthetic fixtures, then applied to the live library with `--all --write` (174 meetings changed, 5 without summary headings skipped, 0 errors), with each original kept as `notes-backup-ID-2026-12-15.md`. A second `--all --dry-run` reported `0 changed, 0 errors`. The hook now starts the detached waiter after filing.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Clean canonical markdown rather than ClickUp export artifacts | ClickUp's export carries spacer headings, `*   ` bullets and mention links; the canonical body keeps the section order and dividers without them, and `--mentions` supplies ClickUp headers at publish time. |
| Body in `formatted_notes`, full document in the document scope | Skilled Transcriber app notes should not repeat the export header, while `--scope document` needs the date title, metadata header and dividers to match the reference markdown. |
| Decisions Made as `### Decisions Made` | The reference markdown nested it as an H4 inside Discussion Points, an accident of its page nesting; the canonical layout keeps it a top-level section. |
| Detached `--wait-for` instead of formatting inside the hook | The automatic full pass can re-transcribe and re-summarize after meeting completion; waiting for completed status and stable hashes prevents a race or skipped guard. |
| Plain discussion bullets stay bullets with a warning | Inventing `#### **Topic**` headings would fabricate structure; a warning keeps the missing source structure visible. |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| `python3 -m unittest discover -s tests` | PASS, 9 tests |
| `python3 -m py_compile scripts/render_summary.py scripts/file_new_meeting.py` | PASS |
| `python3 scripts/render_summary.py --all --dry-run` after backfill | PASS, `0 changed, 0 errors` |
| `python3 scripts/render_summary.py --wait-for <id> --settle-seconds 0 --dry-run` | PASS, `meeting <id>: unchanged` |
| `python3 -I scripts/collect_meetings.py --from 2026-12-15 --to 2026-12-15 --format json` | PASS, sections include Discussion Points and Action Items |
| `bash scripts/status.sh` | PASS, every line ok, `quick_check ok` |
| Live template prompt via `transcriber-cli skills get` | PASS, contains `### In Short` |
| `python3 -m json.tool assets/config-snapshot/meeting-templates.json` | PASS |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Meetings with no summary headings stay skipped** - five live meetings without any `##` summary headings were not rewritten; they keep their previous notes until a summary exists.
2. **Two meetings lack a Meeting Summary section** - the renderer omits missing sections with a warning rather than inventing one.
3. **`meeting-notes/` exports and Daily are unchanged** - those surfaces keep their existing format and sections; only stored Meeting summaries and the renderer document scope use the canonical layout.
<!-- /ANCHOR:limitations -->
