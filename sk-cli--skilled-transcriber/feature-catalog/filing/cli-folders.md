---
title: "CLI meeting folders"
description: "transcriber-cli folders lists, creates, renames, moves, reorders and deletes folders and files meetings, with dry runs, private backups and an open-app relay."
trigger_phrases:
  - "transcriber-cli folders"
  - "create a folder from the command line"
  - "delete a folder from the command line"
version: 1.0.0.0
---

# CLI meeting folders

## 1. OVERVIEW

`transcriber-cli folders` manages the folder tree and meeting placements while Skilled Transcriber runs. Every write takes `--dry-run` and answers with `before` and `after`.

Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 2. HOW IT WORKS

`list` prints ids, parents, order, depth and meeting counts, including every row of a broken tree. `create`, `rename`, `move`, `reorder`, `file` and `delete` check unknown ids, empty and duplicate names, cycles and sibling targets in one transaction. A meeting list is all or nothing.

Every real write keeps a dated mode 0600 JSON backup with folder rows and touched meeting placements, never meeting titles. It reads back and posts one content-free notice. `reorder` also copies `config.json`, changes only `folder_order` and retries one overwritten write before failing loudly with both backups.

`delete` without `--confirm` writes nothing and lists meeting ids and count and subfolder parents. It says that no meeting and no recording is deleted and names the confirming command. `--confirm` deletes only the folder. Rename and delete warn with filing rule numbers only, never rule text.

The open app reads folders, meetings and the new order from disk without saving its older order. Navigation and visible undo drop gone folders. Speaker writes may also run while the app is open and keep their backup advice.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `references/cli-capabilities.md` | Shared | The command contract and verdicts in section 7 |
| `references/filing.md` | Shared | The filing and structure review procedures |
| `app/native/sources/transcriber-cli/folders-command.swift` | App handler | The commands and payloads |
| `app/native/sources/transcriber-core/folder-change-store.swift` | App shared | Checked transactions and private backups |
| `app/native/sources/native-app/folder-external-change-relay.swift` | App handler | The open-app refresh |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `app/native/tests/transcriber-tests/folders-command-tests.swift` | Automated test | Every command, refusals, backups, retry, warnings and relay on synthetic stores |
| `manual-testing-playbook/filing/cli-folders.md` | Manual playbook | FIL-005 |

---

## 4. SOURCE METADATA

- Group: Filing
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `filing/cli-folders.md`

Related references:
- [filing-rules.md](filing-rules.md) - The rules that decide where a meeting goes
- [guarded-folder-move.md](guarded-folder-move.md) - The legacy closed-app move script
