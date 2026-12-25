---
title: "MUE-270 -- Parakeet Live live caption model"
description: "This scenario checks Parakeet Live live caption model for MUE-270: the default live caption card installs, sets active and transcribes through the CLI"
version: 1.0.0.0
---

# MUE-270 -- Parakeet Live live caption model

---

## 1. OVERVIEW

This scenario checks the **Parakeet Live** card under **Live meetings**, the **Set active** action that makes it the live caption backend and the command line path that accepts it as `parakeet-eou-320ms`. It matters because this card is the default live caption backend, so a card that cannot be set active would leave every meeting without live text.

---

## 2. SCENARIO CONTRACT

Needs: model-download, recording

Preconditions:
- Skilled Transcriber is installed and open.
- The **Parakeet Live** card in **Models**, **Live meetings** is not downloaded on this Mac.
- A fixture audio file of the fixture script is saved in a folder you choose.
- The Mac has a working internet connection and about 1 GB of free disk space.
- The command line tool is available as the root playbook describes.
- Note the **Live transcript model** value in **Settings**, **Meetings** before step 1, so Undo can put it back.

- Feature ID: MUE-270
- Feature Name: Parakeet Live live caption model
- Scenario Objective: The **Parakeet Live** card installs the model, **Set active** makes it the live caption backend and the command returns a transcript through `parakeet-eou-320ms`.
- Exact Prompt: `I want to install the Parakeet Live model, make it my live caption model and check that the command line accepts it.`

### Exact Command Sequence

1. Press Command-comma, then click the **Models** tab in the Settings page, open the **All categories** chip right of the search field and choose **Live meetings**.
2. Find the **Parakeet Live** row, read its size label and click the row to read the pane.
3. Click **Download** in the pane and wait until the download ends.
4. Click **Set active** in the pane.
5. Open **Settings**, choose **Meetings** and read the rows under **Transcription**.
6. Run `transcriber-cli transcribe <fixture audio file> --model parakeet-eou-320ms --format json`.

### Expected Signals

- Step 2: the row shows the size label **~430 MB** and the pane reads **Fast English captions during meetings. This is a preview. Your meeting model creates the transcript you keep.**
- Step 3: a progress bar runs in the pane, then its **Status** reads **Downloaded**.
- Step 4: the row's chip reads **Active** and the **Set active** button is gone.
- Step 5: **Live transcript model** names **Parakeet Live** and its line reads **Adds a low-latency preview.**
- Step 6: the command exits with status 0 and its JSON holds `"model": "parakeet-eou-320ms"` and a `transcript` with words.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card shows the **~430 MB** size, installs the model, **Set active** makes it the live caption backend and the command returns a non-empty transcript through `parakeet-eou-320ms`.
- FAIL when the card cannot be downloaded, **Set active** leaves another backend active, Settings names another live caption model or the command reports another model name or an empty transcript.

### Failure Triage

1. Leave **Models** and return to **Live meetings**, then check the card still shows **Active**.
2. Open **Settings**, **Meetings** and check that **Live transcript model** names **Parakeet Live**.
3. Run the same command again and read its `warnings` list before judging the exit status.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Mac has no working internet connection or has insufficient free disk space, so the download cannot finish.
- Undo: set **Live transcript model** back to the value you noted before step 1, then open **Models**, choose **Live meetings**, find the **Parakeet Live** card, click **Delete** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/parakeet-live-backend.md`](../../feature-catalog/transcription-models/parakeet-live-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-270
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/parakeet-live-backend.md`
