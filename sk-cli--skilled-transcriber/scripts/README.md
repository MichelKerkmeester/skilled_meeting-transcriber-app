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
| [`status.sh`](./status.sh) | One `ok` or `FAIL` line per area: app, CLI, library, recordings, folders, templates, vocabulary, hook, export and privacy | No |
| [`collect_meetings.py`](./collect_meetings.py) | A digest of meetings by date, folder or person, the input for recaps, action items and filing | No |
| [`vocabulary.py`](./vocabulary.py) | Exports the custom words without any key, and counts misheard names in meetings | Only the export file you name |
| [`move_meetings.py`](./move_meetings.py) | Moves meetings into a folder with the app closed, after a backup, and reads the move back | The library |
| [`file_new_meeting.py`](./file_new_meeting.py) | The hook Skilled Transcriber runs after each meeting. Files it when a rule decides and journals every decision | The library |
| [`render_summary.py`](./render_summary.py) | Renders a meeting's summary in the canonical Meeting/Daily markdown; `--write` updates `formatted_notes` after a notes backup, and `--wait-for ID` is started by the hook after each meeting | The library with `--write` |
| [`resummarize_meetings.py`](./resummarize_meetings.py) | Lists targets and template mapping, generates summaries through the configured or approved engine, validates, applies notes with backups and updates template metadata with Skilled Transcriber closed | The library with `--generate`, `--apply-notes` or `--apply-templates` |
| [`app.sh`](../../scripts/app.sh) | The app in `app/`: shows the maintenance marker count and any installed or staged app, builds the app and installs it. See [`app/maintenance/README.md`](../../app/maintenance/README.md) | The app on an install |
| [`gate-config.sh`](../../scripts/gate-config.sh) | The shared package path and test suite filter the wrapper and the external gate runners source | No |
| [`checks/README.md`](../../scripts/checks/README.md) | The five source, documentation and notice checkers and their 128 tests | No |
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

Each Python script prints its options with `--help`. Skilled Transcriber starts `file_new_meeting.py` itself and writes one JSON event to its stdin. Add `--dry-run` to decide and journal without writing.

| Script | Exit codes |
| --- | --- |
| `status.sh` | `0` every check is ok, `1` at least one failed |
| `collect_meetings.py` | `0` success, `1` bad input |
| `move_meetings.py` | `0` moved, `1` nothing written |
| `file_new_meeting.py` | `0` filed or left unfiled on purpose, `1` an error Skilled Transcriber logs, `2` an event it does not understand |
| `render_summary.py` | `0` success or unchanged, `1` render or write verification error, `2` usage error |
| `resummarize_meetings.py` | `0` success/unchanged, `1` generation, validation or write error, `2` usage error |
| `vocabulary.py` | `0` success, `1` bad input, `2` no `custom_words` in `config.json` |
| `app.sh` | `0` done, `1` a step failed (build or check), `2` refused before any change |

---

## 4. VALIDATION

Run from the system folder:

```bash
for s in scripts/*.sh; do bash -n "$s" && shellcheck "$s" || exit 1; done && for f in scripts/*.py; do python3 -m py_compile "$f" || exit 1; done && python3 -m unittest discover -s tests && echo ok
```

Expected output: `ok`.

---

## 5. RELATED

| Resource | What it is |
| --- | --- |
| [`../references/filing.md`](../references/filing.md) | The rules the move and the hook apply |
| [`../references/system-map.md`](../references/system-map.md) | Which changes need the app closed |
| [`../SKILL.md`](../SKILL.md) | When a session runs each script |
