---
title: "Skilled Transcriber Batch Resummarize"
description: "Re-summarize many existing meetings from the operator's current Meeting and Daily templates with target discovery, backups, validation, template metadata updates, canonical rendering and export."
trigger_phrases:
  - "batch resummarize meetings"
  - "re-summarize all meetings"
  - "regenerate all summaries"
  - "updated templates resummarize"
importance_tier: important
contextType: implementation
version: 1.0.0.0
---

# Batch Resummarize

Re-summarize many existing Skilled Transcriber meetings after the operator changes the Meeting or Daily templates. This is the bulk path; single-meeting review stays in [`improving-meetings.md`](./improving-meetings.md) §6.

---

## 1. OVERVIEW

### Purpose

Regenerates selected meeting summaries from their saved transcripts using the current live templates, saves every old summary first, validates outputs, updates template metadata with Skilled Transcriber closed, renders the canonical layout, and refreshes the notes exports.

### When to Use

- "Re-summarize all meetings", "regenerate every summary after the template update", "rebuild summaries with the new Meeting/Daily templates".
- After a template prompt or section-order change that should apply to existing meetings, not only new recordings.
- Not for a single meeting's summary review, speaker labels, transcript re-transcription or filing.

### Core Principle

Replace a summary only on the operator's yes, save the prior summary first, validate every output against its mapped template, and leave excluded meetings and transcripts untouched.

### Boundaries

- **In scope**: bulk regeneration of existing meeting summaries from the live Meeting and Daily templates, including target discovery, validation, backups, guarded apply, template metadata update, canonical rendering and export refresh.
- **Out of scope**: single-meeting summary review or speaker naming ([`improving-meetings.md`](./improving-meetings.md)), folder moves ([`filing.md`](./filing.md)), folder creation in the app, and transcript edits or re-transcription ([`data-model.md`](./data-model.md)).

### Key Sources

- [`templates-and-vocabulary.md`](./templates-and-vocabulary.md) - the template sections, canonical layout and config snapshot rules.
- [`improving-meetings.md`](./improving-meetings.md) - the save and rollback baseline for meeting notes.
- [`history-and-open-items.md`](./history-and-open-items.md) - the dated record and settled decisions to read before a batch.

### Required Operator Decisions

Ask before starting and record the answers:

- **Which meetings:** Which IDs to exclude, and whether to skip meetings with no transcript (the script always skips empty transcripts and any ID passed to `--exclude`).
- **Template mapping:** The top-level folder `Daily` or `Dailies` and everything under it uses **Daily**; every other meeting uses **Meeting**. When the stand-up folder has another name, pass it with `--daily-folder NAME` on every mode. Confirm if a folder or specific meeting is an exception.
- **Summary backend:** Skilled Transcriber's configured `claude_code` backend is the default in the app and in `--engine claude-code`. If it is unavailable (for example a weekly limit), any other engine/provider is an outside-service change for this task and needs the operator's explicit yes and the chosen model string. Never print meeting content in a subagent prompt or status output.

Confirm the operator's yes for replacing summaries. Written notes (`manual_notes`) are preserved by Skilled Transcriber's app regeneration; this batch script refuses meetings that have written notes and asks for the app path or explicit handling. Complete sections 2 through 5 in order, checking each named validation checkpoint before moving on.

---

## 2. PREFLIGHT

1. Run `bash sk-cli--skilled-transcriber/scripts/status.sh`. Stop on any `FAIL` line or missing recordings.
2. Read `references/templates-and-vocabulary.md` §3 and check the live prompts with `transcriber-cli skills get template-7B1E6A52-3C4D-4E8F-9A10-BA57E2000001` and `...0002`. Fix obvious typos with Skilled Transcriber closed after a dated `config.json` backup, and sync `assets/config-snapshot/meeting-templates.json` with `snapshot_date`.
3. Quit Skilled Transcriber, confirm `pgrep -f 'Skilled Transcriber.app/Contents/MacOS'` prints nothing, and take a database backup: `sqlite3 "$HOME/Library/Application Support/Skilled Transcriber/transcriber.db" ".backup '$HOME/Library/Application Support/Skilled Transcriber/transcriber-backup-<date>-before-resummarize.db'"`. Relaunch Skilled Transcriber for the notes phase; close it again only for the metadata transaction.
4. Inspect targets and split:
   ```bash
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --list --exclude <excluded-id>
   ```
   Expect `target_count`, `daily`, `meeting`. Stop at the warning that no stand-up folder was found, or at a `daily` count that does not fit the folder tree. The script counts live meetings with a non-empty transcript; empty transcripts are skipped. Use `--print-ids` for the ID list without meeting content.
