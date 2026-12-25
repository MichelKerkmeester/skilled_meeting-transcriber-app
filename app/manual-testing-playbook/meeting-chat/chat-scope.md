---
title: "MUE-111 -- Chat scope"
description: "This scenario checks Chat scope for MUE-111: the scope picker narrows a conversation to chosen meetings and dates and the Meeting context field in the Chat settings inspector reports the chosen scope."
version: 1.0.0.0
---

# MUE-111 -- Chat scope

---

## 1. OVERVIEW

This scenario checks that the scope picker narrows a conversation to specific meetings and to a date range, and that the Meeting context field in the Chat settings inspector reports the scope it applied (dates show in the sheet's From and Through pickers when it is reopened). It also checks that Cancel leaves the earlier scope in place. The scope is what decides which saved meetings a question can search.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording is in the library and its transcript is ready.

- Feature ID: MUE-111
- Feature Name: Chat scope
- Scenario Objective: Cancel leaves the earlier scope unchanged and Apply then narrows the composer to the ticked meeting and the chosen dates.
- Exact Prompt: `I want to limit a chat to one meeting and a date range.`

### Exact Command Sequence

1. Click **Chat** in the sidebar.
2. Click **New chat** in the header.
3. Click the composer field and open the plus menu's **Choose meetings…** item.
4. Click **Specific meetings** and tick the fixture recording.
5. Click **Cancel**.
6. Click the composer field and open **Choose meetings…** in the plus menu again.
7. Click **Specific meetings**, tick the fixture recording and turn on **Date range**.
8. Click **Apply** and then click the composer field.

### Expected Signals

- Step 3: a sheet titled **Meeting context** opens with **All saved meetings**, **Folder** and **Specific meetings** across the top, and the row above the list reads **No meetings selected**. In the chat settings inspector the **Meeting context** picker sits first with the **Search saved meetings** switch directly beneath it and the explanation **This chat can search your entire meeting library, including unattached meetings.**
- Step 4: the row reads **1 selected** and **Clear selection** appears.
- Step 5: the sheet closes.
- Step 6: the sheet opens again and the row reads **No meetings selected** again, because Cancel kept the earlier scope.
- Step 7: **From** and **Through** date pickers show and the tick stays on the fixture recording.
- Step 8: the sheet closes, a full chip with the meeting title shows above the field, the composer shows the search glyph with **Can search all meetings** when the switch is on.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Cancel leaves the earlier scope in place and Apply narrows the composer to the ticked meeting and the chosen dates.
- FAIL when the sheet reopens with a ticked meeting after Cancel, or the composer shows no meeting chip after Apply.

### Failure Triage

1. Open the composer plus menu and choose **Choose meetings…** again, and compare the tick and the dates with what you applied.
2. Choose **Folder** without picking a folder and check that **Apply** is greyed out.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no saved meeting is in the library.
- Undo: right-click the row named **New chat** in the chat window's sidebar, choose **Delete chat…** and click **Delete** in the alert.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-chat/chat-scope.md`](../../feature-catalog/meeting-chat/chat-scope.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting chat
- Playbook ID: MUE-111
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-chat/chat-scope.md`
