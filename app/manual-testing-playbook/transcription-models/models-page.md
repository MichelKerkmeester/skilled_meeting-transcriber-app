---
title: "MUE-020 -- Models page"
description: "This scenario checks Models page for MUE-020: one searchable list grouped by category, a fixed status column and setting chips per row, a language change from the row and the selected model's actions in the pane, on Return and in Command K. It also checks idle release and the next model load."
version: 1.0.1.0
---

# MUE-020 -- Models page

---

## 1. OVERVIEW

This scenario checks the screen where a model is installed, compared and chosen. It searches and scopes the one list, reads the fixed status column and setting chips, changes the Language chip from the row, changes a variant in the pane, opens the Command K panel and opens one delete confirmation to see that it asks before it removes anything. The category headings use the prominent shared form, with larger semibold primary ink and a hairline above every section but the first. Each heading and its rule stay with the first row in a short list. The "Unavailable on this Mac" group appears only when a model installed for a newer macOS runs on an older one, which you cannot create from the app, so the scenario leaves that group alone. The last steps leave the app quiet long enough for idle release and check that dictation and a meeting load their models again.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open on macOS 15 or later.
- Parakeet Unified is the active dictation model and it is downloaded.
- Whisper Small Multilingual is downloaded and Parakeet v3 is not downloaded.
- **Bodhan Core** is not downloaded on this Mac.
- No model download and no model delete is running.
- Skilled Transcriber has Microphone, System Audio and Accessibility access.
- The downloaded live caption, voice detection and speaker models needed by your normal meeting setup are available.
- You know your dictation shortcut and can leave the app untouched for a little over thirty minutes.

- Feature ID: MUE-020
- Feature Name: Models page
- Scenario Objective: The prominent category headings and their rules stay with the first rows, the list finds and scopes models, the status column and setting chips line up, the Language chip changes and restores the setting from the row, the pane changes a variant, Return and Command K run the selected model's actions and a delete asks for confirmation before it removes a downloaded model. Idle release keeps the downloaded status and the next dictation and meeting load their models again.
- Exact Prompt: `I want to see the models Skilled Transcriber offers, find one, and check what I can do with each from the list.`

### Exact Command Sequence

1. Press Command-comma, click the **Models** tab in the Settings page's section navigation, open the category chip and choose **All categories**.
2. Read the list, then type `whisper` in **Search settings and models…**.
3. Clear the search, open the category chip and choose **Cleanup**, then choose **All categories** again.
4. Read the **Transcription** rows: the fixed status column before each logo, the model name, the Language, Precision or Output value chips after the name where the model exposes them and the size at the right edge.
5. Click the **Parakeet** row and note the current value shown on the **Whisper** row's **Language** chip.
6. Click the **Language** chip on the **Whisper** row without selecting the row, and choose **English** in the Menu panel that opens at the chip.
7. Click the same **Language** chip and choose the value you noted in step 5.
8. Click the **Parakeet** row, open the **Variant** menu in the pane, read its entries, then choose **Parakeet v3**.
9. Choose **Parakeet Unified** in the **Variant** menu again.
10. Click the **Whisper** row and press Command K.
11. In the panel choose **Delete…**, then click **Cancel** in the alert.
12. Click the **Bodhan Core** row and read the **Precision** label and the **Download** button in the pane.
13. Click the **Parakeet** row and read the active dictation model's status. Leave the app untouched for a little over thirty minutes, with no dictation, meeting or import.
14. Read the active dictation model's status again.
15. Open TextEdit, click in a new document, hold the dictation shortcut and say `We keep the Kestrelite frames.` Then release and read the inserted text.
16. Press Command-N to start a meeting with live text, read `The north path has no power.` aloud, click **Stop** and wait for the meeting to finish.
17. Read the app's log lines for the idle release and the models loading again, without any transcript content.

### Expected Signals