5. Read [`improving-meetings.md`](./improving-meetings.md) §2 for save/rollback rules and [`history-and-open-items.md`](./history-and-open-items.md) before changing anything.

**Validation**: `preflight_clean` - `status.sh` exits 0 with no `FAIL` line, the target count and template split match the operator's scope, and the dated database backup exists.

---

## 3. GENERATE

Use a private scratch folder outside the tracked skill tree, for example `specs/personal/<packet>/scratch/resummarize/`, so generated summaries and logs never enter git.

### Pilot First

Generate one meeting with the Meeting template and one with the Daily template, and inspect their structure and content before the fan-out:

```bash
python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --generate --out-dir <scratch> \
  --ids <daily-id>,<meeting-id> --engine claude-code
```

The script writes `<scratch>/generated/<id>.md` and `<id>.json` (template, folder, engine, model, chars). It prints only IDs, template name and character count, never summary text.

### Fan Out

- For the configured Claude Code backend, `--engine claude-code` reproduces Skilled Transcriber's call (instructions, participant roster, speaker-named transcript from `transcriber-cli meetings get`, existing summary context, model and executable from `config.json`) and parses its JSON result.
- For an operator-approved alternate engine, pass `--engine opencode --model <provider/model#variant>`. The script passes the same instructions and prompt as one message to `opencode run -m <model> --format json --archived`; it prints no model output.
- Split IDs across content-blind subagent batches with deterministic modulo slices:
  ```bash
  python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --generate --out-dir <scratch> \
    --batch-index 0 --batch-count 4 --exclude <excluded-id> --engine ...
  ```
  Each subagent receives only its command, batch index and output path; instruct it to run the command, wait for completion and report only the final summary line and any `FAIL` lines. Never ask a subagent to read transcripts or generated markdown.
- Resume skips IDs whose `<id>.md` already exists unless `--force` is passed. If Claude Code returns a quota error, stop and ask the operator; do not silently switch providers.

**Validation**: `pilot_inspected` then `batch_complete` - the Meeting and Daily pilots match their template structure and content before the fan-out, and the batch summary line reports `failed=0`.

---

## 4. VALIDATE AND APPLY

1. **Validate generated files** against their mapped template headings and order:
   ```bash
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --validate --out-dir <scratch> --exclude <excluded-id>
   ```
   Fix or regenerate any `bad` IDs before applying.
2. **Apply notes** through `transcriber-cli meetings update-notes` with automatic per-meeting backups (`notes-backup-ID-<date>-pre-resummarize.md`), read-back equality and unchanged-transcript checks:
   ```bash
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --apply-notes --out-dir <scratch> --exclude <excluded-id> --dry-run
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --apply-notes --out-dir <scratch> --exclude <excluded-id>
   ```
   Require `failed=0`. The transcript and written notes are never touched. `written_notes` names a meeting that has typed notes by now, and `changed_since_generate` one whose summary or transcript changed after step 3. Generate the second kind again with `--force --ids`.
3. **Update template metadata** so future Regenerate summary and the `Template` header use the new prompts. Quit Skilled Transcriber first; the script backs up the database (`transcriber-backup-<date>-before-template-update.db`, numbered for each further run that day), updates `selected_template_id/name/kind/prompt/skeleton`, `updated_at` and `sync_dirty` in one transaction, and checks `PRAGMA integrity_check`:
   ```bash
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --apply-templates --exclude <excluded-id> --dry-run
   # quit Skilled Transcriber, then:
   python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --apply-templates --exclude <excluded-id>
   open -a "Skilled Transcriber"
   ```
   Read back one meeting of each template through `transcriber-cli meetings get ID` and confirm `selectedTemplateName` is `Daily` or `Meeting` and the `***` prompt.
