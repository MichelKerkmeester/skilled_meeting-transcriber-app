---
title: "MUE-272 -- Manage meeting folders from the command line"
description: "This scenario checks every folders command on a scratch library, including dry runs, refusals, private backups, delete confirmation, order retry and the open lane app relay."
version: 1.0.0.0
---

# MUE-272 -- Manage meeting folders from the command line

---

## 1. OVERVIEW

This scenario checks the folder commands on invented data only. It proves that a dry run writes nothing, a real write keeps a private backup and returns before and after, a meeting list is atomic, delete lists before it confirms, and the open lane app follows the change without a restart.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Use a fixed dev lane with a scratch support folder and database that hold synthetic meetings and folders only. Never use the operator's library, settings or notification bus.
- `S` is the scratch support folder and `D` is its database. Every command carries `--db-path "$D" --support-dir "$S"`.
- The lane app is open on the scratch library. The fixture has two top-level folders, an existing child folder under `<first-folder>` and two synthetic meetings with synthetic recordings.
- No meeting recording or model download runs.

- Feature ID: MUE-272
- Feature Name: Manage meeting folders from the command line
- Scenario Objective: Every command returns the expected before and after state, refusals write nothing, backups are mode 0600 and carry no meeting titles, delete requires a second yes after its list, and the lane app refreshes without saving its older order.
- Exact Prompt: `I want to create, rearrange, file and delete meeting folders from the command line and see the changes in the open app.`

### Exact Command Sequence

1. Run `transcriber-cli folders list --db-path "$D" --support-dir "$S"` and note the ids of `<first-folder>` and its existing `<child-folder>`.
2. Run `transcriber-cli folders create "Synthetic reviews" --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run` and note `<new-id>`. Immediately look at the open lane app and confirm that the new folder appears without a restart.
3. Run `transcriber-cli folders rename <new-id> "Synthetic review" --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run`. Immediately look at the open lane app and confirm the new name without a restart.
4. Run `transcriber-cli folders move <new-id> --parent <first-folder> --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run`. Immediately look at the open lane app and confirm that `<new-id>` and `<child-folder>` now have the same parent.
5. Run `transcriber-cli folders reorder <new-id> --before <child-folder> --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run`. Immediately look at the open lane app and confirm that `<new-id>` moves before `<child-folder>` without a restart.
6. Run `transcriber-cli folders file <meeting-1> <meeting-2> --folder <new-id> --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run`. Immediately look at the open lane app and confirm both meeting placements without a restart.
7. Run `transcriber-cli folders create "Synthetic nested" --parent <new-id> --dry-run --db-path "$D" --support-dir "$S"`, then run it without `--dry-run` and note `<child-of-new-id>`. Immediately look at the open lane app and confirm that the new child appears under `<new-id>` without a restart.
8. Run `transcriber-cli folders delete <new-id> --db-path "$D" --support-dir "$S"` and read the list and confirmation command.
9. Run `transcriber-cli folders file <meeting-1> 999999 --folder <new-id> --db-path "$D" --support-dir "$S"` and compare both meetings with step 6.
10. Run the confirmation command from step 8 only after a separate yes. Read the list, both meetings and `<child-of-new-id>`, then immediately look at the open lane app and confirm the same result without a restart.

### Expected Signals

- Step 1: `ok` is true and every folder has `id`, `parentID`, `order`, `depth`, `meetingCount` and `directMeetingCount`.
- Steps 2 to 6: each dry run has `written: false`, no backup and no notice. Each real write has `written: true`, `verified: true`, `before` and `after`, one content-free notice and a mode 0600 backup. No backup contains a meeting title. After each real write, the open lane app shows that write's new folder, name, parent, order or meeting placements without a restart.
- Step 5: only `folder_order` changes in the settings file. Its dated config backup and the folder backup both exist. Other settings keep their exact bytes. The reorder succeeds because `<new-id>` and `<child-folder>` are siblings under `<first-folder>`.
- Step 7: the dry run writes nothing. The real create returns `<child-of-new-id>` with the same backup and verification rules, and the open lane app shows that child under `<new-id>` without a restart.
- Step 8: `confirmationRequired` is true, `written` is false, the payload lists meeting ids and count and each subfolder with its new parent, and the warning says that no meeting and no recording is deleted. The plan names `<child-of-new-id>` with `<first-folder>` as `newParentID`. The store is unchanged and no backup exists.
- Step 9: the unknown meeting exits 3 with a fix, and neither meeting moves.
- Step 10: only `<new-id>` is gone. Both meetings remain and are unfiled, their recording paths are unchanged and `<child-of-new-id>` remains under `<first-folder>`. The open lane app shows the same tree and placements without a restart, and a later settings save keeps the new order.

### Evidence

The verdict and one line of reason. Copy no meeting title, transcript, note text, name, key or real library path.

### Pass/Fail Criteria

- PASS when every command and refusal behaves as above, the delete list precedes a separate confirmation, no meeting or recording is deleted, backups are private and the open app follows without overwriting the new order.
- FAIL when a dry run writes, a list is partial, a refusal changes a row, delete writes before its list and yes, a backup contains a title or is readable by other users, or the app saves its older order over the new one.

### Failure Triage

1. Confirm `S` and `D` name the scratch lane before any write.
2. Read `error.code` and `error.fix` and compare `before` and `after` with `folders list`.
3. Keep every backup path in the evidence. Do not restore over the scratch database while the lane app is open.

---

## 3. TEST EXECUTION

- Run: do the numbered steps once in order on the scratch lane. Judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when the scratch lane or fixture is missing and name the blocker.
- Undo: close the lane app before restoring any scratch backup. Delete only the synthetic scratch folder afterwards.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and run rules |
| [`command-line/folders.md`](../../feature-catalog/command-line/folders.md) | Feature catalog entry with behavior, sources and tests |

---

## 5. SOURCE METADATA

- Group: Command line
- Playbook ID: MUE-272
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `command-line/folders.md`
