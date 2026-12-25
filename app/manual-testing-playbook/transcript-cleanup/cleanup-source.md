---
title: "MUE-134 -- Cleanup model source"
description: "This scenario checks Cleanup model source for MUE-134: the cleanup model in use shows its active state in the Cleanup category and an update is offered only with a newer signed release."
version: 1.0.0.0
---

# MUE-134 -- Cleanup model source

---

## 1. OVERVIEW

This scenario checks the **Cleanup** category of the Models screen against the cleanup model in use. A newer build appears as an **Update** button only when the signed catalog lists one, a state a user cannot create from the app. The update prompt names the download size and the model it keeps running.

---

## 2. SCENARIO CONTRACT

Needs: model-download

Preconditions:
- Skilled Transcriber is installed and open.
- A cleanup model is downloaded and selected. The **Cleanup model** row under **Dictation cleanup** reads **Skilled Transcriber Cleanup Lite**.
- **AI transcript cleanup** is on.
- Skilled Transcriber has network access, so it can read the cleanup model catalog.

- Feature ID: MUE-134
- Feature Name: Cleanup model source
- Scenario Objective: The selected cleanup model's row reads **Active**, or **Update** with the green active dot, its pane **Status** reads **Active** or **Active, update available** and any update prompt names the download size and the model it keeps running.
- Exact Prompt: `I want to see which cleanup model my dictations use and whether a newer build is waiting.`

### Exact Command Sequence

1. Click **Settings**, choose **Dictation** and read the **Cleanup model** value under **Dictation cleanup**.
2. Press Command-comma, then click the **Models** tab in the Settings page, open the **All categories** chip and choose **Cleanup**.
3. Click the row with the same model name and read its chip and the pane's **Status**.
4. If the pane offers **Update**, click it and read the prompt. Then click **Cancel**.

### Expected Signals

- Step 1: **Cleanup model** reads **Skilled Transcriber Cleanup Lite**.
- Step 3: the matching row shows a size and an **Active** chip, or an **Update** chip with the green dot when an update is offered, and the pane's **Status** reads **Active** or **Active, update available**.
- Step 4: the prompt is titled with the model name and offers **Update** and **Cancel**. Its message names a download size and says **Cleanup keeps using the current model until the update finishes.**

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the selected model's row reads **Active**, or **Update** with the green active dot, its pane **Status** reads **Active** or **Active, update available** and, if an update is offered, its prompt names a download size and keeps the current model until the update finishes.
- FAIL when the card marks another model active, an **Update** button starts a download without a prompt or the prompt names no download size.

### Failure Triage

1. Check that **Cleanup source** is **Local model**, because a hosted source has no card in **Cleanup**.
2. Quit and reopen Skilled Transcriber, then revisit **Models** so the catalog check runs again.
3. Compare the card badge with the **Cleanup model** row in Settings.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no cleanup model is downloaded. A missing **Update** button is normal and not a blocker.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcript-cleanup/cleanup-source.md`](../../feature-catalog/transcript-cleanup/cleanup-source.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcript cleanup
- Playbook ID: MUE-134
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcript-cleanup/cleanup-source.md`
