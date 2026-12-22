---
title: "MUE-250 -- Microphone bleed filter"
description: "This scenario checks the microphone bleed filter, the transcript line cap and the guarded repair command with invented fixture text."
version: 1.0.0.0
---

# MUE-250 -- Microphone bleed filter

---

## 1. OVERVIEW

This scenario checks that a meeting transcript does not print the far side of a call twice under You, that no line grows past the readability cap, and that a stored transcript can be repaired only after a dry run and a backup.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and selected in Settings.
- Microphone and System Audio access are granted.
- The fixture recordings and audio files below are ready and contain invented sentences only.
- No meeting is recording.

- Feature ID: MUE-250
- Feature Name: Microphone bleed filter
- Scenario Objective: A transcript keeps the local words, drops the repeated call words from the microphone route, caps every line at 600 characters and 90 seconds, and repairs a stored transcript only after a dry run and a backup.
- Exact Prompt: `The far side of my call shows up twice under You and one You line is minutes long. Fix the transcript and let me repair older meetings safely.`

### Exact Command Sequence

1. Open the fixture recording file `transcriber-bleed-fixture.m4a` in QuickTime Player but do not play it yet.
2. Open **Meetings**, press Command-N to start a meeting, and wait for the running timer.
3. Play the fixture through the Mac speakers while reading the local lines of the fixture script aloud.
4. Click **Stop**, wait for **Completed**, and open **Transcript**.
5. Read the You lines and the Speaker lines.
6. Press Command-K and choose **Repair transcript** on the completed meeting.
7. Read the result line and compare the notes with the notes before the repair.
8. Run `transcriber-cli meetings list --limit 5` and note the id of the fixture meeting.
9. Run `transcriber-cli meetings repair-transcript <id> --dry-run`.
10. Run `transcriber-cli meetings repair-transcript <id> --apply --mode filter`.
11. Run the same apply command a second time.

### Expected Signals

- Step 3: the fixture audio is audible from the speakers.
- Step 4: the status shows **Completed** and the transcript opens.
- Step 5: every You line holds only the local script words, and no call sentence appears on a You line; every line is at most 600 characters and 90 seconds long.
- Step 6: the action runs with progress and ends with a kept-versus-dropped count.
- Step 7: the notes are unchanged by the repair.
- Step 9: the JSON prints `ok: true`, `applied: false`, counts, and no backup path.
- Step 10: the JSON prints `applied: true` and a `backup` path, and a sidecar transcript backup exists in the support folder.
- Step 11: the second apply prints `applied: false`, writes no second backup and changes nothing.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the transcript, the repair result and the dry-run counts match the expected signals and the notes stay unchanged.
- FAIL when a call sentence remains on a You line, a line exceeds 600 characters or 90 seconds, the repair runs above 60 percent dropped microphone words without `--force`, or a second apply writes again.

### Failure Triage

1. Check that the fixture played through the Mac speakers and not through headphones.
2. Check that **Filter speaker bleed from mic lines** is on in Settings and the overlap threshold is 0.6.
3. Check that the stored recording is a two-channel capture before trying `--mode recording`.
4. Check the JSON error code and fix field for a refused repair.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when the fixture recording or audio file is not ready and name that blocker.
- Undo: open the fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**; remove only the fixture backup file named by the repair output.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/microphone-bleed-filter.md`](../../feature-catalog/meeting-recording/microphone-bleed-filter.md) | Feature catalog entry with the behavior, the source files and the tests |
| [`meeting-recording/bleed-filter.md`](../../feature-catalog/meeting-recording/bleed-filter.md) | Feature catalog entry under this playbook's label |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-250
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/bleed-filter.md`
