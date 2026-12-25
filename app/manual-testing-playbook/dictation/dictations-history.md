---
title: "MUE-015 -- Dictations history"
description: "This scenario checks Dictations history for MUE-015: a new take appears as one line under TODAY, and the keyboard shows it in full, copies it and deletes it."
version: 1.0.0.0
---

# MUE-015 -- Dictations history

---

## 1. OVERVIEW

This scenario checks that a dictation lands in the history list as one line under the day it was made, and that Command-Y shows it in full, Return copies it and the action panel deletes it. The row has no buttons of its own, so a key that does nothing leaves the text out of reach. It uses one fixture take so no earlier dictation is touched.

Design wave check: with no dictation yet, the page hides counts, filters and formatting tips and centers Dictate into any text field, the cursor line, the Hold and Release to insert gesture row with the configured binding in the prompt key cap, Change shortcut, and the action bar No dictations yet with Ask and Actions.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A local dictation model is downloaded from **Models**.
- Microphone and Accessibility are granted to Skilled Transcriber in System Settings.
- The **Privacy** switch on the **Meetings** page is off.
- Note the active **Date range** filter on **Dictations** before the run.
- TextEdit is open with an empty document.

- Feature ID: MUE-015
- Feature Name: Dictations history
- Scenario Objective: One fixture take shows under **Today**, opens in full with Command-Y, copies on Return and leaves the list after **Delete dictation…**.
- Exact Prompt: `I want to find an earlier dictation in the list and read it again or remove it.`

### Exact Command Sequence

1. Click in the empty TextEdit document.
2. Start a dictation with your dictation shortcut, read aloud the first three fixture lines about the planning check-in, the budget and the Kestrelite frames, then stop it.
3. Open **Dictations** in the sidebar.
4. Press Command-Y.
5. Press Return.
6. Type `the` into the search field, read the row and the search bar, then press Escape twice.
7. Press Command-K and choose **Delete dictation…**.
8. Click **Delete** in the alert.

### Expected Signals

- Step 2: the words you read appear in TextEdit.
- Step 3: the action bar heads the page with the search field under it and a gray line of figures under it, and a **Today** header sits above a one-line row with the time on the left, the start of what you read and **TextEdit** on the right. No row is highlighted at rest. The action bar reads **Copy** with a Return key cap.
- Step 4: the whole text shows under the row.
- Step 5: the action bar at the top reads **Copied** for about three seconds.
- Step 6: the field shows only its caret with no colored ring or border, the row ends its gray text with a count such as **3 matches**, and the search bar shows the total after the field. The first Escape empties the field and the second takes the caret out of it.
- Step 7: the panel lists **Copy**, **Paste to front app** with Command-Return, **Hide details** with Command-Y and **Delete dictation…** in coral with Control-X, and an alert titled **Delete dictation** appears with the text **Are you sure you want to delete this dictation? This cannot be undone.**
- Step 8: the row leaves the list and, when no row is left, the empty state is titled **Dictate into any text field** and the action bar reads **No dictations yet**.
- Library page review: the date filter is a labelled chip beside All apps, the stats strip starts with the period, search highlights every occurrence with a fixed trailing count, the panel header names time and source, paste names the destination, Setup groups formatting and sync, and dismissing a setup tip keeps the slot quiet for the session.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the take shows under **Today**, Command-Y shows it in full, Return shows **Copied** and **Delete** removes the row.
- FAIL when no row appears under **Today**, Command-Y shows nothing more, **Copied** never shows or the row stays after **Delete**.

### Failure Triage

1. Reopen **Dictations** and check whether the row is still missing. Click the search field once if a key does nothing, since the list keys work only while the keyboard sits in the window.
2. Open the date menu and choose **All time** in case a time range hides the row. Restore the filter noted before the run after this check.
3. Check the app filter menu reads **All apps** in case an app filter hides the row.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no local dictation model is downloaded.
- Undo: delete the take with **Delete dictation…** in the action panel, restore the date filter to the value noted before the run and close the TextEdit document without saving.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`dictation/dictations-history.md`](../../feature-catalog/dictation/dictations-history.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Dictation
- Playbook ID: MUE-015
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `dictation/dictations-history.md`
