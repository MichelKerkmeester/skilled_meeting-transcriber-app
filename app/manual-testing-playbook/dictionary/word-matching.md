---
title: "MUE-123 -- Custom word matching"
description: "This scenario checks Custom word matching for MUE-123: two dictionary entries rewrite the words of a meeting transcript"
version: 1.0.0.0
---

# MUE-123 -- Custom word matching

---

## 1. OVERVIEW

This scenario records the fixture script as a meeting with a one word entry and a two word entry in the dictionary, then reads the finished transcript. The matcher runs on each line of a meeting transcript in this fork, so a line that keeps the spoken spelling shows that the run is missing. Both entries use a replacement that transcription cannot produce by itself, which makes the result easy to judge.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and named in the **Final transcript** row under **Settings** and **Meetings**.
- The **Microphone** and **System Audio** rows under **Settings** and **General** show that access is granted.
- No word in the dictionary is spelled `lantern` and no word is spelled `south path`.

- Feature ID: MUE-123
- Feature Name: Custom word matching
- Scenario Objective: The finished transcript of a meeting recorded with these two entries reads `lantern frame` and `south walk` where the audio said the lanterns and the south path.
- Exact Prompt: `I want my dictionary to fix the same words every time I record a meeting.`

### Exact Command Sequence

1. Click **Dictionary** in the sidebar.
2. Press Shift-Command-N, type `lantern` into the **New word** field, press Tab, type `lantern frame` into the **Write as** field and press Return.
3. Press Shift-Command-N again, type `south path` into the **New word** field, press Tab, type `south walk` into the **Write as** field and press Return.
4. Open the Skilled Transcriber menu in the menu bar and choose **Start meeting recording**.
5. Read part A and part B of the fixture script aloud at a normal pace.
6. Click **Stop**, click **Stop and process** in the **Stop recording?** sheet, then wait until the meeting finishes processing.
7. Click **Meetings** in the sidebar, open the meeting you just recorded and click **Transcript** next to **Notes**.
8. Read the lines that cover the lantern sentences and the question about the path.

### Expected Signals

- Step 3: two new rows appear and the count label in the action bar is two higher than before step 1.
- Step 4: the meeting window opens with a recording control that reads **Stop**.
- Step 6: the header no longer shows **Stop**.
- Step 7: the meeting detail offers **Notes** and **Transcript** above the text.
- Step 8: the line for the lanterns reads `lantern frame` or `lantern frames` and the line that asks about the path reads `south walk`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the transcript reads `lantern frame` or `lantern frames` where the audio said the lanterns and reads `south walk` where the audio said the south path.
- FAIL when a transcript line keeps `lanterns` or `south path` although the audio said those words.

### Failure Triage

1. Check that the transcript holds a line about the lanterns and a line about the path at all, because a missed sentence leaves nothing to compare.
2. Open **Dictionary** and check that both rows still hold their **Write as** text and that their **Match** cells read `85%`.
3. Record the fixture script once more, because one garbled word in a line is enough to miss a match on that line.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: Click **Meetings** in the sidebar, open the meeting you recorded, press Command-K, choose **Delete meeting…** and confirm **Delete**. Then open **Dictionary**, click the `lantern` row, then Command-click the `south path` row, click **Delete…** in the action bar and click **Delete** in the dialog.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/word-matching.md`](../../feature-catalog/dictionary/word-matching.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-123
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/word-matching.md`
