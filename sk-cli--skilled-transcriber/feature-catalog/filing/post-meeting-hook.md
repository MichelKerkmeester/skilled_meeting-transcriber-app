---
title: "Post-meeting filing hook"
description: "Skilled Transcriber runs a script after each meeting that files it by the standing rules, or leaves it unfiled when the rules cannot decide."
trigger_phrases:
  - "post-meeting hook"
  - "file new meetings automatically"
  - "file_new_meeting.py"
version: 1.0.0.0
---

# Post-meeting filing hook (file_new_meeting.py)

## 1. OVERVIEW

Skilled Transcriber runs a script after each meeting that files it by the standing rules, or leaves it unfiled when the rules cannot decide.

New meetings used to wait in no folder until the operator asked to file them. The hook files the clear ones as they finish and leaves the rest for a reading.

---

## 2. HOW IT WORKS

### Core Behavior

Skilled Transcriber starts `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` after a recorded or imported meeting and writes `{"schemaVersion":1,"event":"meeting.completed","kind":"meeting","id":N,...}` to its stdin. The script reads the meeting's title and participants and applies the rules of `filing_rules` in the git-ignored `local-settings.json` in order, as `references/filing.md` §2 describes: title rules by their match keys, the strategy person by participant list and company-wide sessions by title. With no settings it files nothing. It sets the folder only when the meeting has none. Then it starts two detached helpers: `sk-cli--skilled-transcriber/scripts/export_notes.py --wait-for N`, which currently sweeps after the first new export into the meeting's folder under `meeting-notes/` ([notes-export-tree.md](notes-export-tree.md)), and `sk-cli--skilled-transcriber/scripts/render_summary.py --wait-for N`, which currently waits for completed status, structured notes and stable transcript and notes hashes before writing the canonical summary format ([summary-renderer.md](../notes-and-templates/summary-renderer.md)). The first export and quiet hashes can precede the automatic full pass, so neither proves final settlement.

### Guards

A meeting already in a folder is left alone. When evaluation reaches the strategy-person rule and no earlier rule has filed the meeting, a title naming that person without participation returns `ask-operator` and stays unfiled for a reading. An earlier matching rule still wins. Rule 11 is never applied, so a one-off topic waits for "file my new meetings". The script finds folders by their own name, and a missing folder exits 1 with the reason, which Skilled Transcriber logs to `meeting-hook.log`. An event it does not understand exits 2. Skilled Transcriber writes a folder only through a one-column update, so the hook's write survives the app running.

### Rollback

Every decision is a line in `meeting-hook-filing.jsonl` beside the database. A filed meeting had no folder before, so moving it with `transcriber-cli folders file ID --unfiled`, `move_meetings.py` or in the app undoes it. `--dry-run` decides and journals but writes nothing to the database. The journal line and one timestamp line in each hook log (meeting-hook-export.log, meeting-hook-summary-format.log) are still written beside the database, and the export move and the summary formatter still start, with --dry-run passed on. `--db PATH` points the script at a copy, and the export move it starts then works in a `meeting-notes/` folder beside that copy. The export move starts only after the filing returned, so a filing that failed leaves the export folder alone.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `sk-cli--skilled-transcriber/scripts/file_new_meeting.py` | Script | Event check, rules read from local settings, guarded write and journal |
| `local-settings.example.json` | Config | The settings shape with invented folders and titles |
| `sk-cli--skilled-transcriber/scripts/render_summary.py` | Script | Waits for the meeting to settle and formats the summary |
| `references/filing.md` | Shared | The rules and the hook's section 5 |
| `sk-cli--skilled-transcriber/scripts/status.sh` | Script | Fails when the hook points at any other file |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/filing/filing-hook.md` | Manual playbook | Runs the hook on a copy: a filed meeting, a rerun and a bad event |
| `tests/test_file_new_meeting.py` | Unit test | Every rule kind from the example settings, the ask case, the no-settings fallback and a filing run on a copy |

---

## 4. SOURCE METADATA

- Group: Filing
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `filing/post-meeting-hook.md`

Related references:
- [filing-rules.md](filing-rules.md) - the rules that decide where a meeting goes
- [guarded-folder-move.md](guarded-folder-move.md) - the move that undoes a hook decision
