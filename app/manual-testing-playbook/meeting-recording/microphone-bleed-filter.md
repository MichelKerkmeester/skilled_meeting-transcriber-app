---
title: "MUE-251 -- Repair a stored meeting transcript"
description: "This scenario checks the guarded transcript repair command from the microphone bleed filter playbook: dry run, filter mode, sidecar backup and a second apply that changes nothing."
version: 1.0.0.0
---

# MUE-251 -- Repair a stored meeting transcript

---

## 1. OVERVIEW

This scenario checks that a stored transcript with repeated far-side speech under You can be repaired through `transcriber-cli meetings repair-transcript` after a dry run and a backup, without changing the summary or the recording.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and its database is readable.
- A fixture meeting holds an invented transcript with one repeated You line over a matching Speaker line.
- No meeting is recording.

- Feature ID: MUE-251
- Feature Name: Repair a stored meeting transcript
- Scenario Objective: A dry run reports the counts without writing, an apply writes one backup and one transcript change, and a second apply is a no-op.
- Exact Prompt: `Repair the repeated You lines in this fixture meeting transcript without recording it again.`

### Exact Command Sequence

1. Run `transcriber-cli meetings repair-transcript <id> --dry-run`.
2. Read the counts and confirm nothing was written.
3. Run `transcriber-cli meetings repair-transcript <id> --apply --mode filter`.
4. Read the backup path and undo line from the JSON.
5. Run the same apply command a second time.
6. Read the meeting back with `transcriber-cli meetings get <id>`.

### Expected Signals

- Step 1: the JSON prints `ok: true`, `applied: false`, the counts and a null backup.
- Step 3: the JSON prints `applied: true`, a backup path and an undo line, and one sidecar backup exists in the support folder.
- Step 5: the second apply prints `applied: false` and writes no second backup.
- Step 6: the repeated You line is gone, the local You line and the summary are unchanged.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the dry run writes nothing, the apply writes one backup and one transcript change, a second apply is a no-op, and the summary is unchanged.
- FAIL when the dry run writes, the apply writes more than one backup, the summary changes, or a forced drop runs without the operator's yes.

### Failure Triage

1. Check the refusal code and fix field in the JSON error envelope.
2. Check that the fixture transcript holds both a matching Speaker line and a You line.
3. Check that `--mode recording` was not used on a fixture without a two-channel recording.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when the fixture meeting or CLI is not ready and name that blocker.
- Undo: restore the sidecar backup named by the apply output over the fixture transcript, then remove the backup.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/microphone-bleed-filter.md`](../../feature-catalog/meeting-recording/microphone-bleed-filter.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-251
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/microphone-bleed-filter.md`
