---
title: "MUE-098 -- Summary thinking level"
description: "This scenario checks Summary thinking level for MUE-098: the chosen thinking level shows in Settings and again in the chat model menu."
version: 1.0.0.0
---

# MUE-098 -- Summary thinking level

---

## 1. OVERVIEW

The thinking row sets how much effort the ChatGPT and OpenAI summary models spend on a meeting summary. This scenario checks that the row shows for the ChatGPT backend, that a new level appears at once and that a new chat with no override inherits that level in the meeting chat model menu. The effort a request carries is not visible in the app.

---

## 2. SCENARIO CONTRACT

Needs: network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- A ChatGPT account is signed in and the **Summary provider** row reads **ChatGPT**.
- The **Model** row in **Meeting summaries** reads **GPT-6.1 Sol (default)**.
- The level at the right of the **Thinking** row is noted before step 3.
- Step 4 opens a new chat using the same ChatGPT model as **Meeting summaries**. Neither the session nor the chat default has a `reasoningEffort` override, a different backend or a different model. Record `SKIP` when an existing chat or one of those overrides would change the effective level.

- Feature ID: MUE-098
- Feature Name: Summary thinking level
- Scenario Objective: A level moved on the **Thinking** row shows at once, appears with the same name in a new chat with no session or chat-default override and the chat settings panel still names it.
- Exact Prompt: `I want to raise how much the summary model thinks about my meeting notes and see the same level in chat.`

### Exact Command Sequence

1. Click **Settings** in the sidebar, then click the **Meetings** tab in the Settings page's section navigation.
2. Find the **Thinking** row in **Meeting summaries** and note the level word at its right.
3. Drag the **Thinking** slider to its right end.
4. Click **Chat** in the sidebar and open a new chat using the same ChatGPT model as **Meeting summaries**. Confirm that neither the session nor the chat default overrides `reasoningEffort`, the backend or the model, then click the model button in the message box. Its help reads **Choose the model for this chat (⌥⌘M)**.
5. Press the Right arrow on the current model row and read the **Thinking** section of the settings page that opens. The menu footer ends with **→ Settings**.
6. Press Escape, click the model button again and choose **Chat settings…**.
7. Read the **Thinking level** menu in the chat settings panel that opens.

### Expected Signals

- Step 2: the **Thinking** row shows a slider with one level word at its right.
- Step 3: the level word at the right of the row changes to **Maximum** as the slider reaches its end.
- Step 5: the **Thinking** section lists the levels with **Maximum** marked as the one in force, inherited from the summary settings because this new chat has no override.
- Step 6: the chat settings panel opens beside the chat, not the Settings page.
- Step 7: the **Thinking level** menu names **Maximum**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the level word moves to **Maximum**, the new chat with no session or chat-default override shows the same level in its model menu and the chat settings panel still names it
- FAIL when the **Thinking** row is missing while **ChatGPT** is the backend, the level word does not follow the slider, the new chat shows another level without an override, or the chat settings panel names another one

### Failure Triage

1. Check that the **Summary provider** row reads **ChatGPT** and that the **Model** row names a model with a level list.
2. Click the slider and move it with the arrow keys instead of dragging.
3. Quit Skilled Transcriber, open it again and look at the **Thinking** row once more.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no ChatGPT account is signed in or the chat has a session or chat-default override that changes its effective level.
- Undo: set the **Thinking** slider back to the level noted in step 2.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`summaries-and-templates/summary-reasoning.md`](../../feature-catalog/summaries-and-templates/summary-reasoning.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Summaries and templates
- Playbook ID: MUE-098
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `summaries-and-templates/summary-reasoning.md`
