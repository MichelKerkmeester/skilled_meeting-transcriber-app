---
title: "MUE-111 -- Chat scope"
description: "This scenario checks Chat scope for MUE-111: the scope picker narrows a conversation to chosen meetings and dates and the Meeting context field in the Chat settings inspector reports the chosen scope."
version: 1.0.0.0
---

# MUE-111 -- Chat scope

---

## 1. OVERVIEW

This scenario checks that the scope picker narrows a conversation to specific meetings and to a date range, and that the Meeting context field in the Chat settings inspector reports the scope it applied. The From and Through dates show in the Meeting context sheet when it is reopened, not in the inspector. It also checks that Cancel leaves the earlier scope in place and that a separate selection overflows the meeting chip strip. The scope is what decides which saved meetings a question can search.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is installed and open.
- The fixture recording is in the library and its transcript is ready.
- Additional saved meetings are available for a separate selection that makes the composer chip strip overflow. Record `SKIP` for the overflow steps when too few meetings are available.

- Feature ID: MUE-111
- Feature Name: Chat scope
- Scenario Objective: Cancel leaves the earlier scope unchanged and Apply narrows the composer to the ticked meeting and chosen dates. The inspector reports the scope label, the sheet retains the dates and a separate meeting selection overflows the chip strip.
- Exact Prompt: `I want to limit a chat to one meeting and a date range.`

### Exact Command Sequence

1. Click **Chat** in the sidebar.
2. Click **New chat** in the header.
3. Click the composer field and open the plus menu's **Choose meetings…** item.
4. Click **Specific meetings** and tick the fixture recording.
5. Click **Cancel**.
6. Press Option-Command-I to open **Chat settings** and read the earlier **Meeting context** label.
7. Press Escape to close the inspector, then click the composer field and check its earlier scope chip.
8. Open **Choose meetings…** in the plus menu again.
9. Click **Specific meetings**, tick the fixture recording, turn on **Date range** and choose **From** and **Through** dates that include the fixture recording.
10. Click **Apply**.
11. Press Option-Command-I to open **Chat settings**, verify the newly applied **Meeting context** label and click its picker.
12. Verify the **From** and **Through** dates in the reopened **Meeting context** sheet. Click **Cancel**, press Escape to close the inspector, then click the composer field and check the meeting chip.
13. Open **Choose meetings…** again, click **Specific meetings**, select enough meetings to overflow the strip and click **Apply**.
14. Scroll the meeting chip strip sideways.

### Expected Signals

- Step 3: a sheet titled **Meeting context** opens with **All saved meetings**, **Folder** and **Specific meetings** across the top, and the row above the list reads **No meetings selected**.
- Step 4: the row reads **1 selected** and **Clear selection** appears.
- Step 5: the sheet closes without applying the tick.
- Step 6: the inspector opens with the earlier **Meeting context** label. The **Search saved meetings** switch sits directly beneath it with the explanation **This chat can search your entire meeting library, including unattached meetings.**
- Step 7: Escape closes the inspector and the composer keeps the earlier scope chip.
- Step 8: the sheet opens again and the row reads **No meetings selected** again, because Cancel kept the earlier scope.
- Step 9: **From** and **Through** date pickers show and the tick stays on the fixture recording.
- Step 10: the sheet closes and a full chip with the meeting title shows above the field. The composer shows the search glyph with **Can search all meetings** when the switch is on.
- Step 11: the inspector shows the newly applied **Meeting context** label with a waveform beside it for the single selected meeting. Its picker opens the **Meeting context** sheet.
- Step 12: the sheet shows the applied **From** and **Through** dates. Cancel leaves them unchanged, Escape closes the inspector and the composer keeps the meeting chip. The dates belong to the sheet, not the inspector.
- Step 13: the additional selection produces more meeting chips than the strip can show.
- Step 14: the chips scroll sideways and fade under a trailing caret while more chips follow.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Cancel leaves the earlier scope in place, Apply narrows the composer to the ticked meeting and chosen dates, the inspector shows the scope label with its waveform, the reopened sheet keeps the dates and the overflow strip shows its trailing fade and caret.
- FAIL when the sheet reopens with a ticked meeting after Cancel, the composer shows no meeting chip after Apply, the inspector is credited with the dates or the overflow strip has no trailing fade and caret while chips follow.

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
