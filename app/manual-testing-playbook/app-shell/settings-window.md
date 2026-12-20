---
title: "MUE-188 -- Settings page and panes"
description: "This scenario checks Settings page and panes for MUE-188: Command-comma opens the Settings page in the main window with an in-page section navigation of eight sections, the sidebar Settings row selects it, section back and forward history works with the mouse buttons, it reopens on the last section, a search finds settings and shortcuts, and links from other screens open it on their section."
version: 1.1.0.0
---

# MUE-188 -- Settings page and panes

---

## 1. OVERVIEW

This scenario checks that Settings is a regular page of the main window with its own section navigation inside the page, not a separate window. The section tabs must switch sections in place, the sidebar Settings row must select the page, mouse back and forward must step the section history, and the page must come back on the section chosen last. The search must find a setting and a shortcut, and a link from Chat must open the page on its section.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and onboarding is finished.
- The main window shows the Meetings page.

- Feature ID: MUE-188
- Feature Name: Settings page and panes
- Scenario Objective: Command-comma opens the Settings page in the main window content area, its in-page section navigation switches sections in place, section back and forward history works, it reopens on the section chosen last, a search lists matching settings and shortcuts, and Chat's **Connect a provider…** link opens it on Meetings.
- Exact Prompt: `settings should not be a modal just make that a normal page view`

### Exact Command Sequence

1. Press Command-comma.
2. Read the in-page section navigation, then click **Appearance**.
3. Press Right twice after clicking the **Appearance** tab.
4. Press mouse button 3 or swipe right on the trackpad twice.
5. Press mouse button 4 or swipe left once.
6. Click **Models**, then click **Dictations** in the sidebar, then click **Settings** at the foot of the sidebar.
7. Press Command-F and type `floating`.
8. Clear the field, type `dictation` and read the results.
9. Press Escape once.
10. Open Chat, click the model chip and choose **Connect a provider…**.

### Expected Signals

- Step 1: the main window shows the Settings page in its content area beside the sidebar, with the search field on the right and the section tabs **General**, **Dictation**, **Meetings**, **Appearance**, **Experimental**, **Models**, **Shortcuts** and **About**. The sidebar Settings row sits on the selected fill. No Settings page opens.
- Step 2: the **Appearance** tab sits on the selected fill and the page shows the **Recording indicator** and **Appearance** sections.
- Step 3: the selection moves to **Experimental**, then **Models**, and each section opens at once.
- Step 4: back steps to **Experimental** and then **Appearance**.
- Step 5: forward returns to **Experimental**.
- Step 6: the page shows the Models list with its own **Search models…** field. Choosing **Dictations** opens the Dictations page, and clicking the Settings row opens the Settings page again on the last section it showed.
- Step 7: Command-F puts the caret in **Search settings…**. The sections show hit counts and the sections with no hit dim, and the page lists **Keep visible when idle** with its switch under **Recording indicator · Appearance**, the word tinted.
- Step 8: settings rows with **dictation** come first under a named header with the total and the source group path and count, then a **Shortcuts** group lists matching shortcuts with their scope, availability and keys. Choosing a setting opens its section scrolled to its heading, and choosing a shortcut opens the Shortcuts section filtered to the query.
- Step 9: the first Escape clears the query and the section's page comes back.
- Step 10: the Settings page opens in the main window on **Meetings** scrolled to **Meeting summaries**, and the Chat window stays open behind it.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Settings opens as a page in the main window, the sidebar Settings row selects it, the section navigation switches sections in place, mouse back and forward step the section history, it reopens on the section chosen last, the search lists settings and shortcuts with counts on the sections, and **Connect a provider…** opens Meetings at Meeting summaries.
- FAIL when a Settings page opens, the sidebar Settings row is not selected, a section tab does nothing, back and forward do not step the section history, it reopens on another section, Command-F brings another page forward, `floating` shows **No matching settings or shortcuts**, no shortcut is listed for `dictation`, or **Connect a provider…** lands elsewhere.

### Failure Triage

1. Press Command-comma and check the main window's content area shows the Settings page.
2. Check the sidebar Settings row is selected and the View menu still uses Command-1 to Command-9 for the numbered sidebar rows.
3. Quit and reopen the app, then press Command-comma and check the section it opens on.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example onboarding that is not finished, so Settings opens onboarding instead.
- Undo: Nothing to undo.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`app-shell/settings-window.md`](../../feature-catalog/app-shell/settings-window.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: App shell
- Playbook ID: MUE-188
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/settings-window.md`
