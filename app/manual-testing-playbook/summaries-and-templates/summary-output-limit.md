---
title: "MUE-268 -- Summary output limit"
description: "This scenario checks Summary output limit for MUE-268: the Advanced disclosure under Meeting summaries offers the Output token limit row with No added limit as the default, a chosen token limit sticks, and the row is hidden when the provider is ChatGPT."
version: 1.0.0.0
---

# MUE-268 -- Summary output limit

---

## 1. OVERVIEW

This scenario checks the output token limit that **Meeting summaries** offers for the summary. The row sits in the **Advanced** disclosure and defaults to **No added limit (default)**. A chosen token limit stays chosen and the row disappears when the provider is ChatGPT or Claude Code, because those backends manage their own output limits. No notes are written, so no account or key is needed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.

- Feature ID: MUE-268
- Feature Name: Summary output limit
- Scenario Objective: The **Advanced** disclosure under **Meeting summaries** offers **Output token limit** with **No added limit (default)**, a chosen token limit sticks and the row is hidden when the provider is ChatGPT or Claude Code.
- Exact Prompt: `I want to cap how many tokens the model may write for my meeting notes.`

### Exact Command Sequence

1. Note the current **Summary provider** value. Click **Settings**, choose **Meetings** and set **Summary provider** to **OpenAI**.
2. Open **Advanced** under **Meeting summaries** and read the **Output token limit** row.
3. Open the **Output token limit** pop-up and read the choices, then choose one token limit, for example `20,000 tokens`.
4. Read the **Output token limit** row again.
5. Set **Summary provider** to **ChatGPT** and read **Meeting summaries**.
6. Set **Summary provider** back to **OpenAI**, open **Advanced** and choose **No added limit (default)** in the **Output token limit** pop-up.

### Expected Signals

- Step 2: the **Output token limit** row reads **No added limit (default)** and its description says that no added limit lets the model finish naturally while provider and model limits still apply.
- Step 3: the pop-up lists **No added limit (default)** and one choice per token limit, such as `2,500 tokens` up to `128,000 tokens`.
- Step 4: the row reads the chosen limit, for example `20,000 tokens`.
- Step 5: **Meeting summaries** shows no **Advanced** disclosure with an **Output token limit** row.
- Step 6: the row reads **No added limit (default)** again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the **Advanced** disclosure under **Meeting summaries** offers **Output token limit** with **No added limit (default)**, a chosen token limit stays chosen and the row is hidden when the provider is ChatGPT.
- FAIL when the row is missing for a provider that is not ChatGPT or Claude Code, a chosen limit does not stay chosen or the row still shows when the provider is ChatGPT.

### Failure Triage

1. Check that **Summary provider** is not ChatGPT or Claude Code, because those backends hide the row.
2. Open **Advanced** again, because the disclosure starts folded.
3. Read the choice list for a limit set in an earlier run, because a saved limit adds a choice of its own.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Skilled Transcriber is not installed.
- Undo: set **Summary provider** back to the noted value and leave **Output token limit** at **No added limit (default)**.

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