4. **Canonical render** the applied notes (grouping, speaker names, `***` dividers). Pass every excluded ID to `--exclude`; never run bare `--all` when an exclusion matters:
   ```bash
   python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py --all --exclude <excluded-id> --write
   python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py --all --exclude <excluded-id> --dry-run
   ```
   The second run must report 0 changed and 0 errors.
5. **Confirm the excluded meeting(s)** retain their pre-run notes and transcript hashes.

**Validation**: `summaries_validated`, `notes_applied` and `render_idempotent` - `--validate` reports `bad=0`, `--apply-notes` reports `failed=0`, the template metadata read-back shows the new prompt and `***` dividers, and the second render reports 0 changed and 0 errors.

---

## 5. RE-EXPORT, VERIFY AND RECORD

1. Refresh the export tree: `python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all`. It may exit 1 when a file belongs to a deleted meeting; report any `left` or `kept` file rather than deleting it.
2. Run `bash sk-cli--skilled-transcriber/scripts/status.sh`; require exit 0 and no `FAIL` line.
3. Record a dated line in [`history-and-open-items.md`](./history-and-open-items.md) with counts, template split, backups and the model/engine used. Do not write meeting titles, names or summary content into tracked files.
4. Keep the generated summaries and scripts in the personal scratch packet, not in the tracked skill folder.

**Validation**: `batch_recorded` - exports refreshed, `status.sh` exits 0, and the dated history line records the counts, split, backups and engine/model without meeting content.

### Rollback

- **Notes:** quit Skilled Transcriber, copy `transcriber-backup-<date>-before-resummarize.db` over `transcriber.db`, and remove `transcriber.db-wal` and `transcriber.db-shm`; or restore one meeting with `transcriber-cli meetings update-notes ID --file` from its `notes-backup-ID-<date>-pre-resummarize.md`.
- **Template metadata:** restore `transcriber-backup-<date>-before-template-update.db` the same way.
- **Config snapshot/prompt:** restore `config-backup-<date>.json` and `assets/config-snapshot/meeting-templates.json` from git.
- **Exports:** `python3 -I sk-cli--skilled-transcriber/scripts/export_notes.py --all` rebuilds them from current notes.

---

## 6. SCRIPT REFERENCE

`sk-cli--skilled-transcriber/scripts/resummarize_meetings.py` modes:

| Mode | Writes | Notes |
|---|---|---|
| `--list` | Nothing | Prints target count and Daily/Meeting split; `--print-ids` prints IDs only |
| `--generate --out-dir DIR` | `<DIR>/generated/<id>.md` and `.json` | Never prints meeting content; skips existing files unless `--force`; refuses written notes |
| `--validate --out-dir DIR` | Nothing | Checks required headings, order, failure markers and minimum length |
| `--apply-notes --out-dir DIR` | Notes via `transcriber-cli meetings update-notes` and per-meeting backups | `--dry-run` previews; read-back and transcript hash checked |
| `--apply-templates` | Closed-app DB transaction and database backup | Refuses while Skilled Transcriber runs; `--dry-run` counts rows; checks integrity |

`--ids` narrows every mode, `--apply-templates` included, and an id that is no target stops the run before it changes anything. `--exclude` wins over `--ids`. `--batch-index` and `--batch-count` only work together.

Common options: `--exclude ID` (repeatable), `--ids`, `--batch-index`, `--batch-count`, `--engine claude-code|opencode`, `--model`, `--db`, `--config`, `--daily-folder`.

---

## 7. RELATED RESOURCES

- [Improving Skilled Transcriber Meetings](./improving-meetings.md) - single-meeting summary review and speaker naming.
- [Skilled Transcriber Notes, Templates and Vocabulary](./templates-and-vocabulary.md) - the templates, canonical layout and config snapshot.
- [Skilled Transcriber Meetings Data Model](./data-model.md) - write safety and backup rules for direct database changes.
- [Scripts README](../scripts/README.md) - script inventory, exit codes and validation command.
- [Manual Testing Playbook NOTE-004](../manual-testing-playbook/notes-and-templates/batch-resummarize.md) - read-only planning scenario.
