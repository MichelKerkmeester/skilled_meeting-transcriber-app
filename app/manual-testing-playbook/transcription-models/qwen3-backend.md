---
title: "MUE-025 -- Qwen3 ASR backend"
description: "This scenario checks Qwen3 ASR backend for MUE-025: the experimental Qwen3 ASR model installs from its card, is set active with automatic language detection and transcribes a dictation longer than 30 seconds through the app's windowed audio path."
version: 1.0.0.0
---

# MUE-025 -- Qwen3 ASR backend

---

## 1. OVERVIEW

This scenario checks the Qwen3 ASR model listed under the **Transcription · Experimental** heading of **Models**. It selects that row, installs the model, sets it active with automatic language detection and reads the fixture script as a dictation longer than 30 seconds. The card, the language menu and the returned transcript are the parts a person can see.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open on macOS 15 or later.
- Parakeet Unified is the active dictation model and it is downloaded.
- The **Qwen3 ASR** row under **Transcription · Experimental** offers **Download** in its pane.
- The **Language** menu on that card shows **Auto-detect**.
- You can read the fixture script aloud for more than 30 seconds.
- Skilled Transcriber has Microphone and Accessibility access.
- The Mac has a working internet connection and about 1.9 GB of free disk space.
- No meeting retranscription and no dictation is running.

- Feature ID: MUE-025
- Feature Name: Qwen3 ASR backend
- Scenario Objective: The **Qwen3 ASR** card installs the model, sets it active with **Auto-detect** and the app returns a transcript of a dictation longer than 30 seconds through `DictationAudioWindow`.
- Exact Prompt: `I want to try the experimental Qwen model, make it my dictation model and check that it transcribes a long dictation.`

### Exact Command Sequence

1. Press Command-comma, then click the **Models** tab in the Settings page.
2. Find the **Qwen3 ASR** row under the **Transcription · Experimental** heading and click it.
3. Open the **Language** menu in the pane, read its entries and close it.
4. Click **Download** in the pane and wait until the row's chip changes.
5. Click **Set active**.
6. Open TextEdit, click in a new document, hold the dictation shortcut and read the fixture script aloud for more than 30 seconds. Release the shortcut and wait for the insertion.

### Expected Signals

- Step 2: the pane shows the **Qwen3 ASR** card with **Alibaba · Transcription · experimental · on this Mac** under its name.
- Step 3: the menu lists **Auto-detect** as the current choice, next to the languages the model offers.
- Step 4: the chip counts up in percent with a progress bar in the pane, then reads **Downloaded**. The first run can take about half a minute before the chip changes.
- Step 5: the chip reads **Active** and the **Set active** button is gone.
- Step 6: the insertion holds words from across the full script and the app reports no audio-length error. `DictationAudioWindow` sends audio above the 30-second maximum in 28-second windows.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card installs the model, shows it as **Active** with **Auto-detect** and the app returns a transcript of the long dictation through its windowed audio path.
- FAIL when the section stays closed or the model cannot be set active. It also fails when the dictation reports an audio-length error, returns an empty insertion or loses words at a window seam.

### Failure Triage

1. Check that **Language** still reads **Auto-detect** and the badge reads **Active**.
2. Check that the dictation lasted more than 30 seconds and that the microphone heard the full script.
3. Repeat the dictation and check whether words are missing or repeated at a window seam.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the Mac runs a macOS older than 15, so the **Qwen3 ASR** card never shows.
- Undo: delete the new dictation from **Dictations**. Click the **Parakeet** row, choose **Parakeet Unified** in the **Variant** menu of the pane and click **Set active**, then click the **Qwen3 ASR** row, click **Delete** in the pane and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/qwen3-backend.md`](../../feature-catalog/transcription-models/qwen3-backend.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-025
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/qwen3-backend.md`
