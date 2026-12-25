---
title: "MUE-135 -- On-device cleanup model"
description: "This scenario checks On-device cleanup model for MUE-135: a downloaded cleanup model shows its pinned size, becomes active and cleans a dictation once its files pass the check."
version: 1.0.0.0
---

# MUE-135 -- On-device cleanup model

---

## 1. OVERVIEW

This scenario selects the **Skilled Transcriber Cleanup Lite** card and runs one dictation through it. The size and SHA-256 checks reject a damaged download only when the model loads. A user cannot damage it from the app. The scenario therefore checks the card, the settings row and a dictation that only a loaded model can clean.

---

## 2. SCENARIO CONTRACT

Needs: model-download, recording, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Skilled Transcriber has Microphone and Accessibility access.
- The **Skilled Transcriber Cleanup Lite** model is downloaded but not selected. Its row shows **Downloaded** with pane **Status** **Downloaded**, or **Update** with pane **Status** **Downloaded, update available**. The selected **Qwen Basic Cleanup** row shows **Active**, or **Update** with the green active dot.
- **AI transcript cleanup** is off.
- The words you dictate come from the fixture script.
- You know your dictation shortcut. The **Dictation** section of **Shortcuts** shows **Hold to dictate**.

- Feature ID: MUE-135
- Feature Name: On-device cleanup model
- Scenario Objective: Before selection, the **Skilled Transcriber Cleanup Lite** row reads **Downloaded** with pane **Status** **Downloaded**, or **Update** with pane **Status** **Downloaded, update available**. After selection, it reads **Active**, or **Update** with the green active dot, with pane **Status** **Active** or **Active, update available**. The **Cleanup model** row follows it and a dictation is cleaned after the files load.
- Exact Prompt: `I want to pick a downloaded cleanup model and see it clean my dictation.`

### Exact Command Sequence

1. Press Command-comma, then click the **Models** tab in the Settings page, open the **All categories** chip and choose **Cleanup**.
2. Click the **Qwen Basic Cleanup** row, then the **Skilled Transcriber Cleanup Lite** row, and read each pane.
3. Click the button in the **Skilled Transcriber Cleanup Lite** pane that uses the model for cleanup, either **Use for cleanup** or **Use Legacy for cleanup**.
4. Click **Settings**, choose **Dictation**, turn **AI transcript cleanup** on and read the **Cleanup model** row.
5. Open TextEdit, click in a new document and dictate `We keep the Kestrelite frames, scratch that, we drop the painted glass`.
6. Read the inserted words.

### Expected Signals

- Step 2: the **Skilled Transcriber Cleanup Lite** row shows a size and either **Downloaded** with pane **Status** **Downloaded**, or **Update** with pane **Status** **Downloaded, update available**. The **Qwen Basic Cleanup** row reads **Active**, or **Update** with the green active dot, and its pane **Status** reads **Active** or **Active, update available**.
- Step 3: the **Skilled Transcriber Cleanup Lite** row reads **Active**, or **Update** with the green active dot, and its pane **Status** reads **Active** or **Active, update available**.
- Step 4: **Cleanup model** reads **Skilled Transcriber Cleanup Lite**.
- Step 6: the insertion contains `drop the painted glass` and no `scratch that`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card begins as **Downloaded** with pane **Status** **Downloaded**, or **Update** with pane **Status** **Downloaded, update available**, then reads **Active**, or **Update** with the green active dot, with pane **Status** **Active** or **Active, update available**. The settings row follows it and the dictation drops `scratch that` and the dropped choice.
- FAIL when the card offers no cleanup button, the settings row keeps the old model, or the insertion keeps scratch that or keeps both choices.

### Failure Triage

1. Check whether the card offers **Update**, because a newer build changes the use button to **Use Legacy for cleanup**.
2. Check that **Cleanup source** is **Local model**.
3. Repeat the dictation once and check whether the insertion is cleaned this time.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the cleanup model is not downloaded.
- Undo: Click the button on the **Qwen Basic Cleanup** card that uses it for cleanup, turn **AI transcript cleanup** off and delete the new dictation.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcript-cleanup/on-device-cleanup-model.md`](../../feature-catalog/transcript-cleanup/on-device-cleanup-model.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcript cleanup
- Playbook ID: MUE-135
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcript-cleanup/on-device-cleanup-model.md`
