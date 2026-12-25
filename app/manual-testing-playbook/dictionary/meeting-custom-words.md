---
title: "MUE-120 -- Dictionary in meeting transcripts"
description: "This scenario checks Dictionary in meeting transcripts for MUE-120: a dictionary word reaches the live captions and the finished transcript of a recorded meeting"
version: 1.0.0.0
---

# MUE-120 -- Dictionary in meeting transcripts

---

## 1. OVERVIEW

This scenario adds one dictionary entry, records the fixture script as a meeting and reads a caption while the recording runs. It then opens the finished transcript and checks that the same words are rewritten there and that the speaker and the time of each line are untouched. Applying the dictionary to meeting text and to live captions is what this fork added, so this is where it shows.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and named in the **Final transcript** row under **Settings** and **Meetings**.
- The **Microphone** and **System Audio** rows under **Settings** and **General** show that access is granted.
- No word in the dictionary is spelled `lantern`.

- Feature ID: MUE-120
- Feature Name: Dictionary in meeting transcripts
- Scenario Objective: A meeting recorded with the entry `lantern` shows `lantern frame` in a live caption and in the finished transcript while the speaker and the time of each line stay where they were.
- Exact Prompt: `I want the words my meetings get wrong fixed in the captions and in the transcript.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `lantern` into the **New word** field, press Tab, type `lantern frame` into the **Write as** field and press Return.
3. Open the Skilled Transcriber menu in the menu bar and choose **Start meeting recording**.
4. In the meeting window that opens, click **Transcript** next to **Notes** (the recording-layout segment, on a wide window the segment whose accessibility title is **Transcript only**), so the window stops showing the notes and shows the live captions.
5. Read part A and part B of the fixture script aloud at a normal pace.
6. Find the caption for the lantern sentence and read it.
7. Click **Stop**, click **Stop and process** in the **Stop recording?** sheet, then wait until the meeting finishes processing.
8. Click **Meetings** in the sidebar, open the meeting you just recorded and click **Transcript** next to **Notes**.

### Expected Signals

- Step 2: a row for `lantern` appears with `lantern frame` in its **Write as** cell.
- Step 4: the window stops showing the notes and shows the live captions.
- Step 5: captions appear in the live view as you speak.
- Step 6: that caption shows a speaker and a time above its text and the text reads `lantern frame` or `lantern frames`.
- Step 7: the header no longer shows **Stop**.
- Step 8: the meeting detail offers **Notes** and **Transcript** and the transcript entry for the lantern sentence reads `lantern frame` or `lantern frames` with its speaker and its time above the text.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the live caption and the finished transcript both read `lantern frame` or `lantern frames` where the audio said the lanterns and each entry keeps its speaker and its time.
- FAIL when either view shows the lantern words as spoken or drops the speaker or the time from an entry.

### Failure Triage

1. Open **Dictionary** and check that the `lantern` row still holds `lantern frame` and reads `85%` in its threshold cell.
2. Check that the recording covers the lantern sentence, because a short or silent capture leaves no line to inspect.
3. Open the meeting media in the app if a recording was kept and compare the spoken word with the transcript line.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: Open the meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**. Then open **Dictionary** and select the `lantern` row, press Control-X and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/meeting-custom-words.md`](../../feature-catalog/dictionary/meeting-custom-words.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-120
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/meeting-custom-words.md`
