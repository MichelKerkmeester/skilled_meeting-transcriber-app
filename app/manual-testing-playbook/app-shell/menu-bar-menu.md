---
title: "MUE-183 -- Menu bar menu"
description: "This scenario checks Menu bar menu for MUE-183: the menu lists the recording row, opens the recent dictations and model pages on click and reaches settings from its Settings item."
version: 1.0.0.0
---

# MUE-183 -- Menu bar menu

---

## 1. OVERVIEW

This scenario checks the panel that opens from the menu bar icon. The panel must show the recording row, and **Recent dictations**, **Dictation model**, **Cleanup model** and **Meeting summary provider** must each open their own page on a click. Its Settings item must open the Settings page.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and its icon shows in the menu bar.
- The dashboard window is closed.
- No meeting is recording.

- Feature ID: MUE-183
- Feature Name: Menu bar menu
- Scenario Objective: The menu bar menu lists the recording, dictation and model rows and its Settings item opens the Settings screen.
- Exact Prompt: `I want to see what the menu bar icon offers and open the Skilled Transcriber settings from it.`

### Exact Command Sequence

1. Click the menu bar icon.
2. Check that the panel shows **Start meeting recording** near the top and **Recent dictations**, **Dictation model**, **Cleanup model** and **Meeting summary provider** below it.
3. Click **Recent dictations** to open its page, then go back with the Back row or Left.
4. Click **Dictation model** to open its page, then go back with the Back row or Left.
5. Click **Cleanup model** to open its page, go back with the Back row or Left, then click **Meeting summary provider** and go back with the Back row or Left.
6. Click **Settings…**.
7. Click the menu bar icon again.

### Expected Signals

- Step 2: the panel lists those rows in that order, with **Settings…** and **Quit Skilled Transcriber** near the bottom. Hovering over a page row opens nothing.
- Step 3: clicking **Recent dictations** opens its page, which shows **No dictations yet** when empty and otherwise a short list of recent dictation texts. The Back row or Left returns to the root page.
- Step 4: clicking **Dictation model** opens its page with an **On this Mac** section and the local models that are on disk. The Back row or Left returns to the root page.
- Step 5: clicking **Cleanup model** opens its page, and clicking **Meeting summary provider** opens a page that lists the meeting backends with the current one marked. Go back with the Back row or Left after each page.
- Step 6: the Settings page opens with the **Find**, **Ask** and **Actions** header and the full-width search header below it. The placeholder reads **Search settings…** on General, **Search settings and models…** on Models and **Search settings and shortcuts…** on Shortcuts.
- Step 7: the same rows are listed again.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the panel lists the recording row and the four page rows, each page opens on a click and goes back with the Back row or Left, and the Settings item opens the Settings page.
- FAIL when a row is missing, a page does not open on a click, a page opens on hover alone or the Settings item does not open the Settings page.

### Failure Triage

1. Click the menu bar icon once more and check the same rows are listed.
2. Quit Skilled Transcriber and open it again, then check the rows return.
3. Check that no meeting is recording, because the recording rows change while one records.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example a menu bar too full to show the Skilled Transcriber icon.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/menu-bar-menu.md`](../../feature-catalog/app-shell/menu-bar-menu.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-183
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/menu-bar-menu.md`
