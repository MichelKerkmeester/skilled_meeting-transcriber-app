---
title: "MUE-118 -- Chat passage retrieval"
description: "This scenario checks Chat passage retrieval for MUE-118: a Dutch question about the fixture recording is answered from the budget passage and that passage is listed as a numbered source."
version: 1.0.0.0
---

# MUE-118 -- Chat passage retrieval

---

## 1. OVERVIEW

This scenario checks which passages the chat picks for a question asked in Dutch. The app drops the common question words of the question's own language before it searches, so the search rests on the words that carry meaning. The fixture recording is short and in English, so the word lists and the passage size limit leave no separate mark on screen, and this run judges their visible result: the answer and its numbered sources.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting AI provider answers: open **Settings**, choose **Meetings** and check that **Summary provider** names a provider that is signed in or keyed.
- The fixture recording of the fixture script is in the library.
- No date filter is set in the chat scope.

- Feature ID: MUE-118
- Feature Name: Chat passage retrieval
- Scenario Objective: A Dutch question returns an answer built on the budget passage and lists that passage as a numbered source.
- Exact Prompt: `I want to ask about the budget in Dutch and still get the right part of my meeting back.`

### Exact Command Sequence

1. Click **Chat** in the sidebar and then click **New chat**.
2. Open the composer plus menu and choose **Choose meetings…**.
3. In the **Meeting context** sheet choose **Specific meetings**, tick the fixture recording and click **Apply**.
4. Type `Wat is het budget voor de Velmoor lanterns?` into the composer and press Command Return.
5. Wait until the answer and its source line are shown.
6. Click the source line under the answer to open the numbered passages.
7. Click the passage whose preview holds the budget line.

### Expected Signals

- Step 5: the answer gives the remaining budget of the recording, four hundred and twenty tokens, and names the Kestrelite frames.
- Step 6: the source line opens into numbered passages, each with a short preview.
- Step 7: the panel repeats the spoken budget line with the source title, its date and its kind.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the Dutch question is answered from the budget passage and that passage is listed as a numbered source
- FAIL when the answer does not give the budget figure of the fixture recording, or no numbered source holds the budget line

### Failure Triage

1. Ask `budget` alone in a new chat and check whether the budget passage is picked, which separates the passage choice from the language handling.
2. Open the composer plus menu's Choose meetings… sheet (or Chat settings' Meeting context field) and check that the fixture recording is the selected meeting.
3. Ask the same question in a new chat, to rule out an earlier answer in the same conversation.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting AI provider is connected.
- Undo: Right-click the row in the chat window's sidebar and choose **Delete chat…**, then confirm with **Delete**. The recording and every setting stay as they were.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/chat-retrieval.md`](../../feature-catalog/meeting-chat/chat-retrieval.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-118
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/chat-retrieval.md`
