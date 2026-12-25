---
title: "MUE-023 -- Parakeet speech backend"
description: "This scenario checks Parakeet speech backend for MUE-023: the Parakeet v3 variant is installed from its card, set active and used to transcribe the fixture audio file."
version: 1.0.0.0
---

# MUE-023 -- Parakeet speech backend

---

## 1. OVERVIEW

This scenario checks that the **Parakeet** row's pane chooses a variant, installs it and makes it the dictation model. It then runs the installed variant over the fixture audio file to see the spoken words come back. The run also reads the **Language** menu in the pane, which is where the writing script is filtered.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- Parakeet Unified is the active dictation model and it is downloaded.
- Parakeet v3 is not downloaded on this Mac.
- The fixture audio file is recorded and saved in your home folder as `fixture-audio.m4a`.
- The Mac has a working internet connection and about 1 GB of free disk space.
- No meeting retranscription and no dictation is running.

- Feature ID: MUE-023
- Feature Name: Parakeet speech backend
- Scenario Objective: The Parakeet v3 variant installs from the **Parakeet** row's pane, becomes the active model with **English** as its language and transcribes the fixture audio file.
- Exact Prompt: `I want to install a Parakeet variant, make it my dictation model and check that it transcribes my audio file.`

### Exact Command Sequence

1. Press Command-comma, click the **Models** tab in the Settings page and choose **Transcription**.
2. Click the **Parakeet** row, open the **Variant** menu in the pane and choose **Parakeet v3**.
3. Open the **Language** menu in the pane, note the choice it holds and choose **English**.
4. Click **Download** in the pane and wait until the download ends.
5. Click **Set active** in the pane.
6. Run `transcriber-cli transcribe ~/fixture-audio.m4a --model parakeet-v3 --format json`.

### Expected Signals

- Step 2: the pane shows the **Parakeet v3** size and description. A **Language** menu appears under **Variant**. The row keeps the state of the variant in use.
- Step 3: the **Language** menu lists **Auto-detect**, **English** and further languages. After the choice the menu reads **English**.
- Step 4: a progress bar runs in the pane, then its **Status** reads **Downloaded**.
- Step 5: the row's chip and the pane's **Status** read **Active**, and the **Set active** button is gone.
- Step 6: the command exits with status 0 and its JSON shows `"model" : "parakeet-v3"` with a transcript that holds words from the script.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card installs **Parakeet v3**, shows it as **Active** with **English** and the command returns a transcript through `parakeet-v3`.
- FAIL when the variant cannot be chosen or **Set active** leaves another model active. It also fails when the command returns an error or an empty transcript.

### Failure Triage

1. Check that **Variant** still reads **Parakeet v3** and the badge reads **Active**.
2. Play the fixture audio file and check that it holds audible speech.
3. Run the command again and read the message under `error` in its JSON.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example there is no fixture audio file at `~/fixture-audio.m4a`.
- Undo: open **Models**, choose **Transcription** and click the **Parakeet** row. With **Parakeet v3** chosen in **Variant**, set **Language** back to the choice you noted. Then choose **Parakeet Unified** in **Variant** and click **Set active**. Then choose **Parakeet v3** again in the **Variant** menu of the pane, click **Delete** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/parakeet-backend.md`](../../feature-catalog/transcription-models/parakeet-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-023
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/parakeet-backend.md`
