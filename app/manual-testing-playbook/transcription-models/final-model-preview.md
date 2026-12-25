---
title: "MUE-271 -- Preview of the final model live caption backend"
description: "This scenario checks Preview of the final model live caption backend for MUE-271: the live transcript model menu lists the preview, choosing it shows its line and a final model that cannot preview names the reason."
version: 1.0.0.0
---

# MUE-271 -- Preview of the final model live caption backend

---

## 1. OVERVIEW

This scenario checks the **Preview of the final model** choice of the **Live transcript model** setting in **Settings**, **Meetings**. It matters because this choice writes live text from the model picked for the final transcript, so a menu that hides it or a line that names another effect would send a tester looking for a row that never appears.

---

## 2. SCENARIO CONTRACT

Needs: model-download

Preconditions:
- Skilled Transcriber is installed and open.
- Parakeet Unified is downloaded and is the **Final transcript** model in **Settings**, **Meetings**, so the final model can preview.
- Phonon-2.5 is downloaded on macOS 15 or later, so step 4 can select a final model outside the Parakeet, Whisper and Bodhan families.
- Note the **Live transcript model** and **Final transcript** values in **Settings**, **Meetings** before step 1, so Undo can put them back.

- Feature ID: MUE-271
- Feature Name: Preview of the final model live caption backend
- Scenario Objective: The **Live transcript model** menu lists **Preview of the final model**, choosing it shows the preview line while the final model can preview and the row names the reason when it cannot.
- Exact Prompt: `I want the live meeting text to preview the model I picked for the final transcript, and I want to see when that preview is not available.`

### Exact Command Sequence

1. Press Command-comma, choose **Meetings** and read the rows under **Transcription**.
2. Open the **Live transcript model** menu and read its choices.
3. Choose **Preview of the final model** and read the line under the **Live transcript model** row.
4. Open the **Final transcript** menu, choose **Phonon-2.5** and read the **Live transcript model** row again.

### Expected Signals

- Step 2: the menu lists **Preview of the final model** beside **Off** and the other live models.
- Step 3: the line under the row reads **Previews the selected Parakeet or Whisper model while recording. Completed segments remain authoritative.**
- Step 4: the row carries the reason **Needs a downloaded Parakeet, Whisper or Bodhan final model** and its line reads **Choose Parakeet or Whisper as the final model to enable this preview.**

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the menu lists **Preview of the final model**, choosing it shows the preview line while the final model can preview and the row names the reason when it cannot.
- FAIL when the menu lacks **Preview of the final model**, the line under the row names another effect or the row shows no reason when the final model cannot preview.

### Failure Triage

1. Check that **Final transcript** names a downloaded Parakeet, Whisper or Bodhan model before you judge step 3.
2. Set **Live transcript model** back to **Off**, choose **Preview of the final model** again and read the line under the row.
3. Check in **Models** that the final model reads **Downloaded** or **Active**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Parakeet Unified or Phonon-2.5 is not downloaded, so the available and unavailable paths cannot both be checked.
- Undo: set **Live transcript model** and **Final transcript** back to the values you noted before step 1.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/final-model-preview.md`](../../feature-catalog/transcription-models/final-model-preview.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-271
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/final-model-preview.md`
