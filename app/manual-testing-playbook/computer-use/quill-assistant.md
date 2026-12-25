---
title: "MUE-159 -- Quill assistant window"
description: "This scenario checks Quill assistant window for MUE-159: a spoken question opens the Quill panel at the top of the screen with the answer, a Copy button and a Follow up button."
version: 1.0.0.0
---

# MUE-159 -- Quill assistant window

---

## 1. OVERVIEW

This scenario checks the Quill panel that opens at the top of the screen after a spoken question together with the three controls at its foot. It runs with no text field focused, so the only thing Quill can do with the request is answer it, which keeps the panel the whole subject. The spoken question appears above the answer only when the instruction preview finished in time, so a missing caption alone is not a failure here.


Design review note: the floating surface scenario checks the approved copy and states from the design review wave: the labelled New conversation control.
---

## 2. SCENARIO CONTRACT

Needs: model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A Gemma 4 model is downloaded on the **Models** page and a dictation model is downloaded and selected.
- **Rewrite selected text** is on in the **Quill** section of **Settings** under **Experimental**.
- **Microphone** and **Accessibility** are granted for Skilled Transcriber in System Settings.
- Skilled Transcriber is not recording a meeting or a dictation.

- Feature ID: MUE-159
- Feature Name: Quill assistant window
- Scenario Objective: One spoken question opens the **Quill** panel with the answer, **Copy** turns into **Copied**, **Follow up** starts a second turn whose answer replaces the earlier one and the pen button closes the panel.
- Exact Prompt: `I want to ask my Mac a question out loud and read the answer in a small window on screen.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, choose **Experimental** and check that the switch in the **Rewrite selected text** row is on.
2. Click **Shortcuts** in the sidebar and note the key shown on the **Hold to edit with Quill** row.
3. Click once on the desktop so that no text field has focus.
4. Hold the Quill key, say `greet me in one short line` and release the key.
5. Wait for the panel at the top of the screen and read it.
6. Click **Copy** in the panel.
7. Click **Follow up**, say `add the word lantern to that line` and press the Quill key once to stop.
8. Read the new panel and then click the pen button whose help reads **New conversation**.

### Expected Signals

- Step 4: the indicator names **Quill** and shows **Listening…**, then **Parsing instruction**.
- Step 5: a panel titled **Quill** with **Response** shows your spoken words as a caption and one short answer line under them.
- Step 6: the button label changes from **Copy** to **Copied**.
- Step 7: the panel is replaced by the listening state while the second turn records.
- Step 8: the panel shows a new answer that holds the word `lantern`.
- Step 8: the pen click closes the panel and the indicator starts listening for a new turn.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when one spoken question opens the **Quill** panel with an answer, **Copy** changes to **Copied**, **Follow up** starts a second turn whose answer holds `lantern` and the pen button closes the panel.
- FAIL when no panel opens, the panel shows no answer, **Copy** never changes to **Copied**, **Follow up** starts no second turn or the pen button leaves the panel on screen.

### Failure Triage

1. Check the **Permissions** section of **Settings** under **General** and confirm that **Microphone** and **Accessibility** are granted.
2. Repeat step 4 while a TextEdit document is focused. A reply that replaces text instead of opening the panel means a text target existed, which keeps Quill in editing mode.
3. Press the pen button, then repeat step 4 and check whether a fresh panel opens. A second failure with a fresh conversation points at the writing model, not at the panel.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no Gemma 4 model is downloaded.
- Undo: End the new listening turn with Escape. If the scenario created a Quill history record, in **Meetings** choose scope **Quill**, select the new conversation, press Control-X and confirm **Delete**. Closing or resetting the panel clears only the ephemeral conversation and does not delete persisted history. When history writes are disallowed, no record was created and there is nothing to delete.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`computer-use/quill-assistant.md`](../../feature-catalog/computer-use/quill-assistant.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Computer use
- Playbook ID: MUE-159
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `computer-use/quill-assistant.md`
