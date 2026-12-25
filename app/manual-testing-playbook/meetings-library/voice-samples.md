---
title: "MUE-218 -- Voice samples of a person"
description: "This scenario checks Voice samples of a person for MUE-218: a name confirmed on a speaker label becomes one stored sample, which opens with its meeting, plays its part of the kept recording and goes when the delete is confirmed."
version: 1.0.0.0
---

# MUE-218 -- Voice samples of a person

---

## 1. OVERVIEW

This scenario checks the samples a person collects on the **People** page. A name confirmed in a transcript row's speaker column stores that speaker as one sample. The person row then opens the sample with its meeting, length and date. When a person has more than one sample, **Play a sample…** lists the choices. **Delete a sample** lists samples by meeting, date and length. It matters because the samples are the only place where a user can hear the voice the app keeps and remove one sample without touching the meeting.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- **Remember voices** is on in **Settings**, under **Meetings**, in **Transcription**. The **Speaker names** row on **People** links there. Note your value first, because a sample is kept only while it is on.
- A fixture audio file of the fixture script exists in a folder you choose. Part A and part B are read by two different people, so the file holds two voices.
- A meeting transcription model is downloaded and selected in Settings.
- `Captain Teasel` and `Doctor Bramble` hold no stored sample. The **Voices** list on the **People** page has no row for either name.

- Feature ID: MUE-218
- Feature Name: Voice samples of a person
- Scenario Objective: A confirmed name stores one sample that opens with its meeting, plays its part of the kept recording and goes when **Delete sample** is confirmed.
- Exact Prompt: `I want to hear the voice my Mac kept for a person and remove that sample when I no longer need it.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar, press Command-K and choose **Import audio file…**.
2. In the panel titled **Import Audio File for Transcription**, choose the fixture audio file and click Open.
3. Press Shift-Command-P for **Edit people…**, choose **Add person** then **Enter a name…**, type `Captain Teasel` and click **Add**.
4. Click `Captain Teasel` in the meeting header, choose **Add person** then **Enter a name…**, type `Doctor Bramble` and click **Add**.
5. Click the `Speaker 1` avatar or name in a transcript row's speaker column, then pick `Captain Teasel` in **Search people** through the shared action panel.
6. Click the `Speaker 2` avatar or name in a transcript row's speaker column, then pick `Doctor Bramble` in **Search people** through the shared action panel.
7. Click **People** in the sidebar, then click the `Captain Teasel` row under **Voices**.
8. Click the play button in the **Voice** column of that row.
9. Press Command-K, choose **Delete a sample**, read the sample listed by meeting, date and length, choose it, then click **Delete sample**.

### Expected Signals

- Step 1: the action panel lists **Import audio file…**.
- Step 2: the **Meetings** page shows **Starting**, then the new meeting opens with **Notes** selected. Click **Transcript** to see lines that carry `Speaker 1` and `Speaker 2`.
- Step 3: Shift-Command-P opens a popover headed **People**. Choosing **Enter a name…** opens an alert titled **Add person** with a **Name** field. After **Add**, the header shows `Captain Teasel`.
- Step 4: the header shows `Captain Teasel +1`.
- Step 5: the avatar or name opens the shared action panel with the query label **Search people** and the placeholder **Search people…**. The panel lists both names. After the choice, the speaker column reads `Captain Teasel`.
- Step 6: every `Speaker 2` speaker column reads `Doctor Bramble`.
- Step 7: **Voices** lists `Captain Teasel` and `Doctor Bramble`, each with **1** under **Meetings**, a day under **Last met** and a play button, the sample drawn as bars and **1 sample** under **Voice**. The `Captain Teasel` row is selected.
- Step 8: the play button turns into a stop button, the Mac plays the stored part of that meeting, then the sound stops and the play button returns.
- Step 9: **Delete a sample** lists the sample by meeting, date and length. The chosen sample opens a dialog titled **Delete this voice sample?** that says **The meeting and its transcript stay as they are.** and offers **Delete sample** and **Cancel**. After **Delete sample** **Voices** no longer holds `Captain Teasel`, still holds `Doctor Bramble`, and `Doctor Bramble` is selected.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the row shows the sample count and a play button, the play control plays that part of the recording and **Delete sample** removes the sample and returns to **Voices** without that person. The meeting keeps its transcript and `Captain Teasel` still stands on its `Speaker 1` line.
- FAIL when no sample appears after a confirmed name. Also fail when the row says the recording is not kept or **Delete sample** leaves the row in place. Fail too when a note reads **That sample could not be deleted.**

### Failure Triage

1. Check **Remember voices** in **Settings**, under **Meetings**. With it off no sample is kept, so a confirmed name leaves nothing to open.
2. Check that the transcript carries `Speaker 1` and `Speaker 2`. A file that the diarizer hears as one voice gives one label. The avatar or name of a numbered speaker opens **Search people**.
3. Check that the name shows in the speaker column after the shared action panel closes, since the sample belongs to that confirmed name. A label that never took the name stores no sample for the person.
4. Check the speech length on the sample row. A label with a second or two of speech still stores a sample, but it is a weak match for later meetings.
5. Check that the meeting still shows its audio player under the title. A meeting without the kept recording cannot play the sample.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: on the **People** screen select `Doctor Bramble`, press Control-X for **Forget voice…** and click **Forget voice**. Do the same for `Captain Teasel` if the row is still there. Then delete the imported fixture meeting with **Delete meeting…** in the Command-K panel and **Delete** and set **Remember voices** back to your value.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/voice-samples.md`](../../feature-catalog/meetings-library/voice-samples.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-218
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/voice-samples.md`
