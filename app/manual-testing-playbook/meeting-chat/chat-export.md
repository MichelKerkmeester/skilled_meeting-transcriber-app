---
title: "MUE-117 -- Export a chat answer"
description: "This scenario checks Export a chat answer for MUE-117: the clipboard holds the answer alone and the saved Markdown file adds the question, the provider, the model and the numbered sources."
version: 1.0.0.0
---

# MUE-117 -- Export a chat answer

---

## 1. OVERVIEW

This scenario checks what leaves the chat window: the clipboard and a saved Markdown file. Copy takes the answer text alone, while the export adds the question, the provider with its model and the numbered source list. The three draft entries in the same menu (Copy edited draft, Export edited draft as PDF and Export edited draft as Markdown) appear only after an answer carries an edited draft, which this run does not create.

---

## 2. SCENARIO CONTRACT

Needs: recording, network-backend

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting AI provider answers: open **Settings**, choose **Meetings** and check that **Summary provider** names a provider that is signed in or keyed.
- The fixture recording of the fixture script is in the library.
- TextEdit is closed, so the paste lands in a new document.

- Feature ID: MUE-117
- Feature Name: Export a chat answer
- Scenario Objective: The clipboard keeps the answer alone and the exported Markdown file keeps the question, the provider, the model and the numbered sources.
- Exact Prompt: `I want to copy one answer and also save it as a file with its sources.`

### Exact Command Sequence

1. Click **Chat** in the sidebar and then click **New chat**.
2. Open the composer plus menu and choose **Choose meetings…**.
3. In the **Meeting context** sheet choose **Specific meetings**, tick the fixture recording and click **Apply**.
4. Type `What is the budget for the Velmoor lanterns?` into the composer and press Command Return.
5. Wait until the answer and its source line are shown.
6. Move the pointer under the answer and click **Copy**.
7. Open TextEdit, make a new document and paste.
8. Back in Skilled Transcriber click **Export**, choose **Export answer as Markdown**, pick a folder and save.
9. Click **Export** again, choose **Export answer as PDF** and save.

### Expected Signals

- Step 5: the answer gives the budget figure of the recording and a source line under it counts the meetings and the passages.
- Step 6: the button label changes to **Copied** for a moment.
- Step 7: the pasted text holds the answer alone, with numbers in square brackets where references were, and no source list.
- Step 8: the app writes the file and opens it. The file starts with a title, then the question, then the provider and the model, and carries a sources section that repeats each number with its title and date.
- Step 9: the app opens a PDF with the same title, question, provider and sources.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the clipboard holds the answer without a source list and the saved Markdown file holds the question, the provider, the model and the numbered sources
- FAIL when the pasted text carries a source list, or the saved file lacks the question or the numbered sources, or the copy button never shows **Copied**

### Failure Triage

1. Check which row of the **Export** menu you chose. Each row writes one format, and the save panel names the file after it.
2. Open the saved file again from the folder and check for the sources section.
3. Copy again and paste into a new TextEdit document, to rule out an older clipboard entry.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting AI provider is connected.
- Undo: Close the TextEdit document without saving. Drag the exported file to the Trash. Right-click the chat row in the chat window's sidebar and choose **Delete chat…**, then confirm with **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/chat-export.md`](../../feature-catalog/meeting-chat/chat-export.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-117
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/chat-export.md`
