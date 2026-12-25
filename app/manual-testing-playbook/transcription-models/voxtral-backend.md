---
title: "MUE-246 -- Voxtral backend"
description: "This scenario checks Voxtral backend for MUE-246: the experimental Voxtral Mini model installs from its card, becomes the Final transcript model and re-transcribes the fixture recording."
version: 1.0.0.0
---

# MUE-246 -- Voxtral backend

---

## 1. OVERVIEW

This scenario checks the "Voxtral Mini" model listed under the **Transcription · Experimental** heading of **Models**. It selects that row, installs the model, sets it as the **Final transcript** model and re-transcribes the fixture recording. The card, the settings row and the returned transcript are the parts a person can see.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open on macOS 15 or later.
- Parakeet Unified is the active dictation model and it is downloaded.
- The **Voxtral Mini** row under **Transcription · Experimental** offers **Download** in its pane.
- The MLX shader library is present: `mlx.metallib` sits in `~/.cache/transcriber/models/mlx-speech/`.
- **Save meeting recording** in **Settings** under **Meetings** is set to **Always**, and the fixture recording kept its audio.
- The fixture recording of the fixture script is completed in **Meetings**.
- The Mac has a working internet connection and about 3.8 GB of free disk space.
- The current **Final transcript** value in **Settings**, **Meetings** is noted before step 4.
- No meeting retranscription and no dictation is running.

- Feature ID: MUE-246
- Feature Name: Voxtral backend
- Scenario Objective: The **Voxtral Mini** card installs the model, the **Final transcript** menu takes it and the re-transcription returns a transcript of the fixture recording.
- Exact Prompt: `I want to try the experimental Voxtral model on a finished meeting and check the transcript it writes.`

### Exact Command Sequence

1. Press Command-comma, then click the **Models** tab in the Settings page.
2. Find the **Voxtral Mini** row under the **Transcription · Experimental** heading and click it.
3. Click **Download** in the pane and wait until the row's chip changes.
4. Open Settings, choose **Meetings** and pick **Voxtral Mini** in the **Final transcript** menu.
5. Click **Meetings** in the sidebar, open the fixture recording and click **Re-transcribe** in the meeting header.
6. Choose **Voxtral Mini** in the menu and click **Re-transcribe** in the dialog.
7. Watch the strip below the header and wait until it reads **Re-transcription complete**.
8. Click **Transcript** above the text and read the transcript.

### Expected Signals

- Step 2: the row shows `~3.2 GB`, and the pane shows the **Voxtral Mini** card with **Mistral AI · Transcription · experimental · on this Mac** under its name.
- Step 3: the chip counts up in percent with a progress bar in the pane, then reads **Downloaded**. The first run can take several minutes.
- Step 4: the **Final transcript** row reads **Voxtral Mini**.
- Step 5: the **Re-transcribe** menu lists **Voxtral Mini**.
- Step 6: a dialog titled **Re-transcribe saved recording?** opens, the confirm closes it and the strip reads **Preparing model…** with a **Cancel** button.
- Step 7: the strip reads **Re-transcription complete** and offers **Dismiss**.
- Step 8: the transcript holds words from the fixture script. Its opening line may be missing, because Voxtral dropped the first sentence of an English sample in two of two runs.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card installs the model, the **Final transcript** row reads **Voxtral Mini**, the run ends with **Re-transcription complete** and the transcript holds words from the script.
- FAIL when the card cannot install the model, the **Final transcript** menu lacks it, the run ends with an error or the transcript is empty. A run that shows the shader message while `mlx.metallib` is present also fails.

### Failure Triage

1. Check that `mlx.metallib` sits in `~/.cache/transcriber/models/mlx-speech/` or that `TRANSCRIBER_MLX_METALLIB` names a file. Its absence is a skip, not a failure.
2. Check **Models** for the **Voxtral Mini** card and its **Downloaded** badge.
3. Check the strip message. A shader message with the library present points to a library that does not match MLX 0.32.
4. Check that the fixture recording kept its audio and play it to hear speech.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example `mlx.metallib` does not sit in `~/.cache/transcriber/models/mlx-speech/` and `TRANSCRIBER_MLX_METALLIB` names no file, so both MLX models refuse with the shader message.
- Undo: restore the **Final transcript** value you noted before step 4. Delete the fixture meeting and recording and any export they produced. Then click the **Voxtral Mini** row under **Transcription · Experimental**, click **Delete** in the pane and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/voxtral-backend.md`](../../feature-catalog/transcription-models/voxtral-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-246
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/voxtral-backend.md`
