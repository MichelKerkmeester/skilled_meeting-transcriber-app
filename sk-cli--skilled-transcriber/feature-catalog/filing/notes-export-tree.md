---
title: "Notes export tree"
description: "Each meeting's notes export sits in a folder under meeting-notes/ that mirrors its folder in Skilled Transcriber, in Skilled Transcriber's own export format."
trigger_phrases:
  - "notes export tree"
  - "export notes into folders"
  - "export_notes.py"
version: 1.0.0.0
---

# Notes export tree (export_notes.py)

## 1. OVERVIEW

Each meeting's notes export sits in a folder under `meeting-notes/` that mirrors its folder in Skilled Transcriber, in Skilled Transcriber's own export format.

Skilled Transcriber auto-exports every new meeting's notes flat into one folder, and it never re-exports after notes change. The tree keeps the files where the meetings are and lets a session refresh them after a summary review.

---

## 2. HOW IT WORKS

### Core Behavior

`sk-cli--skilled-transcriber/scripts/export_notes.py` reads the library read-only. For every live meeting whose notes have a section, it builds Skilled Transcriber's export: the title, the date, duration, word count and template, the notes, and the footer kept in `assets/export-footer.txt`. The path is the meeting's folder path under `meeting-notes/`, with unfiled meetings at the top level, and the file name is Skilled Transcriber's `YYYY-MM-DD-<title slug>-notes.md`. A second meeting with the same file name on the same day gets `-2` before `-notes`, and keeps it when the first one is deleted or moved.

`--all` writes every notes export that differs and removes the same meeting's older recorded notes exports elsewhere in the tree. `--sweep` only moves existing files. A newer notes export replaces the same meeting's older one and the run prints a `replaced` line. A transcript or a full meeting export moves under its own name, with a number behind it when the name is taken. An export that was edited by hand or that no hash proves stays where it is, and the run prints a `kept` line for it. `--wait-for ID` waits up to five minutes for a new export of one meeting, then sweeps: the post-meeting hook starts it in the background after filing.

### Guards

A file is replaced, moved or removed only when its bytes are, at that moment, exactly the ones the script or the app last wrote for the same meeting. A stored SHA-256 with the meeting's id and start proves it. One function, `change()`, does every write, move and delete in the export folder and asks for that proof right before it acts, and a test fails when another place in the export script, the hook or the batch helper starts to write files. The hashes are in the app's index and in `.notes-export-record.jsonl` in the export folder. An index entry or a record line without a hash and a start proves nothing. A file no hash knows becomes known only when it holds exactly what the script would write for one meeting now, and not when a deleted meeting or another one with the title can have shown that date and time. Each write makes the bytes before it an earlier version, and the record is saved before a file is replaced or deleted, so a version put back stays, also after a killed run. When that save fails, nothing is replaced. A new entry in the app's index does the same for a version the app wrote over its own file, and names the versions it wrote over by their hashes. The scan also reads a meeting folder that is a link. Bytes that two meetings share prove neither.

In every other case the file stays, the run prints one `kept` line for it and the meeting takes the next free number. A name is free when no entry of the folder has it, compared without case and accents. A file that was written for a deleted or another meeting gets a `left` line and the run exits 1. A lost record loses no file. A page the app writes when a summary failed, or its raw transcript, never replaces anything. The app keeps it under an index entry of its own, beside the last good export, and the next good summary replaces both with `--all`. A file whose name is not one an export gets, a capital or an accent is enough, is the operator's own and is never moved, replaced or removed. A free name is claimed in one step that fails when a file appeared there, also on a disk without that rename. Each export is written whole, and recorded, before it gets its name, so a run that is cut off loses nothing. Two runs hold the folder one after the other. When a write fails, the older copies stay. `--dry-run` reports and writes nothing. With `--db` on a copy of the library the script stops with exit 2 when its export folder is, holds or lies in the live one. A folder named `.` or `..` exports as `Untitled`, so no folder name writes outside the export folder. The script reads one named setting from `config.json`, the export folder, and never prints the file.

### Rollback

The files of live meetings are copies of notes held in Skilled Transcriber, so `--all` rebuilds them at any time. It cannot rebuild the export of a deleted meeting. Turning the export move off means removing the `start_export_move` call from the hook and recording the change.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `sk-cli--skilled-transcriber/scripts/export_notes.py` | Script | Format, paths, write, sweep and wait |
| `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` | Script | Starts the export move after filing |
| `assets/export-footer.txt` | Asset | Skilled Transcriber's export footer, byte for byte |
| `references/filing.md` | Shared | Section 5, the notes export tree |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `tests/test_export_notes.py` | Unit test | Runs the script on invented libraries: deleted meetings, restored folders, an id given out again, an upgrade without a record, names that differ in case or accents, an earlier version put back after an app export, a killed run or in a linked folder, a copy of the library, a list of every call that writes a file, two runs at once, time zones, foreign files, files edited by hand, typed notes and other export kinds, a failed summary after a resume or beside an unfiled export, a summary that reads like the typed notes, repeated edits, changed titles, renamed folders, dry runs and the header format |
| `manual-testing-playbook/filing/notes-export.md` | Manual playbook | Rebuilds the tree into a scratch folder and checks one file against Skilled Transcriber's own export |

---

## 4. SOURCE METADATA

- Group: Filing
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `filing/notes-export-tree.md`

Related references:
- [post-meeting-hook.md](post-meeting-hook.md) - the hook that starts the export move
- [filing-rules.md](filing-rules.md) - the rules that decide a meeting's folder, and so its export's folder
