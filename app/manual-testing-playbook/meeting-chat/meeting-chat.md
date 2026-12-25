---
title: "MUE-110 -- Chat about meetings"
description: "This scenario checks Chat about meetings for MUE-110: a question typed in the composer runs and leaves an answer under it."
version: 1.0.0.0
---

# MUE-110 -- Chat about meetings

---

## 1. OVERVIEW

This scenario checks that a question typed in the Chat composer is sent, that a progress line shows while the answer runs and that an answer appears under the question. It also checks that a second question is added below the first without losing the first answer. Find opens from the header and the first Escape closes it. A second Escape stops the second answer and shows the stopped state. A connected meeting AI provider is required, because the answer comes from that provider.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording is in the library and its transcript is ready.
- A meeting AI provider is connected and can answer a question from the chat window.

- Feature ID: MUE-110
- Feature Name: Chat about meetings
- Scenario Objective: Two questions about the fixture recording are sent, the first answer completes and Find highlights a query in it. Escape then closes Find and stops the second answer without keeping its incomplete answer text.
- Exact Prompt: `I want to ask a question about my recorded meeting and see the answer under it.`

### Exact Command Sequence

1. Click **Chat** in the sidebar. The separate non-modal chat window opens over the library. Press Escape, verify that the separate window closes, then click **Chat** in the sidebar to reopen it.
2. Click **New chat** in the window header.
3. Click the composer field and type `What did we decide about the Kestrelite frames?`
4. Click the square **Send** button at the right end of the composer row. Its tooltip reads **Send question. ⌘↵ sends, ↵ starts a new line.**
5. Wait for the answer to finish.
6. Move the pointer over the new answer. Click the header **Find** button and type a query present in the answer.
7. Click the composer field, type `Who tells the volunteers about the new path?` and press Command Return. After the second answer starts, press Escape once to close Find and a second time to stop the answer.
8. Press and hold on a blank part of the chat window outside any control and drag it a short distance, then close and reopen the chat window with Command-J.

### Expected Signals

- Step 1: the chat window opens beside the library with the library still visible behind it. Escape closes the separate window and **Chat** in the sidebar reopens it.
- Step 2: the composer is empty with the placeholder **Ask a question…**, the header subtitle shows the model, no history row is selected, the sidebar shows one **No chats yet** line if the library is empty and the pane invites **What would you like to know?** with **Use @ to add a meeting or / to choose a skill.**
- Step 3: the text you typed shows in the composer.
- Step 4: the question shows as a gray pill in the conversation above the composer and the composer clears back to its placeholder **Ask a question…**.
- Step 5: a streaming line fades at its foot while the answer runs, the square send button becomes Stop with a visible **Stop** label and the tooltip **Stop answer (esc)**, and the dimmed model, attachment and plus controls read as unavailable.
- Step 6: answer text shows under the question pill. Find in chat marks the typed query with the shared highlight and a **1 match** or **N matches** count. A **Copy** action shows on hover and copies the whole answer text, with citation markers as bracketed numbers and bold markers dropped.
- Step 7: the second question appears below the first and the first answer stays on screen. The first Escape closes Find and the second stops the answer. The stopped turn shows **Request stopped** and **Try again** without the incomplete `originalAnswer` text, and focus returns to the composer draft.
- Step 8: the window moves with the pointer from the non-interactive area, typing and text selection in the composer and messages still work, and reopening the chat window restores the moved frame.
- The floating chat panel stands 16 points over the foot of the page with a corner of 12, and in a low window it stays inside the window.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when both questions show as messages, the first answer appears under the first question and remains after the second send, Find highlights the typed query and the stopped second turn shows **Request stopped** and **Try again** without its incomplete answer text.
- FAIL when the first answer never appears or disappears after the second send, Find does not highlight the query, or the stopped turn keeps the incomplete answer text.

### Failure Triage

1. Look for **Connect your meeting AI provider in Settings. Your question is saved here.** above the composer and connect the provider from **Settings** if it shows.
2. Click the model name on the second line of the chat header and check that the chosen provider is not greyed out in the provider menu.
3. Click **New chat**, open the composer plus menu, choose **@ Attach a meeting…** and ask the same question again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting AI provider is connected.
- Undo: right-click the newest row in the chat window's sidebar, choose **Delete chat…** and click **Delete** in the alert.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/meeting-chat.md`](../../feature-catalog/meeting-chat/meeting-chat.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-110
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/meeting-chat.md`
