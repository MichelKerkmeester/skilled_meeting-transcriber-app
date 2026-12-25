---
title: "MUE-114 -- Chat model choice"
description: "This scenario checks Chat model choice for MUE-114: the model chip picks a model for this chat only, Command-Return sets the chat default, and the chat settings panel opens and closes."
version: 1.1.0.0
---

# MUE-114 -- Chat model choice

---

## 1. OVERVIEW

This scenario checks that the model chip on the second line of the chat header opens the searchable model picker, that a model chosen there answers this chat only and leaves the meeting summary model in **Settings** unchanged, that Command-Return makes a model the default for new chats, and that the chat settings panel opens and closes from the keyboard. The scenario writes down the current models first and puts them back in Undo. No answer is sent, so no network call is needed.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open.
- At least one connected provider lists two or more models in the picker.
- Any explicit default recorded in step 1 remains available in the model picker. If it is unavailable, record `SKIP` before step 6 rather than overwriting it.

- Feature ID: MUE-114
- Feature Name: Chat model choice
- Scenario Objective: A model chosen from the chat's model chip shows on the header and carries the check in the picker, the summary model in **Settings** stays as it was, and Command-Return sets **Chat default model**.
- Exact Prompt: `I want to choose which model answers this chat without changing my meeting summaries.`

### Exact Command Sequence

1. Open **Settings**, choose **Meetings** and write down the meeting summary model and the **Chat default model** line.
2. Click **Chat** in the sidebar and click **New chat** in the window header.
3. Write down the model on the chip on the second line of the chat header, then press Option-Command-M.
4. Type the provider and part of another model’s name. Clear the query, highlight that model with the arrow keys and press Right.
5. Press Left, then press Return.
6. Press Option-Command-M again, highlight the model from step 3 and press Command-Return.
7. Resize the Chat window to 1040 points wide, press Option-Command-I, then press Escape.
8. Resize the Chat window to 720 points wide and reopen the inspector with Option-Command-I, then press Escape.
9. Resize the Chat window to 1040 points wide again, press Option-Command-I, then press Escape.
10. Open **Settings**, choose **Meetings** and read the meeting summary model and the **Chat default model** line.

### Expected Signals

- Step 3: the app's Menu panel opens under the chip on the current model, pins its name above the results with a **Search models…** field, a group per connected provider, small badges aligned at the trailing edge, a check on the current model and a footer reading **Choose for this chat**, **Make default for new chats** and Settings.
- Step 4: the list narrows as you type, and Right opens the model's settings page with **Creativity** and **Make default for new chats**, plus **Thinking** when the model has levels.
- Step 5: Left returns to the same highlighted model and keeps its disclosure chevron. Return closes the panel and the chip shows the model you chose.
- Step 6: the panel closes and the chip keeps the model from step 5.
- Step 7: the **Chat settings** panel opens beside the conversation at 1040 points with the **This chat** badge, a key cap reading **esc**, **Meeting context** first, **Search saved meetings** directly under it with **This chat can search your entire meeting library, including unattached meetings.**, **Provider default** as a distinct unset state with the slider only under Custom, the notice **Files are read when attached. Meeting content goes only to the selected model. Web search is off.** and the footer actions Reset and **Use for new chats**.
- Step 8: at 720 points the inspector overlays, history hides temporarily, the conversation keeps 420 points behind the light scrim, and Escape or an outside click restores the sidebar, reading position and Settings trigger focus without closing the window.
- Step 9: at 1040 points the panel docks beside the conversation again.
- Step 10: the meeting summary model is the one you wrote down in step 1, and **Chat default model** names the model from step 6.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the chip shows the model from step 5, the meeting summary model in **Settings** is unchanged and **Chat default model** names the model from step 6.
- FAIL when the summary model changed, or the chip keeps the earlier model, or **Chat default model** does not change, or Escape closes the window while the panel is open.

### Failure Triage

1. Open the picker again and check which row carries the check and which carries **Default**.
2. Check that the provider you chose shows in the picker at all; a provider that is not connected is not listed.
3. Look for an error line above the composer and read it.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the selected provider lists only one model. Skip before step 6 when an explicit default from step 1 is unavailable in the picker.
- Undo: in **Settings**, **Meetings**, click **Use summary model** beside **Chat default model** only if step 1 found "Same as meeting summaries". If step 1 named an explicit default, open the chat model picker with Option-Command-M, highlight that provider and model and press Command-Return to restore `chatDefault`. Then highlight the chat's own model from step 3 and press Return to restore it.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/chat-model-picker.md`](../../feature-catalog/meeting-chat/chat-model-picker.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-114
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/chat-model-picker.md`
