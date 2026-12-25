---
title: "MUE-268 -- Summary output limit"
description: "This scenario checks Summary output limit for MUE-268: Advanced under Meeting summaries shows the recorded Output token limit, a chosen limit sticks and the output-limit block is hidden for ChatGPT and Claude Code."
version: 1.0.0.0
---

# MUE-268 -- Summary output limit

---

## 1. OVERVIEW

This scenario checks the output token limit that **Meeting summaries** offers for the summary. The row sits in the **Advanced** disclosure and shows the recorded saved value, including **No added limit (default)** when no limit is set. A chosen token limit stays chosen and the output-limit block disappears when the provider is ChatGPT or Claude Code, because those backends manage their own output limits. No notes are written, so no account or key is needed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- The initial **Summary provider** is neither ChatGPT nor Claude Code, so the **Advanced** output-limit block is visible. Record the original provider and **Output token limit** before step 1. Record `SKIP` instead when the initial provider hides the row.
- Claude Code is available as a **Summary provider** choice for step 6. Record `SKIP` instead when it is unavailable.

- Feature ID: MUE-268
- Feature Name: Summary output limit
- Scenario Objective: The **Advanced** disclosure under **Meeting summaries** shows the recorded **Output token limit**, a chosen token limit sticks and the output-limit block is hidden when the provider is ChatGPT or Claude Code. The recorded provider and limit are restored at the end.
- Exact Prompt: `I want to cap how many tokens the model may write for my meeting notes.`

### Exact Command Sequence

1. Note the current **Summary provider** and **Output token limit** values. Click **Settings**, choose **Meetings** and set **Summary provider** to **OpenAI**.
2. Open **Advanced** under **Meeting summaries** and read the **Output token limit** row.
3. Open the **Output token limit** pop-up and read the choices, then choose a token limit different from the recorded value, for example `20,000 tokens` when that differs.
4. Read the **Output token limit** row again.
5. Set **Summary provider** to **ChatGPT** and read **Meeting summaries**.
6. Set **Summary provider** to **Claude Code** and read **Meeting summaries**.
7. Set **Summary provider** back to **OpenAI**, open **Advanced** and choose the recorded limit. Then set **Summary provider** back to the recorded original provider and read it.

### Expected Signals

- Step 2: the **Output token limit** row reads the value recorded before step 1. Its description says that no added limit lets the model finish naturally while provider and model limits still apply when that is the recorded value.
- Step 3: the pop-up lists **No added limit (default)** and one choice per token limit, such as `2,500 tokens` up to `128,000 tokens`. A saved limit adds its own choice.
- Step 4: the row reads the newly chosen limit.
- Step 5: **Meeting summaries** shows no **Advanced** output-limit block and no **Output token limit** row for ChatGPT.
- Step 6: **Meeting summaries** shows no **Advanced** output-limit block and no **Output token limit** row for Claude Code. Other Claude Code settings under their own **Advanced** disclosure may remain.
- Step 7: the row reads the recorded limit again before the provider changes. The final **Summary provider** reads the recorded original provider.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the **Advanced** disclosure under **Meeting summaries** shows the recorded **Output token limit**, a chosen token limit stays chosen and the output-limit block is hidden for both ChatGPT and Claude Code. The recorded provider and limit are restored exactly.
- FAIL when the row does not show the recorded value for a provider that offers it, a chosen limit does not stay chosen, the output-limit row still shows for ChatGPT or Claude Code, or the original provider or limit is not restored.

### Failure Triage

1. Check that **Summary provider** is not ChatGPT or Claude Code when reading or changing the row, because those backends hide the output-limit block.
2. Open **Advanced** again, because the disclosure starts folded. Other Claude Code settings can have their own **Advanced** disclosure and do not make the output-limit row visible.
3. Read the choice list for a limit set in an earlier run, because a saved limit adds a choice of its own.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the initial provider hides the output-limit row or Claude Code is unavailable.
- Undo: while a provider that shows the row is selected, restore the recorded **Output token limit** exactly. Then set **Summary provider** back to the recorded original provider. Do not leave **No added limit (default)** unless that was the recorded value.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/summary-output-limit.md`](../../feature-catalog/summaries-and-templates/summary-output-limit.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-268
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/summary-output-limit.md`
