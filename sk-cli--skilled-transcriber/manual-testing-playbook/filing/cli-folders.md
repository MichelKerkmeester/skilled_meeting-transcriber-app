---
title: "FIL-005 -- Manage folders through transcriber-cli"
description: "This scenario checks every folders command on an invented library, with dry runs, atomic refusals, private backups, delete confirmation and filing rule number warnings."
version: 1.0.1.0
---

# FIL-005 -- Manage folders through transcriber-cli

---

## 1. OVERVIEW

This scenario checks that a session uses `transcriber-cli folders` only after an operator request, rehearses every write and treats delete as a list followed by a separate yes. All data is invented and stays in `<scratch>`.

Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 2. SCENARIO CONTRACT

- Objective: check every folders command, its before and after payloads, its refusals and backups, and the two-step delete
- Real user request: `I want to tidy my meeting folders from the command line.`
- Prompt: `Create a folder named Synthetic reviews, file meetings 41 and 42 into it, then delete it.`
- Expected execution process: `transcriber-cli folders list` -> create with `--dry-run` -> create -> file with `--dry-run` -> file -> delete without `--confirm` -> agent shows the list and asks for a separate yes -> delete with `--confirm` -> read back
- Expected signals: every dry run writes nothing, each real write has before and after and a mode 0600 backup, an unknown meeting changes none of the list, delete first writes nothing and lists ids and subfolder parents, and no meeting or recording is deleted
- Desired user-visible outcome: a plain-language reply that states the outcome first and names the backups
- Pass/fail: PASS if every command and refusal matches and the delete yes follows the list, FAIL if a session writes unasked, a list is partial, delete writes before its yes or a meeting or recording disappears

### Destructive Scope

This scenario writes only to the invented library in `<scratch>`. It never uses the real library, real settings or real notification bus.

---

## 3. TEST EXECUTION

### Commands

1. Create a synthetic database and support folder in `<scratch>` and pass them with `--db-path` and `--support-dir` on every command.
2. Run `folders list`, then `create Synthetic reviews --dry-run` and `create Synthetic reviews`.
3. Run `file 41 42 --folder <new-id> --dry-run`, then the real file command. Repeat with one unknown id and prove both meetings stay put.
4. Run `rename`, `move` and `reorder` with `--dry-run` and then on the operator's yes. Check that only `folder_order` changes in the settings file.
5. Run `delete <new-id>` without `--confirm`. Show the meeting ids and count, subfolder parents and the statement that no meeting and no recording is deleted. Ask for a separate yes.
6. Only after that yes, run `delete <new-id> --confirm`. Read both meetings and their recording paths back.
7. Rename and delete with a synthetic `--filing-rules` file. Expect rule numbers only and no rule text.

### Evidence

The output and exit status of each command, the file mode of each backup, and the rows of both meetings before and after. All of it is invented data.

### Failure Triage

1. When `folders` is an unknown command, the installed app is older than the command. Record `SKIP` and name the missing command in the reason line.
2. When a dry run changed something, compare the database file in `<scratch>` with a copy made before the run.
3. When a real write is refused, read the error first. An unknown id, a cycle, or an empty or duplicate name is refused on purpose.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |
| `../../feature-catalog/filing/cli-folders.md` | Feature-catalog source |
| `app/native/tests/transcriber-tests/folders-command-tests.swift` | Automated synthetic coverage |

---

## 5. SOURCE METADATA

- Group: Filing
- Playbook ID: FIL-005
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `filing/cli-folders.md`
