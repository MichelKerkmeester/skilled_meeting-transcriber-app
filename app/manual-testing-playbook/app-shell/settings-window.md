---
title: "MUE-207 -- Settings window and panes"
description: "This scenario checks Settings window and panes for MUE-207: Command-comma opens a separate Settings window with a toolbar of eight tabs, Escape or Command-W closes it, it reopens on the last tab, a search finds settings and shortcuts, and links from other screens open it on their tab."
version: 1.1.0.0
---

# MUE-207 -- Settings window and panes

---

## 1. OVERVIEW

This scenario checks that Settings is a separate window, as Raycast's settings are. The toolbar must switch tabs in place, Escape and Command-W must close the window, and the window must come back on the tab chosen last. The search must find a setting and a shortcut, and a link from Chat must open the window on its tab while the main window keeps its page.

---

## 2. SCENARIO CONTRACT

Needs: none

Preconditions:
- Skilled Transcriber is open and onboarding is finished.
- The main window shows the Meetings page.

- Feature ID: MUE-207
- Feature Name: Settings window and panes
- Scenario Objective: Command-comma opens the Settings window over the main window, the toolbar tabs switch in place, Escape or Command-W closes it, it reopens on the tab chosen last, a search lists matching settings and shortcuts, and Chat's **Connect a provider…** link opens it on Meetings.
- Exact Prompt: `I want settings in a window I can open and close quickly, like Raycast, without losing my place in the main window.`

### Exact Command Sequence

1. Press Command-comma.
2. Read the toolbar, then click **Appearance**.
3. Press Right twice after clicking the **Appearance** tab.
4. Press Escape.
5. Press Command-comma.
6. Click **Models**, then press Command-W.
7. Click **Settings** at the foot of the sidebar.
8. Press Command-F and type `floating`.
9. Clear the field, type `dictation` and read the results.
10. Press Escape twice.
11. Open Chat, click the model chip and choose **Connect a provider…**.

### Expected Signals

- Step 1: a separate window opens in front of the main window, 940 by 640 points at 100 percent zoom, with the tabs **General**, **Dictation**, **Meetings**, **Appearance**, **Experimental**, **Models**, **Shortcuts** and **About** and the search field on the right. Minimize and zoom are dimmed. The main window still shows Meetings.
- Step 2: the tab sits on the selected fill and the window shows the **Recording indicator** and **Appearance** sections.
- Step 3: the selection moves to **Experimental**, then **Models**, and each tab opens at once.
- Step 4: the window closes.
- Step 5: the window opens again on **Models**, the tab chosen last.
- Step 6: the Models list shows with its own **Search models…** field and the window closes on Command-W.
- Step 7: the window opens on **Models** again. When an update is waiting, the row carries **Update** and the window opens on **About** or **Models** instead.
- Step 8: Command-F puts the caret in **Search settings…** and the main window stays behind. The title reads **Search**, **Appearance** shows a count, the other tabs dim, and the page lists **Keep visible when idle** with its switch under **Recording indicator · Appearance**, the word tinted.
- Step 9: settings rows with **dictation** come first under a named header with the total and the source group path and count, then a **Shortcuts** group lists matching shortcuts with their scope, availability and keys, and **Shortcuts** shows its count. The Meetings page shows the amber summary destination notice above the API key, a **Jump to section** trigger, the bleed threshold as a percent and a **Muted apps** disclosure with its count. Appearance shows the hover-shortcut reason in the label column of **Show keyboard shortcut on hover**, Experimental shows the Quill prerequisite in the label column, and each blocked setting carries one inline **Review access** action from the shared setting control slots.
- Step 10: the first Escape clears the query and the tab's page comes back. The second closes the window.
- Step 11: the Settings window opens on **Meetings** scrolled to **Meeting summaries**, and the Chat window stays open behind it.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Settings opens as its own window while the main page stays, each tab swaps the page in place, Escape and Command-W close it, it reopens on the tab chosen last, the search lists settings and shortcuts with counts on the tabs, and **Connect a provider…** opens Meetings at Meeting summaries.
- FAIL when Settings fills the main window, a tab does nothing, Escape does not close the window, it reopens on another tab, Command-F brings the main window forward, `floating` shows **No matching settings or shortcuts**, no shortcut is listed for `dictation`, or **Connect a provider…** lands elsewhere.

### Failure Triage

1. Close the window with the red button and press Command-comma again.
2. Check the View menu: Command-1 still opens the first sidebar page in the main window.
3. Quit and reopen the app, then press Command-comma and check the tab it opens on.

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
- Playbook ID: MUE-207
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `app-shell/settings-window.md`
