---
title: "Batch resummarize"
description: "Re-summarize many or all existing Skilled Transcriber meetings from updated Meeting and Daily templates with target discovery, guarded apply, template metadata update and canonical render."
trigger_phrases:
  - "batch resummarize meetings"
  - "re-summarize all meetings"
  - "regenerate all summaries"
version: 1.0.0.0
---

# Batch resummarize (resummarize_meetings.py)

## 1. OVERVIEW

`sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` supports bulk re-summarization after template changes: target discovery and template mapping, content-blind batch generation, validation, per-meeting backups and `update-notes` apply, closed-app template metadata update, followed by canonical render and export.

---

## 2. HOW IT WORKS

- `--list [--exclude ID ...] [--print-ids]` counts live meetings with a non-empty transcript. Meetings in the top-level folder `Daily` or `Dailies`, or the folder named by `--daily-folder`, map to Daily with their children. All others map to Meeting. Without `--daily-folder`, it warns when neither `Daily` nor `Dailies` exists. A named `--daily-folder` that does not exist stops the run with an error. Empty transcripts are skipped.
- `--generate --out-dir DIR` builds Skilled Transcriber's exact summary instructions and user prompt from live templates, participant roster and speaker-named transcript; writes `generated/<id>.md` and `.json` without printing content. It supports `--engine claude-code` (configured backend parity) and an operator-approved `--engine opencode --model <provider/model#variant>`. Batch slices use `--batch-index` and `--batch-count` together, and one without the other stops the run. Existing outputs skip unless `--force`; meetings with written notes are refused.
- `--validate --out-dir DIR` checks the required headings and order for each mapped template, failure markers and minimum length.
- `--apply-notes --out-dir DIR [--dry-run]` backs up each current summary to `notes-backup-ID-<date>-pre-resummarize.md`, calls `transcriber-cli meetings update-notes`, reads back, and confirms `rawTranscript` is unchanged. It refuses a meeting that has written notes by now. It also refuses a summary or transcript changed since `--generate`. Missing or malformed source metadata stops the apply. If `notes-backup-ID-<date>-pre-resummarize.md` exists with different bytes, `backup_current_notes` tries `notes-backup-ID-<date>-pre-resummarize-2.md`, `notes-backup-ID-<date>-pre-resummarize-3.md` and higher numbered equivalents. Identical bytes reuse the first matching existing backup, and apply output prints `backup=<actual name>`.
- `--apply-templates` requires Skilled Transcriber closed for the live library, whatever spelling or link names it in `--db`, backs up the database as `transcriber-backup-<date>-before-template-update.db`, with a number for each further run that day, updates `selected_template_id/name/kind/prompt/skeleton`, `updated_at` and `sync_dirty` in one transaction, and runs `PRAGMA integrity_check`.
- `--ids` narrows every mode and stops the run at an id that is no live meeting with a transcript. `--exclude` always wins over it.
- The workflow then runs `render_summary.py --all --exclude <id> --write` for the canonical `***` layout, `export_notes.py --all` for the export tree, `status.sh` and the history line. See [`references/batch-resummarize.md`](../../references/batch-resummarize.md) for the full procedure, operator approvals and rollback.

---

## 3. SOURCE FILES

| File | Layer | Role |
|---|---|---|
| `sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` | Script | Target mapping, generation, validation, guarded apply and template metadata transaction |
| `sk-cli--skilled-transcriber/scripts/render_summary.py` | Script | Canonical Meeting/Daily renderer with `***` dividers and `--exclude` |
| `references/batch-resummarize.md` | Shared | Full workflow, approvals, backups, rollback |
| `sk-cli--skilled-transcriber/scripts/README.md` | Shared | Script inventory and validation command |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `tests/test_resummarize_meetings.py` | Unit | Target filtering, folder mapping, participant filter, layout validation, instruction building, and whole apply and template runs on an invented library |
| `manual-testing-playbook/notes-and-templates/batch-resummarize.md` | Manual playbook | NOTE-004 dry-run batch plan check |

---

## 4. SOURCE METADATA

- Group: Notes and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `notes-and-templates/batch-resummarize.md`

Related references:
- [batch-resummarize.md](../../references/batch-resummarize.md) - the full workflow, approvals and rollback
- [templates-and-vocabulary.md](../../references/templates-and-vocabulary.md) - the templates and canonical layout
- [scripts/README.md](../../scripts/README.md) - script inventory and exit codes
