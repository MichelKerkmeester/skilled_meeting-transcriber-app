---
title: "MUE-148 -- Suggestion model"
description: "This scenario checks Suggestion model for MUE-148: the model chosen in the list becomes the active one in the list and in Settings while suggestions keep coming."
version: 1.0.0.0
---

# MUE-148 -- Suggestion model

---

## 1. OVERVIEW

The typeahead runs one local model at a time. This scenario checks that choosing another downloaded model moves the **Active** status in the model list and the **Model** row and that a suggestion still arrives afterwards. A switch that quietly left the old model in place would look the same on screen.

---

## 2. SCENARIO CONTRACT

Needs: model-download

Preconditions:
- Skilled Transcriber is open in a build that includes Cotypist.
- **Typeahead suggestions** is on.
- The models **Qwen 3.5 0.8B** and **Qwen 3.5 2B** are both downloaded and **Qwen 3.5 0.8B** is the selected one.
- TextEdit is open with an empty document.
- The **Privacy** switch in the search row of **Meetings** is off.

- Feature ID: MUE-148
- Feature Name: Suggestion model
- Scenario Objective: Choosing the second downloaded model moves the active state in the model list and in Settings and suggestions still arrive.
- Exact Prompt: `I want to try the other typeahead model and check that the app still suggests words with it.`

### Exact Command Sequence

1. Open Skilled Transcriber, click **Settings** in the sidebar, choose **Experimental** and scroll to the **Cotypist** section.
2. Read the **Model** row.
3. Click **Change** beside it. The Models page opens with the **Qwen 3.5 0.8B** row selected in the **Cotypist** group.
4. Read the three **Cotypist** rows and the pane of the selected **Qwen 3.5 0.8B**.
5. Click the **Qwen 3.5 2B** row and click **Use for Cotypist** in its pane.
6. Click the **Qwen 3.5 0.8B** row and read that row and the pane again.
7. Click **Settings** in the sidebar, choose **Experimental** and read the **Model** row.
8. Switch to TextEdit, click in the document and type `The Kestrelite frames cost ` with a space at the end.

### Expected Signals

- Step 2: the **Model** row shows the label **Qwen 3.5 0.8B**.
- Step 3: the window moves to **Models** with the category chip reading **All categories** and the **Qwen 3.5 0.8B** row selected in the **Cotypist** group.
- Step 4: the **Qwen 3.5 0.8B** row reads **Active** in the status column and its pane shows **Recommended** and the **Status** fact **Active**. The **Qwen 3.5 2B** row reads **Downloaded** in the status column. **Gemma 4 E2B Base** reads **Not downloaded** (or its own download state).
- Step 5: the **Qwen 3.5 2B** row reads **Active** (green dot) and its pane shows the **Status** fact **Active**.
- Step 6: the **Qwen 3.5 0.8B** row reads **Downloaded** and its pane offers **Use for Cotypist**, with no Active dot. The **Gemma 4 E2B Base** row keeps its state.
- Step 7: the **Model** row shows **Qwen 3.5 2B**.
- Step 8: grey text appears after the caret within a few seconds.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the **Active** status in the **Qwen 3.5 2B** row and its pane and the **Model** row both move to **Qwen 3.5 2B** and a suggestion still appears when you type.
- FAIL when the **Active** status in the **Qwen 3.5 2B** row and its pane and the **Model** row do not both move to **Qwen 3.5 2B** or no suggestion appears after the switch.

### Failure Triage

1. Check that both rows read **Downloaded** or **Active** before the switch.
2. Check that **Typeahead suggestions** is still on and that the **Privacy** switch in **Meetings** is off.
3. Type one more word that ends with a space in TextEdit and wait three seconds.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the second model is not downloaded, so its row reads **Not downloaded** and its pane offers the **Download · 1.08 GB** button instead of **Use for Cotypist**.
- Undo: click **Change** in the **Model** row, select the **Qwen 3.5 0.8B** row, click **Use for Cotypist** in its pane so the default model is selected again, then delete the TextEdit document without saving.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`typing-suggestions/cotypist-engine.md`](../../feature-catalog/typing-suggestions/cotypist-engine.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Typing suggestions
- Playbook ID: MUE-148
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `typing-suggestions/cotypist-engine.md`
