---
title: "MUE-209 -- Voice memory"
description: "This scenario checks Voice memory for MUE-209: the Remember voices switch keeps one voice sample per speaker of an imported meeting and a second import of the same file adds none while the switch is off."
version: 1.0.0.0
---

# MUE-209 -- Voice memory

---

## 1. OVERVIEW

This scenario checks the **Remember voices** switch with an audio file that holds two voices. The first import stores one voice sample per speaker label, and naming those labels puts the samples on the fixture people. The run then turns the switch off and imports the same file again, which must add no sample. It matters because this switch alone decides whether the voices of a meeting stay on this Mac.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- **Remember voices** is on. It sits in **Settings** under **Meetings** in the **Transcription** section, and **People** links to it from **Speaker names**.
- A meeting transcription model is downloaded.
- A fixture audio file exists in a folder you choose. One person reads part A and a second person reads part B, so the file holds two voices.
- `Captain Teasel` and `Doctor Bramble` exist as people. **People** lists only people who already hold a voice sample, so add both with **Edit people…** (Shift-Command-P) in the imported meeting that step 2 opens.
- Neither person holds a voice sample. If one does, select the person's row on **People**, right-click it (or press Command-K), choose **Delete a sample**, pick the sample row titled `<meeting title>, <day> · <length>` in its submenu and confirm **Delete this voice sample?** with the **Delete sample** button.
- No meeting is recording and no model download is running.

- Feature ID: MUE-209
- Feature Name: Voice memory
- Scenario Objective: The first imported meeting keeps one voice sample for each named speaker and a second import of the same file with the switch off adds no sample.
- Exact Prompt: `I want Skilled Transcriber to remember the voices of my meetings so it can recognize the people who spoke later.`

### Exact Command Sequence

1. Open **Settings**, choose **Meetings** and read the **Remember voices** row in the **Transcription** section.
2. Click **Meetings** in the sidebar, press Command-K, choose **Import audio file…**, pick the fixture audio file in the panel titled **Import Audio File for Transcription** and click Open.
3. Wait for the new meeting to open, click **Transcript** and read the labels above the lines.
4. Click the `Speaker 1` label, then type `Teasel` in **Search people** and click the `Captain Teasel` row.
5. Click the `Speaker 2` label, then type `Bramble` in **Search people** and click the `Doctor Bramble` row.
6. Click **People** in the sidebar and read the **Voices** section.
7. Play the sample from the `Captain Teasel` row: click the play button in its **Voice** cell, press Space with the row selected, or choose **Play sample** in its Command-K panel.
8. Click the scope menu right of the search field and choose **Everyone**, then open **Settings**, choose **Meetings** and turn **Remember voices** off.
9. Click **Meetings** in the sidebar, press Command-K, choose **Import audio file…**, pick the same fixture audio file and click Open.
10. Click **People** in the sidebar and read the **Voices** section.

### Expected Signals

- Step 1: the **Transcription** section holds a **Remember voices** row, its description reads "Keeps one voice sample per speaker on this Mac to recognize people later." and the switch is on.
- Step 2: the panel closes and the **Meetings** page shows a **Starting** banner.
- Step 3: the lines carry numbered labels, and `Speaker 1` and `Speaker 2` sit above them.
- Step 4: a popover headed **Who is Speaker 1?** opens with a **Search people** field, and the label then reads `Captain Teasel`.
- Step 5: a popover headed **Who is Speaker 2?** opens in the same way and the label then reads `Doctor Bramble`.
- Step 6: **Voices** lists `Captain Teasel` and `Doctor Bramble`, each row's **Meetings** column shows the count as a bare number, its **Voice** cell shows the play button, the sample bars and "1 sample", and a date sits in the **Last met** column. The page shows no **Unnamed voices** section.
- Step 7: the sample plays from the row and no sample page opens, because a **Play a sample…** page with one row per sample appears only for a person with more than one sample.
- Step 8: **Voices** keeps its two rows and the **Remember voices** switch turns off.
- Step 9: the second meeting opens and its **Transcript** again carries `Speaker 1` and `Speaker 2`.
- Step 10: **Voices** still reads "1 sample" on both rows and the page shows no **Unnamed voices** section.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the first import keeps one voice sample for each named speaker and the second import with the switch off adds no sample and no unnamed voice.
- FAIL when the **Remember voices** row is missing, when a named speaker of the first import holds no sample or when the second import adds a sample or an unnamed voice while the switch is off.

### Failure Triage

1. Check the **Remember voices** switch before each import, because that switch alone decides whether a sample is kept.
2. Select the person's row on **People** and read its **Voice** cell. A kept sample shows the play button, the sample bars and the count "1 sample", and only a confirmed sample can name a voice later.
3. Read the two parts as two different people with a pause between the parts if the transcript carries no label at all, since a file the app hears as one voice keeps no labels.
4. Check that the named label held enough speech. A label of a few seconds may keep no usable sample, and the app names a speaker from a stored voice only when that sample came from a label with at least ten seconds of speech.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no fixture audio file with two voices is ready.
- Undo: turn **Remember voices** back on, then open each imported meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**. Deleting a meeting drops the voice samples it stored, so the two fixture samples go with their meetings. Leave every other voice on **People** alone and do not use **Forget voice…** or **Forget all voices…**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/voice-memory.md`](../../feature-catalog/meeting-recording/voice-memory.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-209
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/voice-memory.md`
