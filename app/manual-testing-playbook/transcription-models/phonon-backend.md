---
title: "MUE-269 -- Phonon-2.5 backend"
description: "This scenario checks Phonon-2.5 backend for MUE-269: the card installs the model, shows the Fermion Research terms line and transcribes the fixture audio file"
version: 1.0.0.0
---

# MUE-269 -- Phonon-2.5 backend

---

## 1. OVERVIEW

This scenario checks that the **Phonon-2.5** card on the **Models** screen installs its model, shows the Fermion Research terms line and returns a transcript of the fixture audio file through the command line. It matters because the card carries its own license attribution, so a card that downloads without showing the terms line would ship a model with no visible license.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open on macOS 15 or later.
- The **Phonon-2.5** card in **Models**, **Transcription** is not downloaded on this Mac.
- Another dictation model is active, so one card shows **Active** in step 1.
- The fixture audio file is recorded and saved in your home folder as `fixture-audio.m4a`.
- The Mac has a working internet connection and about 350 MB of free disk space.
- No meeting retranscription and no dictation is running.

- Feature ID: MUE-269
- Feature Name: Phonon-2.5 backend
- Scenario Objective: The **Phonon-2.5** card installs the model, shows the Fermion Research terms line, becomes the active model and transcribes the fixture audio file.
- Exact Prompt: `I want to install the Phonon-2.5 model, make it my dictation model and check that it transcribes my audio file.`

### Exact Command Sequence

1. Press Command-comma, then click the **Models** tab in the Settings page, choose **Transcription** and note the card that shows **Active**.
2. Find the **Phonon-2.5** card and read its size label and description.
3. Read the Fermion Research terms line under the Size and Status facts, above the **Language** menu and the action buttons.
4. Click **Download** in the pane and wait until the download ends.
5. Click **Set active** in the pane.
6. Run `transcriber-cli transcribe ~/fixture-audio.m4a --model phonon-2.5 --format json`.

### Expected Signals

- Step 2: the card shows the size label **~290 MB** and the description **Compact multilingual transcription in 25 languages.**
- Step 3: the pane shows a terms line that names **Fermion Research**, links to the model page and states **CC BY 4.0**.
- Step 4: a progress bar runs in the pane, then its **Status** reads **Downloaded**.
- Step 5: the row's chip and the pane's **Status** read **Active**, and the **Set active** button is gone.
- Step 6: the command exits with status 0 and its JSON shows `"model" : "phonon-2.5"` with a transcript that holds words from the script.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card shows the **~290 MB** size and the Fermion Research terms line, installs the model, shows it as **Active** and the command returns a transcript through `phonon-2.5`.
- FAIL when the terms line is missing, the card cannot be downloaded or set active or the command returns an error or an empty transcript.

### Failure Triage

1. Check that the Mac runs macOS 15 or later, because the card refuses to load on an older system.
2. Play the fixture audio file and check that it holds audible speech.
3. Run the command again and read the message under `error` in its JSON.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Mac runs an older macOS, so the model refuses to load.
- Undo: click **Set active** on the card you noted in step 1, then find the **Phonon-2.5** card, click **Delete** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/phonon-backend.md`](../../feature-catalog/transcription-models/phonon-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-269
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/phonon-backend.md`