- Step 1: the Settings page shows the **Models** tab with **All categories** selected.
- Step 2: only rows with Whisper in their name or description remain.
- Step 3: only the **Cleanup** group shows, then every group again.
- Step 4: the list shows **Transcription**, **Live meetings**, **Cleanup** and **Quill** headings in larger semibold primary ink. A hairline stands above every heading but the first, and each heading and its rule stay with the first row in a short list. Every status word shares one column before the logo, every logo and name starts at one x, the **Language**, **Precision** or **Output** chip follows the name where the model exposes one and the size sits at the right edge. The **Parakeet** row reads **Active** in green and the **Whisper** row reads **Downloaded**.
- Step 5: the pane shows **Parakeet** and you have noted the current **Whisper** language value.
- Step 6: the menu opens at the chip with the value you noted in step 5 checked. The **Whisper** row's **Language** chip reads **English**, the pane still shows **Parakeet** because the chip click did not select or open the row and the row keeps its place.
- Step 7: the **Whisper** row's **Language** chip reads the value you noted in step 5.
- Step 8: the menu lists **Parakeet Unified**, **Parakeet v3**, **Parakeet Redux** and **Parakeet v2**. The pane changes to the **Parakeet v3** size and reads **Not downloaded**, and the action bar names **Download** with the Return key. The row still reads **Active**, because it names the variant in use.
- Step 9: the pane reads **Active** again.
- Step 10: the pane shows **Whisper** with **Set active** and **Delete**, and the panel lists **Set active**, **Delete…**, **Choose variant…**, **Ask about meetings** (Command J), **Show category…** and **Check for model updates**.
- Step 11: an alert appears with **Delete** and **Cancel**. **Cancel** closes it and the **Whisper** row still reads **Downloaded**.
- Step 12: **Precision** sits on its own line under **Language**, in the same label column, and **Download** is the same height as the pane's other controls.
- Step 13: the active downloaded model reads **Active** or **Downloaded** before the quiet wait.
- Step 14: the status still reads **Active** or **Downloaded**, never **Not downloaded**, because idle release removes no file.
- Step 15: the microphone starts at once and the text can follow a few seconds later while the model loads again. The insertion matches the short sentence, with no word missing from the start.
- Step 16: live text, voice detection and speaker names work as before because the meeting start loads its helpers again.
- Step 17: one line reports the idle release and one reports the models loading again, without any transcript content.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the prominent headings and their rules stay with the first rows, the search and the category menu narrow the list, the status column and chips line up, the **Language** chip changes and restores the setting from the row, the **Parakeet** variant menu lists its four variants, the **Precision** label sits on its own line under **Language** with a matching **Download** button, the panel offers the **Whisper** actions and cancelling the delete confirmation leaves the row unchanged. The downloaded status survives idle release and the next dictation and meeting reload their models without losing the opening word.
- FAIL when a category shows no rows, a chip click selects or opens the model, the Language chip does not read back or restore the noted value, a selected model offers no action at all or the precision label wraps or leaves its row. It also fails when **Cancel** removes the model, a downloaded model reads **Not downloaded** after idle release, the first dictation loses its opening word or the meeting helpers do not load again.

### Failure Triage

1. Check that no download or delete is already running, then open **Models** again.
2. Quit and reopen Skilled Transcriber and read the same card once more.
3. Check whether the **Whisper** pane shows a failure line in place of its buttons.
4. For an idle-release failure, check that the quiet wait had no dictation, meeting or import and that no audio session was running when the wait ended.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example only one dictation model is downloaded, a required permission is missing or you cannot leave the app quiet for the idle-release wait.
- Undo: step 7 restores the **Whisper** language value noted in step 5. If the run stops after step 6, choose that noted value yourself. Delete the new dictation and the fixture meeting and recording and any export they produced. The other steps open menus and cancel a confirmation without changing a file.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`transcription-models/models-page.md`](../../feature-catalog/transcription-models/models-page.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Transcription models
- Playbook ID: MUE-020
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `transcription-models/models-page.md`
