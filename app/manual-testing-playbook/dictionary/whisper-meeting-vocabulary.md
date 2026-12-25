---
title: "MUE-121 -- Dictionary replacement after Whisper meetings"
description: "This scenario checks Dictionary replacement after Whisper meetings for MUE-121: a dictionary entry replaces the fixture product spelling after transcription"
version: 1.0.0.0
---

# MUE-121 -- Dictionary replacement after Whisper meetings

---

## 1. OVERVIEW

This scenario sets a Whisper model as the meeting model, adds a dictionary entry that turns the misspelled product name into the real one and records the fixture script. It checks only the replacement that runs after transcription. Transcript spelling cannot prove that the vocabulary prompt reached the model, so this scenario does not pass or fail that prompt. The automated meeting vocabulary tests cover prompt tokens separately.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- The **Whisper Small Multilingual** model is downloaded on the **Models** page.
- The **Live transcript model** row under **Settings** and **Meetings** shows **Off**.
- No word in the dictionary is spelled `vel more`.
- The **Microphone** and **System Audio** rows under **Settings** and **General** show that access is granted.

- Feature ID: MUE-121
- Feature Name: Dictionary replacement after Whisper meetings
- Scenario Objective: A meeting recorded with a Whisper meeting model and the entry `vel more` in the dictionary spells the product `Velmoor` after post-transcription replacement.
- Exact Prompt: `I want my dictionary to fix product names after a Whisper meeting is transcribed.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, choose **Meetings** and read the model named in the **Final transcript** row.
2. Choose **Whisper Small Multilingual** in the **Final transcript** row.
3. Click **Dictionary** in the sidebar, press Shift-Command-N, type `vel more` into the **New word** field, press Tab, type `Velmoor` into the **Write as** field and press Return.
4. Open the Skilled Transcriber menu in the menu bar and choose **Start meeting recording**.
5. Read part A and part B of the fixture script aloud at a normal pace. Click **Stop**, click **Stop and process** in the **Stop recording?** sheet, then wait until the meeting finishes processing.
6. Click **Meetings** in the sidebar, open the meeting you just recorded and click **Transcript** next to **Notes**.
7. Read the lines that mention the product.

### Expected Signals

- Step 2: the **Final transcript** row shows **Whisper Small Multilingual**.
- Step 3: a row for `vel more` appears with `Velmoor` in its **Write as** cell.
- Step 4: the meeting window opens with a recording control that reads **Stop**.
- Step 5: the header no longer shows **Stop**.
- Step 6: the meeting detail offers **Notes** and **Transcript** above the text.
- Step 7: every line that mentions the product spells it `Velmoor`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when post-transcription replacement leaves the product `Velmoor` in every line that mentions it. This verdict does not assess vocabulary prompt tokens.
- FAIL when the transcript spells the product in another way, such as `vel more`.

### Failure Triage

1. Read the **Final transcript** row again, because a model chosen after a recording started never reaches the meeting that is already running.
2. Read the fixture script once more and check that the product name was spoken clearly.
3. Record the script once more with the same settings, because one unclear minute of audio can hide the term from the model.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Whisper model is downloaded, so the **Final transcript** row offers no Whisper choice.
- Undo: Open the meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**. Then open **Dictionary** and select the `vel more` row, press Control-X and click **Delete** in the dialog. Set **Final transcript** back to the model you read in step 1.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictionary/whisper-meeting-vocabulary.md`](../../feature-catalog/dictionary/whisper-meeting-vocabulary.md) | Feature catalog entry with the prompt behavior, the source files and the tests |
| [`meeting-vocabulary-tests.swift`](../../native/tests/transcriber-tests/meeting-vocabulary-tests.swift) | Automated coverage for vocabulary prompt tokens, kept separate from this replacement scenario |

---

## 5. SOURCE METADATA

- Group: Dictionary
- Playbook ID: MUE-121
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictionary/whisper-meeting-vocabulary.md`
