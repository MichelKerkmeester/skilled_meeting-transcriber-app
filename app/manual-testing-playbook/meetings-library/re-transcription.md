---
title: "MUE-088 -- Re-transcribe a recording"
description: "This scenario checks Re-transcribe a recording for MUE-088: a downloaded meeting model reads the saved audio again, the new transcript carries the dictionary spelling, and a two-channel recording keeps each side apart."
version: 1.0.0.0
---

# MUE-088 -- Re-transcribe a recording

---

## 1. OVERVIEW

This scenario checks re-transcription of a completed meeting. It runs the saved audio through a downloaded meeting model, follows the progress strip and reads the new transcript, where the dictionary spelling must appear. It matters because the dictionary terms must reach the model as hints and be applied to the text it returns, even when the notes cannot be regenerated. In a two-channel recording each side is transcribed on its own, so the microphone lines read **You** or **Local speaker N** and the system lines read **Speaker N**.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- **Save meeting recording** in **Settings** under **Meetings** is set to **Always**. The default is **Never**, and a new transcription needs the saved audio. Note your value first.
- A fixture recording of the fixture script exists in **Meetings**, it is completed and it kept its audio. Record the fixture script through the app after the setting above if the library has none.
- A meeting transcription model is downloaded in **Models**.
- The fixture recording is a two-channel WAV, as a recording made with the default **WAV (lossless)** format is. An older one-channel recording takes the mixed path and still passes the product name check.
- **Dictionary** holds an entry whose **Heard as** is `vel more` and whose **Write as** is `Velmoor`.

- Feature ID: MUE-088
- Feature Name: Re-transcribe a recording
- Scenario Objective: A confirmed re-transcription ends with the new transcript saved and the product name spelled `Velmoor`.
- Exact Prompt: `I want to run my saved recording through the model again so the transcript spells the product name right.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and open the fixture recording.
2. Click **Transcript** and read how the transcript spells the product name.
3. Press Command-K, choose Re-transcribe and choose the downloaded meeting model.
4. Click **Re-transcribe** in the dialog.
5. Watch the strip below the header while it runs.
6. Wait until the strip reads **Re-transcription complete**.
7. Read the product name in the transcript again.
8. Read the speaker labels in the transcript. The microphone lines read **You**, or **Local speaker N** when the room held several voices, and the system lines read **Speaker N**.

### Expected Signals

- Step 3: the action-panel page lists the meeting models, with the current model marked. A model that is not downloaded offers **Download**. Choosing the downloaded model opens the confirmation dialog.
- Step 4: the dialog titled **Re-transcribe saved recording?** has a **Re-transcribe** button and a **Cancel** button. After the click the dialog closes and the strip reads **Preparing model…** with a **Cancel** button.
- Step 5: the strip shows a growing percentage and the first words of the new text.
- Step 6: the strip reads **Re-transcription complete** and offers **Dismiss**.
- Step 7: the transcript spells the product `Velmoor`.
- Step 8: the local side reads **You**, or **Local speaker N** when the room held several voices, and the remote side reads **Speaker N**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the run ends with **Re-transcription complete**, the new transcript spells the product `Velmoor`, and a two-channel recording keeps the local and remote lines apart.
- FAIL when Command-K offers no **Re-transcribe** action or model page, or the run never reaches **Re-transcription complete**, or the finished transcript still spells the product `vel more`, or every line reads one mixed speaker.

### Failure Triage

1. Check **Models** for a downloaded meeting transcription model.
2. If the strip stays at **Re-summarizing…**, check the meeting summary backend in **Settings**.
3. Check **Dictionary** for the `vel more` entry and its **Write as** value.
4. Check the saved recording with `afinfo`. A one-channel file takes the mixed path and reads every line as one speaker.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: click **Dismiss** on the strip, remove the `vel more` entry from **Dictionary** if you added it, then delete the fixture recording with **Delete meeting…** in the Command-K panel and set **Save meeting recording** back to your value.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/re-transcription.md`](../../feature-catalog/meetings-library/re-transcription.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-088
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/re-transcription.md`
