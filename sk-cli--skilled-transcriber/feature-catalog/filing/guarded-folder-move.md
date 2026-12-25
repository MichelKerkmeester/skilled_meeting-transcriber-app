---
title: "Guarded folder move"
description: "The legacy closed-app write path for moving meetings between folders, beside transcriber-cli folders file."
trigger_phrases:
  - "guarded folder move"
  - "move meetings to a folder"
  - "move_meetings.py"
version: 1.0.0.0
---

# Guarded folder move (move_meetings.py)

## 1. OVERVIEW

The legacy write path for moving meetings between folders, beside `transcriber-cli folders file`.

The script keeps its guard: it makes the move only with the app closed and leaves a backup that undoes it. New work uses `transcriber-cli folders file`, which may run while the app is open with its own backup and read-back.

---

## 2. HOW IT WORKS

### Core Behavior

`python3 -I sk-cli--skilled-transcriber/scripts/move_meetings.py --to "Folder" IDS` takes a folder name or a `Parent / Child` path and one or more meeting ids. It prints the old and new folder per meeting, backs up the database beside it as `transcriber-backup-<stamp>-before-move.db` and moves the meetings in one transaction. It then reads every id back and prints `Updated N of N` with the backup path.

### Guards

The script refuses when Skilled Transcriber is running and the target is the live library. It refuses when the schema lacks a column it writes, when the folder name is unknown or ambiguous and when an id is unknown or deleted. Each refusal exits 1 and writes nothing. `--dry-run` prints the plan and stops.

### Rollback

When the read-back finds an id outside the target folder, the script exits 1, prints the backup path and says to restore it, removing `transcriber.db-wal` and `transcriber.db-shm` beside it. Quitting Skilled Transcriber and copying the backup over `transcriber.db` are the restore steps of `references/filing.md` §3. `--db PATH` points the script at a copy, which is how a move is rehearsed without touching the library.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `sk-cli--skilled-transcriber/scripts/move_meetings.py` | Script | Guards, backup, transaction and per-id read-back |
| `references/filing.md` | Shared | The move procedure and the rollback |
| `references/data-model.md` | Shared | The columns a move writes |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `manual-testing-playbook/filing/move-while-running.md` | Manual playbook | Checks the refusal under a running app and a move on a copy |
| `manual-testing-playbook/filing/strategy-person-rule.md` | Manual playbook | Rehearses a rule-driven move with a dry run |

---

## 4. SOURCE METADATA

- Group: Filing
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `filing/guarded-folder-move.md`

Related references:
- [filing-rules.md](filing-rules.md) - the rules that decide where a meeting goes
