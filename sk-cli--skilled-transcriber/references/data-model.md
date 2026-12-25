---
title: "Skilled Transcriber Data Model"
description: "The tables and fields of Skilled Transcriber's SQLite library that matter for writes the CLI cannot do, the triggers that keep search and chat in step, and the write procedure."
trigger_phrases:
  - "Skilled Transcriber database schema"
  - "Skilled Transcriber sqlite tables"
  - "edit Skilled Transcriber database"
importance_tier: normal
contextType: implementation
version: 1.0.0.0
---

# Skilled Transcriber Data Model

Read this before any database write outside the guarded CLI paths. Folders and speakers may be written while the app is open with their command backups. `transcriber-cli meetings update-notes` may also run while the app is open after the original `formattedNotes` is saved and the operator approves the edit. Every other write still waits for a closed app and a dated backup.

---

## 1. OVERVIEW

### Purpose

Names the fields a session may need to change, how Skilled Transcriber reads them, and the one safe way to write them.

### When to Use

A change to a title, participants, a recording path, a duration or anything else the CLI does not expose. Learned from Skilled Transcriber's source (`app/native/sources/transcriber-core/dictation-store.swift`, `app/native/sources/transcriber-core/storage-models.swift`) and the live database on 2026-11-28.

---

## 2. MEETINGS

| Column | Meaning |
|---|---|
| `id`, `title` | Row id used by the CLI; the title shown in the app |
| `start_time`, `end_time` | ISO-8601 UTC, `YYYY-MM-DDTHH:MM:SSZ` |
| `duration_seconds` | Shown in the app for native meetings |
| `raw_transcript` | One `[HH:mm:ss] Speaker: text` line per turn. Stamps may be local wall-clock time or recording-relative time counting from `00:00:00` for imports and passes. Never edit it directly. Only approved app re-transcription or guarded `transcriber-cli meetings repair-transcript` may replace it |
| `formatted_notes` | Markdown with the sections from the applied template |
| `manual_notes` | The operator's own written notes, separate from the summary; `update-notes` never touches it |
| `source` | `meeting` (native, and the Biscotti imports), `audio_import`, `granola_import`, `ios`. `granola_import` hides the duration and labels the date "Created" |
| `folder_id` | `meeting_folders.id`, or NULL for no folder |
| `saved_recording_path` | Absolute path of the playable audio; enables Re-transcribe |
| `selected_template_id/name/kind` | The template the notes were made with; NULL means Auto |
| `selected_template_prompt/skeleton` | The prompt and output skeleton snapshotted when the notes were made, NULL when the template had none. Updated together with id/name/kind by the batch resummarize metadata update |
| `calendar_event_id`, `calendar_occurrence_key`, `calendar_source`, `calendar_id`, `calendar_series_id`, `calendar_occurrence_start` | The calendar event the recording was matched to. Read only |
| `mic_audio_path`, `system_audio_path` | The separate microphone and system tracks, beside the playable audio in `saved_recording_path`. Read only |
| `capture_mode`, `capture_mode_segments`, `meeting_pauses` | How the meeting was recorded and where it was paused. Read only |
| `follow_up_to_id` | The meeting this one follows, or NULL. Read only |
| `transcription_model` | The model or models that made the transcript, as `backend:model` ids joined with commas. NULL for a meeting from before the column. Read only |
| `deleted_at` | Set when deleted; the app's read paths and this skill's scripts filter `deleted_at IS NULL` |
| `updated_at`, `sync_dirty` | Set `updated_at = strftime('%s','now')` and `sync_dirty = 1` on every write |

This lists the columns that matter for a write. `PRAGMA table_info(meetings)` gives all of them, and [`app/database-schema.md`](../../app/database-schema.md) describes the other tables.

---

## 3. FOLDERS, PEOPLE, IMPORTS

| Table | Shape |
|---|---|
| `meeting_folders` | `id`, `name`, `sort_order`, `parent_id` (folders nest to any depth, and the live tree has three levels) |
| `meeting_participants` | Per meeting: `participant_identifier`, `display_name`, `email_address`, `insertion_order`, `source` (`manual` or `calendar`), `is_suppressed`, `person_id` |
| `meeting_people` | `id` (`person:<UUID>`), `display_name`; one row per person across meetings |
| `meeting_person_identifiers` | `identifier` to `person_id`; identifiers are `email:<address>`, `manual:<uuid>`, `contact:<id>` or `calendar:<id>`, all written through `resolveMeetingPerson` |
| `meeting_person_emails` | `person_id`, `email`, `source_identifier` |
| `meeting_imports` | `meeting_id`, `provider` (`granola`), `document_id`, `workspace_name` (`Biscotti`), `owner_email`, `imported_at`; the importer skips a `document_id` it has seen |

---

## 4. TRIGGERS

`GlobalSearchIndex.installAvailableSources()` installs the global-search triggers independently. Meeting `INSERT`, `UPDATE` and `DELETE` refresh the meeting's row in `global_search_documents`. Participant `INSERT` and `DELETE` refresh it too. Participant `UPDATE` is limited to `UPDATE OF display_name, email_address, is_suppressed, meeting_id`. The global-search meeting `UPDATE` trigger is not column-limited.

`MeetingChatSQL.migrate/replaceIndexTriggers` installs the chat-index triggers separately. Meeting `INSERT` and `UPDATE OF title, start_time, folder_id, raw_transcript, manual_notes, formatted_notes, meeting_status, source` mark the meeting dirty. Participant `INSERT`, `UPDATE` and `DELETE` also mark it dirty. Participant `INSERT` and `UPDATE` use `NEW.meeting_id` for the dirty-marking insert, while `DELETE` uses `OLD.meeting_id`. Moving a participant by updating `meeting_id` therefore marks only the new meeting and can leave the old meeting's chat index unmarked. Use the store's write path for that move rather than a plain `UPDATE`.

These separate installations and their column lists do not make arbitrary SQL safe. Use the store's write paths and read back dependent search and chat state after every write.

---

## 5. WRITE PROCEDURE

Use the store's write paths rather than arbitrary SQL, and read back the dependent state as well as the edited row.

1. Quit Skilled Transcriber and confirm `pgrep -f 'Skilled Transcriber.app/Contents/MacOS'` prints nothing.
2. Back up: `sqlite3 "$DB" ".backup '$SUPPORT/transcriber-backup-<date>-before-<reason>.db'"`.
3. Rehearse on a copy of that backup first when more than a handful of rows change.
4. Write in one transaction, setting `updated_at` and `sync_dirty`.
5. Run `PRAGMA integrity_check` and read the rows back.
6. Relaunch with `open -a "Skilled Transcriber"`, then read the change through `transcriber-cli meetings get ID`.
7. Record the change in [`history-and-open-items.md`](./history-and-open-items.md).

Rollback: quit Skilled Transcriber and copy the backup over `transcriber.db`, removing the `-wal` and `-shm` files beside it.
