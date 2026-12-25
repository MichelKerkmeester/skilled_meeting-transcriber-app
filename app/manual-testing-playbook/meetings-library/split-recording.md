---
title: "MUE-253 -- Split a stored long recording"
description: "This scenario checks that meetings split prints a dry run, applies one backup and one transaction, refuses unsafe input with a fix sentence and can be undone"
version: 1.0.0.0
---

# MUE-253 -- Split a stored long recording

---

## 1. OVERVIEW

This scenario checks **Split a stored long recording**: `transcriber-cli meetings split` prints the cuts, segment counts, line counts and estimated sizes in a dry run without writing, `--apply` writes one backup and one transaction while keeping the original `.m4a`, a refused call names its fix sentence, and the split can be undone from the backup.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- A fixture meeting with one recording of more than two minutes and at least three transcript lines exists in the library. Note its real Int64 id as ID.
- The same source recording is available to create a second, distinct fixture meeting. It must remain never split until the setup step below records its real Int64 id as COPY.
- Note the fixture recording path shown by `transcriber-cli meetings get ID`.
- No meeting is recording.

- Feature ID: MUE-253
- Feature Name: Split a stored long recording
- Scenario Objective: Dry run writes nothing and matches the apply plan, apply writes one backup, keeps the original audio and moves transcript lines by clock time, and each refusal names its fix sentence.
- Exact Prompt: `I want Skilled Transcriber to split one long recording into the separate meetings it holds.`

### Exact Command Sequence

1. Read the fixture meeting with `transcriber-cli meetings get ID` and note its raw transcript line count, summary and audio path.
2. Run `transcriber-cli meetings split ID --detect-silence --min-silence 30 --dry-run` and read the cuts, segment counts, line counts and estimated sizes.
3. Run `transcriber-cli meetings split ID --detect-silence --min-silence 30 --apply` and read the printed backup path, undo path and segment meeting ids.
4. Run `transcriber-cli meetings split ID --detect-silence --min-silence 30 --apply` a second time and confirm it reports no change.
5. Create a second fixture meeting from the same source recording, wait until it is completed and record its real Int64 meeting ID as COPY. Confirm that this second fixture has never been split.
6. Run `transcriber-cli meetings split COPY --at 00:00:10 --dry-run` on the second fixture and read the refusal with its fix sentence.
7. Run `transcriber-cli meetings split ID --at 00:01:30 --dry-run` on the fixture that step 3 split and read the refusal.
8. Select the second fixture in **Meetings**, press Command-K, choose **Split recording** and confirm. Wait until the notice is gone, choose **Split recording** on the first part again and choose **Undo split**.
9. Restore the library from the printed backup and remove the new segment meetings.

### Expected Signals

- Step 2: the command exits 0, prints the same cuts and segment counts as step 3 and writes nothing.
- Step 3: the command prints one backup path and one undo path, the segment durations rejoin to the original duration, the original `.m4a` still exists, and the original meeting summary is unchanged.
- Step 4: the command reports no change and writes no second backup.
- Step 5: the second fixture is completed, has a different real meeting ID from ID and has never been split.
- Step 6: the command exits with an input refusal and a fix sentence that asks for a longer side or `--force`.
- Step 7: the command exits with an input refusal that names the cuts of the earlier split.
- Step 8: the action reports the kept and moved line counts and leaves the summary untouched. The second time the app asks "Undo the earlier split?" and shows no new cuts, and **Undo split** brings the one meeting back.
- Step 9: the original audio and summary are back and the new rows are removed.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the dry run writes nothing and equals apply, apply writes one backup and keeps the original `.m4a`, a second apply is a no-op, other cuts for a split meeting are refused, a line exactly on a cut lands in the later segment, a re-transcribed meeting keeps lines in every part, a resumed meeting is refused, each refusal names a fix sentence, undo restores the transcript, times and audio and leaves no `.split-backup` copy, notes written in a later part stand at the end of the restored meeting, and a speaker name given in a later part stands on that speaker there.
- FAIL when the dry run writes anything, a part with speech has an empty transcript, the original `.m4a` is deleted, a second apply duplicates rows, a refusal has no fix sentence, or a cut leaves under 60 seconds without `--force`.

### Failure Triage

1. Run `transcriber-cli meetings get ID` and confirm the meeting is completed and the audio path exists.
2. Check `meta.warnings` in the refusal envelope and read the `error.fix` sentence.
3. Check that the fixture meeting is not live, and that its transcript has at least two lines.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no fixture recording is long enough to split.
- Undo: restore the fixture recording from the printed backup copy, set the original row's transcript and summary back from the backup record, and delete the new segment meetings and both fixture meetings with Control-X and **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/split-recording.md`](../../feature-catalog/meetings-library/split-recording.md) | Feature catalog entry with the split behavior, source files and tests |
| [`meeting-detection/call-end-detection.md`](../../feature-catalog/meeting-detection/call-end-detection.md) | Feature catalog entry with the call-end classes and boundary rules |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-253
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/split-recording.md`
