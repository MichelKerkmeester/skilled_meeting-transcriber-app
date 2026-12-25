---
title: "MUE-190 -- Application menus"
description: "This scenario checks Application menus for MUE-190: the menu bar commands select the Dictations, Meetings and Settings pages and present the search field, and keep the meeting commands greyed while no meeting records."
version: 1.0.0.0
---

# MUE-190 -- Application menus

---

## 1. OVERVIEW

This scenario checks the menu bar tree the app installs: the application menu that opens settings, the **View** menu that opens the seven sidebar destinations with Command-1 to Command-7, the **Edit** menu item that presents the search field and the **Meeting** menu that stays greyed while nothing records. These menus are the only keyboard route to those screens, so a dropped item or a wrong key equivalent costs every user a shortcut.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is installed and open, and setup is finished, so the dashboard opens in place of the setup window.
- No meeting is recording.
- Note the sidebar page that is selected now, so that Undo can return to it.

- Feature ID: MUE-190
- Feature Name: Application menus
- Scenario Objective: The **View** and **Edit** commands select the named dashboard pages and present the search field, and the meeting commands stay greyed while no meeting records.
- Exact Prompt: `I want to move between the main pages from the menu bar and find the search field there.`

### Exact Command Sequence

1. Open the dashboard window and note which page the sidebar highlights.
2. Open the **View** menu and choose **Dictations**.
3. Open the **View** menu and choose **Meetings**.
4. Open the **View** menu, read the destination items, then press Command-2 and Command-3.
5. On any page but Settings, press Command-F.
6. Press Escape to close the search sheet, press Command-J on **Meetings**, click the chat composer, press Command-F, then close the chat window.
7. Open the **Meeting** menu and look at **Stop Recording** and **Discard and Stop Processing…**.
8. Open the **Window** menu and look at **Minimize**, **Zoom**, **Close Window** and **Bring All to Front**.
9. Open the application menu and choose **Settings…**.

### Expected Signals

- Step 2: the dashboard comes forward and the sidebar highlights **Dictations**.
- Step 3: the sidebar highlights **Meetings**.
- Step 4: the menu lists the sidebar rows in sidebar order with ⌘1 to ⌘7, the same numbers each row shows on hover, and in the default order Command-2 makes the sidebar highlight **Templates**, the second row, Command-3 **People**, the third, and Command-5 opens **Dictations**. After dragging a row to a new place, the menu and the hover hints renumber to match.
- Step 5: a search sheet appears over the dashboard with a field that shows **Search all history…**.
- Step 6: the sheet closes and the dashboard returns to its page. In the chat window Command-F opens **Find in chat…**, and the dashboard behind it stays on its page with no search sheet.
- Step 7: **Stop Recording** and **Discard and Stop Processing…** are greyed out and cannot be chosen, with a separator between them and ⌥⌘. on the discard item.
- Step 8: all four window items appear in that menu.
- Step 9: the dashboard comes forward and the sidebar highlights **Settings**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when **Dictations** and **Meetings** select those sidebar pages, Command-3 selects **People**, the third row in the default order, Command-F shows the search field and, in the chat window, Find in chat, and both meeting commands stay greyed while no meeting records.
- FAIL when a **View** command leaves the sidebar on an unchanged page, the search field never appears, Command-F in the chat window opens the search sheet in the dashboard, or **Stop Recording** can be chosen while no meeting records.

### Failure Triage

1. Click the Skilled Transcriber window once so it is frontmost, then open the menu again.
2. Check that setup is finished, because an unfinished setup opens the setup window in place of the dashboard.
3. Check whether a meeting is recording, because the meeting commands stay greyed while none records.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example setup is not finished on this Mac, so every menu command opens the setup window.
- Undo: choose the sidebar page you noted in step 1 again. No library item and no setting changed.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/app-menus.md`](../../feature-catalog/app-shell/app-menus.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-190
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/app-menus.md`
