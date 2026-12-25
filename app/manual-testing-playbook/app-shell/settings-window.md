---
title: "MUE-188 -- Settings page and panes"
description: "This scenario checks Settings page and panes for MUE-188: Command-comma opens the Settings page in the main window with an in-page section navigation of eight sections, the sidebar Settings row selects it, section back and forward history works with the mouse buttons, it reopens on the last section, a search finds settings and shortcuts, and links from other screens open it on their section."
version: 1.2.0.0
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
4. Press mouse button 3 or swipe left on the trackpad twice.
5. Press mouse button 4 or swipe right once.
6. Click **Models**, then click **Dictations** in the sidebar, then click **Settings** at the foot of the sidebar.
7. Press Command-F and type `floating`.
8. Clear the field, type `dictation` and read the results.
9. Press Escape once.
10. Open Chat, click the model chip and choose **Connect a provider…**.
11. Make the main window narrower than 1024 points, then wider again.
12. Press Command-K on the Settings page, press Down, then Escape. Click **Models**, press Command-K, read the panel and press Escape. Click **Meetings**, click **Jump to section**, then press Command-K and Escape. Click **Shortcuts**, press Command-K, choose **Find in settings** and type `floating`. Press Command-K, then Escape, then Return. Click **Models**, click **Search models…**, type `whi`, press Command-K, then Escape, and type `sper`. Click **Shortcuts**, click **Record shortcut**, click **Find** in the header and type `floating`.
13. Type `micro` in **Search settings and shortcuts…**, press Down, then Return, then click **Back to results**.

### Expected Signals

- Step 1: the main window shows the Settings page in its content area beside the sidebar, under the Settings header with **Find**, **Ask** and **Actions**, with the full-width **Search settings…** header below it. In a window of 1024 points or more the sections **General**, **Dictation**, **Meetings**, **Appearance**, **Experimental**, **Models**, **Shortcuts** and **About** form a side list beside the section's title and its groups in cards. The sidebar Settings row sits on the selected fill. No separate window opens.
- Step 2: the **Appearance** tab sits on the selected fill and the page shows the **Menu bar and sounds**, **Recording indicator**, **Themes** and **Widgets** sections.
- Step 3: the selection moves to **Experimental**, then **Models**, and each section opens at once.
- Step 4: back steps to **Experimental** and then **Appearance**.
- Step 5: forward returns to **Experimental**.
- Step 6: the page shows the Models list with its own **Search models…** field. Choosing **Dictations** opens the Dictations page, and clicking the Settings row opens the Settings page again on the last section it showed.
- Step 7: Command-F puts the caret in **Search settings and models…** and no search panel opens. The sections show hit counts and the sections with no hit dim, and the page lists **Keep visible when idle** with its switch under **Recording indicator · Appearance**, the word tinted.
- Step 8: settings rows with **dictation** come first under a named header with the total and the source group path and count, then a **Shortcuts** group lists matching shortcuts with their scope, availability and keys. Choosing a setting opens its section scrolled to its heading, and choosing a shortcut opens the Shortcuts section filtered to the query.
- Step 9: the first Escape clears the query and the section's page comes back.
- Step 10: the Settings page opens in the main window on **Meetings** scrolled to **Meeting summaries**, and the Chat window stays open behind it.
- Step 11: below 1024 points the side list gives way to one row of equal section tabs above the full-width search, and the open section, the query and the scroll position stay. Wider again, the side list returns.
- Step 12: the Actions panel opens under **Actions** with a filter field, **Find in settings**, the three zoom commands and the sections with the open one checked. No row is cut, and **More below** names what continues. Down moves the highlight and Escape closes the panel. On **Models** the header holds the only **Actions** button and its panel lists the selected model's commands first, then the Settings commands. On **Meetings** the Actions panel replaces the open **Jump to section** panel. On **Shortcuts**, **Find in settings** puts the caret in **Search settings and shortcuts…** and `floating` lists settings instead of filtering the shortcuts. After Command-K and Escape the caret is still there, and Return opens the selected result. On **Models** the filter reads `whisper`. On **Shortcuts**, **Find** ends the recording, `floating` lists settings and the shortcut keeps its key and its switch. The sidebar **Search** row shows no key cap while Settings is open, and with the sidebar collapsed the magnifying glass's tooltip reads **Search all history** without a key.
- Step 13: the header reads **“micro”** with its result count, **Go to setting** and **Clear**. Down moves the selected row, Return opens that setting's section, and **Back to results** brings the query and its results back.
- A status line under a menu ends on the menu's right edge, and a found history row carries Clear… with a question before it clears.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Settings opens as a page in the main window, the sidebar Settings row selects it, the section navigation switches sections in place, mouse back and forward step the section history, it reopens on the section chosen last, the search lists settings and shortcuts with counts on the sections, and **Connect a provider…** opens Meetings at Meeting summaries.
- FAIL when a Settings page opens, the sidebar Settings row is not selected, a section tab does nothing, back and forward do not step the section history, it reopens on another section, Command-F brings another page forward, `floating` shows **No settings found**, the navigation does not switch between the side list and the tabs at 1024 points, Command-K opens no Actions panel, two panels or two **Actions** buttons show at once, Return opens a row other than the selected one, **Find in settings** or Command-F types into another field, the result keys stop after the panel closes, a field loses its caret after the panel closes, a recording keeps the keys after **Find**, no shortcut is listed for `dictation`, or **Connect a provider…** lands elsewhere.

### Failure Triage

1. Press Command-comma and check the main window's content area shows the Settings page.
2. Check the sidebar Settings row is selected and the View menu still uses Command-1 to Command-8 for the numbered sidebar rows.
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
