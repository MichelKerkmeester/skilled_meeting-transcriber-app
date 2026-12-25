---
title: "MUE-250 -- Microphone bleed filter"
description: "This scenario checks the microphone bleed filter, the transcript line cap and the guarded repair command with invented fixture text."
version: 1.0.0.0
---

# MUE-250 -- Microphone bleed filter

---

## 1. OVERVIEW

This scenario checks that a meeting transcript does not print the far side of a call twice under You and that no line grows past the readability cap. It uses two fixture meetings. The app repair runs on the first meeting through `repairMeetingTranscript`, which supplies `apply: true` with no app dry run. The CLI dry run, apply and reapply run on a separate untouched meeting, so the dry-run-before-backup objective belongs only to that CLI sequence. The repair leaves the summary and the recording unchanged.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and selected in Settings.
- Microphone and System Audio access are granted.
- `transcriber-bleed-fixture.m4a` and the local fixture script are ready for the app recording and contain invented sentences only.
- A separate untouched fixture meeting holds an invented repeated You line and has not been repaired. It is reserved for the CLI sequence.
- No meeting is recording.

- Feature ID: MUE-250
- Feature Name: Microphone bleed filter
- Scenario Objective: The app recording keeps local words, drops repeated call words from the microphone route and caps every line at 600 characters and 90 seconds. App repair applies immediately. A separate untouched fixture meeting then proves the CLI dry run, one backed-up apply and a no-op reapply.
- Exact Prompt: `The far side of my call shows up twice under You and one You line is minutes long. Fix the transcript and let me repair older meetings safely.`

### Exact Command Sequence

1. Open the fixture recording file `transcriber-bleed-fixture.m4a` in QuickTime Player but do not play it yet.
2. Open **Meetings**, press Command-N to start a meeting, and wait for the running timer.
3. Play the fixture through the Mac speakers while reading the local lines of the fixture script aloud.
4. Click **Stop**, wait for **Completed**, and open **Transcript**.
5. Read the You lines and the Speaker lines.
6. Press Command-K and choose **Repair transcript** on the completed meeting.
7. Read the result line and compare the notes with the notes before the repair.
8. Run `transcriber-cli meetings list --limit 5` and note the id of the separate untouched fixture meeting, not the meeting repaired in step 6.
9. Run `transcriber-cli meetings repair-transcript <id> --dry-run`.
10. Run `transcriber-cli meetings repair-transcript <id> --apply --mode filter`.
11. Run the same apply command a second time.

### Expected Signals

- Step 3: the fixture audio is audible from the speakers.
- Step 4: the status shows **Completed** and the transcript opens.
- Step 5: every You line holds only the local script words and no call sentence appears on a You line. Every line is at most 600 characters and 90 seconds long.
- Step 6: the app action runs with progress and ends with a kept-versus-dropped count. `repairMeetingTranscript` supplies `apply: true` and offers no app dry run.
- Step 7: the notes are unchanged by the repair.
- Step 9: the JSON prints `ok: true`, `applied: false` and counts, with no backup path.
- Step 10: the JSON prints `applied: true` and a `backup` path. A sidecar transcript backup exists in the support folder.
- Step 11: the second apply on the now unchanged transcript prints `applied: false`, writes no second backup and changes nothing. An already unchanged transcript never reports `applied: true` or a new backup.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the app recording and its immediate repair match the expected signals, the notes and recording stay unchanged and the separate untouched meeting proves the CLI dry run, one backed-up apply and no-op reapply.
- FAIL when a call sentence remains on a You line, a line exceeds 600 characters or 90 seconds, the repair runs above 60 percent dropped microphone words without `--force`, the CLI sequence uses the app-repaired meeting or a second apply writes again.

### Failure Triage

1. Check that the fixture played through the Mac speakers and not through headphones.
2. Check that **Filter speaker bleed from mic lines** is on in Settings and the overlap threshold is 0.6.
3. Check that the stored recording is a two-channel capture before trying `--mode recording`.
4. Check the JSON error code and fix field for a refused repair.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when the app fixture or the separate untouched CLI fixture meeting is not ready and name that blocker.
- Undo: open each fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**. Remove only the fixture backup file named by the repair output.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/microphone-bleed-filter.md`](../../feature-catalog/meeting-recording/microphone-bleed-filter.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-250
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/microphone-bleed-filter.md`
