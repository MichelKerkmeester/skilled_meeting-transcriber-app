---
title: "Manage meeting folders from the command line"
description: "The folders commands list, create, rename, move, reorder and delete meeting folders and file meetings, with dry runs, private backups, a confirmed delete and an open-app relay."
trigger_phrases:
  - "Manage meeting folders from the command line"
  - "transcriber-cli folders"
  - "create a meeting folder from the command line"
  - "delete a meeting folder from the command line"
  - "file meetings from the command line"
version: 1.0.0.0
---

# Manage meeting folders from the command line

## 1. OVERVIEW

The `folders` commands manage the same folder tree and meeting placements as the app. They work while Skilled Transcriber runs and answer in the present JSON envelope with `before` and `after`.

Create, rename, move or delete a folder only through transcriber-cli folders and only when the operator asks for it. A delete also needs a yes after the list of what will move.

---

## 2. HOW IT WORKS

### Listing and writes

`folders list` prints every folder with its id, name, parent, depth-first order, depth, recursive meeting count and direct meeting count. A broken tree still lists every row. A folder missing from `folder_order` stands last by id.

`folders create`, `rename`, `move`, `reorder`, `file` and `delete` take `--dry-run`. Unknown folder, parent and meeting ids, an empty name, a sibling name compared without case or outer spaces, a cycle and a reorder target outside the siblings are refused with a code and a fix. A meeting list is checked and written in one transaction, so one unknown id changes none of them. Moving a folder to its present parent or position is a no-op with no backup and no notice.

Every real write first makes a dated `folders-backup-<stamp>.json` beside the database, mode 0600. It holds every folder row and only the touched meeting ids and folder ids, never a meeting title. The write reads back before it posts `com.skilled.transcriber.foldersChanged` once, with no object or user info and immediate delivery.

### Reorder, filing and rules

`folders reorder` moves a folder and its descendants before or after a sibling. It also copies the settings file to a dated backup and changes only `folder_order`, preserving every other key's bytes. It reads the key back after 1.5 seconds when the app runs, retries once from the current file and tree and fails loudly with both backups on a second miss.

`folders file` puts one or more meetings in a folder or makes them unfiled in one transaction. `folders delete` without `--confirm` writes nothing. It lists the meeting ids and count that become unfiled and every subfolder with its new parent, names the subfolders that will stand beside a folder with the same name, says that no meeting and no recording is deleted and names the confirming command. `--confirm` deletes only the folder row, makes its meetings unfiled and moves its subfolders one level up.

Rename and delete read `filing_rules` only from the file that `--filing-rules` names. A rule that names the old folder produces a warning with its rule number only, never the rule text. A missing file produces no warning.

### Open-app relay

`DictionaryExternalChangeRelay` hears the folder notice and calls `FolderExternalChangeRelay.reload`. It reads folders and meetings again and takes `folder_order` from disk into memory without saving the older order over it. Selection, browser history, page history and visible undo drop references to a folder that is gone. Registered filing closures check the current tree before they write.

The speaker commands may also write while the app is open. The remove-person undo note recommends `sqlite3 <db> '.backup <copy>'` before the real run.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/transcriber-cli/folders-command.swift` | Handler | line 628: FoldersCommand registers list, create, rename, move, reorder, file and delete |
| `native/sources/transcriber-cli/folders-command.swift` | Shared | line 153: FoldersCLI maps commands, payloads, errors, backups, notices and retry |
| `native/sources/transcriber-core/folder-change-store.swift` | Shared | line 205: applyFolderChange checks and writes in one transaction |
| `native/sources/transcriber-core/folder-change-store.swift` | Shared | line 237: changeFolderOrder validates siblings and writes the order inside the same transaction |
| `native/sources/transcriber-core/folder-order-config-file.swift` | Shared | line 46: FolderOrderConfigFile changes only `folder_order` |
| `native/sources/transcriber-core/folder-tree.swift` | Shared | line 9: FolderTree orders broken trees and moves branches |
| `native/sources/transcriber-core/dictionary-config-file.swift` | Shared | The exclusive backup creator and byte-layout helpers shared with folder backups and order |
| `native/sources/transcriber-core/json-config-file.swift` | Shared | JSONConfigSnapshot, JSONConfigWrite and the shared raw reader, one-key renderer and atomic writer |
| `native/sources/native-app/folder-external-change-relay.swift` | Handler | line 11: FolderExternalChangeRelay refreshes the open app without saving old order |
| `native/sources/native-app/dictionary-external-change-relay.swift` | Handler | line 12: DictionaryExternalChangeRelay subscribes to the dictionary and folder notices and calls both reloads |
| `native/sources/native-app/controller+folders.swift` | Handler | line 13: reconcileExternalFolderReferences drops gone folder references |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/folders-command-tests.swift` | Automated test | line 57: FoldersCommandTests covers every command, refusals, private backups, delete confirmation, order retry, rule warnings and relay reconciliation on synthetic stores, registered in the gate and meetings shard |

---

## 4. SOURCE METADATA

- Group: Command line
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `command-line/folders.md`
- Origin: fork-added (cli-meeting-folders)

Related references:
- [meeting-folders.md](../meetings-library/meeting-folders.md) - Folder controls in the app
- [speakers-assign.md](speakers-assign.md) - Speaker writes while the app runs
