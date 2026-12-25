---
title: "Skilled Transcriber Meetings Scripts"
description: "The status check, meeting digest, guarded move, filing hook, note export, canonical summary renderer, batch re-summarizer and vocabulary helper."
trigger_phrases:
  - "Skilled Transcriber meetings scripts"
  - "skilled transcriber status check script"
version: 1.0.0.0
---

# Scripts

## 1. OVERVIEW

`scripts/` holds the scripts the `sk-cli-skilled-transcriber` skill runs on the Mac. Several never change the library. The folder move, the filing hook, `render_summary.py` and `resummarize_meetings.py` can write to it, and each guards its write.

---

## 2. KEY FILES

| File | What it does | Writes |
| --- | --- | --- |
| [`status.sh`](./status.sh) | An `ok` or `FAIL` line per area: app, CLI, database, recordings, folders, templates, vocabulary, privacy, hook and export. The app, CLI and database lines always print, the recordings and folders lines only when transcriber.db exists, and the templates, vocabulary, privacy, hook and export lines only when config.json exists, otherwise one `config:` FAIL line | No |
| [`collect_meetings.py`](./collect_meetings.py) | A digest of meetings by date, folder or person, the input for recaps, action items and filing | No |
| [`vocabulary.py`](./vocabulary.py) | Exports the custom words without any key, and counts their misheard forms in meetings | Only the export file you name |
| [`move_meetings.py`](./move_meetings.py) | Legacy path that moves meetings into a folder with the app closed, after a backup, and reads the move back. New work uses `transcriber-cli folders file` | The library |
| [`file_new_meeting.py`](./file_new_meeting.py) | The hook Skilled Transcriber runs after each meeting. Files it when a rule decides and journals every decision | The library |
| [`export_notes.py`](./export_notes.py) | Files each meeting's notes export in a tree that mirrors the folders. It replaces, moves or removes a file only when a stored hash or an exact byte-for-byte match with a fresh render proves its bytes to be the last ones written for the same meeting, and keeps a record of those hashes | The export folder |
| [`render_summary.py`](./render_summary.py) | Renders a meeting's summary in canonical Meeting/Daily markdown. `--write` updates `formatted_notes` after a notes backup. The hook starts `--wait-for ID` after each meeting | CLI reads may migrate the selected database. Notes are also written with `--write` or `--wait-for` |
| [`resummarize_meetings.py`](./resummarize_meetings.py) | Lists targets and maps templates. It generates and validates summaries through the configured or approved engine. It applies notes with backups and updates template metadata with Skilled Transcriber closed | CLI reads may migrate the selected database. `--apply-notes` and `--apply-templates` also write the library, and `--generate` writes generated files only under `--out-dir` |
| [`app.sh`](../../scripts/app.sh) | The app in `app/`: shows the maintenance marker count and any installed or staged app, builds the app and installs it. See [`app/maintenance/README.md`](../../app/maintenance/README.md) | The app on an install |
| [`gate-config.sh`](../../scripts/gate-config.sh) | The shared package path and test suite filter the wrapper and the external gate runners source | No |
| [`checks/README.md`](../../scripts/checks/README.md) | The five Python checkers, the shell notes-page checker `check_notes_page.sh` and their 129 tests | No |
| [`check_licenses.sh`](../../scripts/check_licenses.sh) | Checks the licence and notice layout: required license files, the top-level `THIRD-PARTY-NOTICES` file (or a path in `NOTICES_FILE`), every `Package.resolved` pin in the About acknowledgements and that notices file, and the main third-party component names; fails when the root notices file is missing | No |

---

## 3. ENTRYPOINTS

```bash
bash sk-cli--skilled-transcriber/scripts/status.sh
python3 -I sk-cli--skilled-transcriber/scripts/collect_meetings.py --from 2026-12-01 --to 2026-12-01
python3 -I sk-cli--skilled-transcriber/scripts/move_meetings.py --dry-run --to "<folder>" <meeting-id>
python3 -I sk-cli--skilled-transcriber/scripts/vocabulary.py scan --from 2026-12-01
python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py 42 --scope document
python3 -I sk-cli--skilled-transcriber/scripts/render_summary.py 42 --write
python3 -I sk-cli--skilled-transcriber/scripts/resummarize_meetings.py --list --exclude 42 --print-ids
bash scripts/app.sh status
bash scripts/app.sh build
```

Each Python script prints its options with `--help`. Skilled Transcriber starts `file_new_meeting.py` itself with no arguments and writes one JSON event to its stdin. Run it by hand as `python3 -I sk-cli--skilled-transcriber/scripts/file_new_meeting.py --dry-run < event.json` to decide and journal without writing to the database (the journal and the two hook logs still gain a line each, and both background jobs start with `--dry-run`).

| Script | Exit codes |
| --- | --- |
| `status.sh` | `0` every check is ok, `1` at least one failed |
| `collect_meetings.py` | `0` success, `1` bad input, `2` a command-line usage error |
| `move_meetings.py` | `0` moved, also a dry run that wrote nothing, `1` the app running or an unknown folder or id before the write, or a read-back that does not match after it, `2` a command-line usage error |
| `file_new_meeting.py` | `0` filed or left unfiled on purpose, `1` an error Skilled Transcriber logs, `2` an event it does not understand |
| `export_notes.py` | `0` every export is in its folder, also when a file nothing proves was kept, `1` a file of a deleted meeting was left, a file could not be placed or an error, `2` usage error, also a copy of the library without its own `--out` |
| `render_summary.py` | `0` success or unchanged, `1` render or write verification error, `2` usage error |
| `resummarize_meetings.py` | `0` success/unchanged, `1` generation, validation or write error, `2` usage error |
| `vocabulary.py` | `0` success, `1` bad input, `2` no `custom_words` in `config.json`, and also a command-line usage error |
| `app.sh` | `0` done, `1` a step failed (build or check), `2` refused before any change |

---

## 4. VALIDATION

Run from the system folder:

```bash
for s in sk-cli--skilled-transcriber/scripts/*.sh; do bash -n "$s" && shellcheck "$s" || exit 1; done && for f in sk-cli--skilled-transcriber/scripts/*.py; do python3 -m py_compile "$f" || exit 1; done && python3 -m unittest discover -s sk-cli--skilled-transcriber/tests && echo ok
```

Expected output: `ok`.

---

## 5. RELATED

| Resource | What it is |
| --- | --- |
| [`../references/filing.md`](../references/filing.md) | The rules the move and the hook apply |
| [`../references/system-map.md`](../references/system-map.md) | Which changes need the app closed |
| [`../SKILL.md`](../SKILL.md) | When a session runs each script |
