---
title: "MUE-078 -- Meetings screen"
description: "This scenario checks Meetings screen for MUE-078: a row in the meeting list opens the meeting page from the keyboard, Escape returns to the list and the pane copies the meeting's summary."
version: 1.0.0.0
---

# MUE-078 -- Meetings screen

---

## 1. OVERVIEW

This scenario checks the Meetings page of a library that already holds the fixture recording and the way one row opens the meeting page. Every other meeting view is reached from this list, so a row that does not open leaves the rest of the library out of reach. The page header shows the visible page actions and the action bar pattern.

Design wave check: a pristine Meetings library shows one merged pane beside the 252 point folder column with No meetings yet, Record a meeting or use an audio file., Start meeting Command-N and Import audio, the action bar 0 meetings once and no Nothing selected pane. A compact window shows one title-first list beside the 243 point preview with the total, Open meeting and Actions in the header bar, where Ask gives way first and stays on Command-J.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in`. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.

- Feature ID: MUE-078
- Feature Name: Meetings screen
- Scenario Objective: The fixture row opens its meeting page from the keyboard and Escape brings the list back, while the scope menu and the switch change what the page shows and the pane copies the meeting's summary.
- Exact Prompt: `I want to open a meeting from my list and then come back to the list.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar, then click **All meetings** in column 1.
2. Read the action bar at the top of the page, the header row under it and the pane on the right, then scroll the pane's notes to their end.
3. Press the down arrow until the row of `Lantern Orchard check-in` is highlighted, then press Return.
4. Press Escape.
5. Click the scope menu right of the search field and choose **People**.
6. Click **Meetings** in the switch at the top of the People view.
7. Read the small header above the newest group of rows.
8. Type `lantern` into the field whose placeholder reads **Search meetings…**.
9. Clear that field and type `zzz`.
10. Click **Clear search**.
11. Select the row of `Lantern Orchard check-in`, click the copy button right of its title in the pane and read the bar, then paste into a TextEdit window.
12. Press Shift-Command-C, then press Command-K and read the **Meeting** section, then press Escape.

### Expected Signals

- Step 1: the page has no title. One header row with back, forward, the path and the view switch sits at the top, the row with **New folder**, **Move**, **Copy notes**, **Export** and **Ask** under it, then the search field with the sort chip, **All meetings**, **Privacy** and the date menu on its right, the **Up next** card when an event is coming up, and the list holds a title-first row for `Lantern Orchard check-in` with the folder on its secondary line, its people, its start time and its length. An empty library spans the unused panes with one empty state, **Start meeting** first with the Command-N key cap and **Import audio** beside it.
- Step 2: the pane keeps the title, **Date**, **People**, **Folder** and **Template** in place while the notes under a small **Notes** label scroll to their last line with nothing cut, headings, bullets, checkboxes, quotes, tables and code drawn as on the meeting page. A table narrows its columns to fit the pane as far as its words allow. A table still too wide scrolls sideways inside its box with a fade at the right edge. A long code line in the preview pane wraps inside its box so the whole line reads. The **People** row shows each person as a chip with initials and name, two to a line when both whole names fit and one to a line in the narrower pane, with no name cut to a few letters. The action bar at the top reads the place name on the left, and **Open meeting** with a Return key cap and **Actions** with Command-K on the right. **Ask** stands in the row of page actions.
- Step 3: the highlight moves one row per press and Return replaces the list with the meeting page, with a **Meetings ›** crumb and the title at the top.
- Step 4: the meeting list is back on screen with the same row highlighted.
- Step 5: the rows give way to a search field that reads **Search people…**.
- Step 6: the meeting rows and the action bar at the top are back.
- Step 7: the rows sit under an uppercased header that reads **Today**, **Yesterday** or a weekday with its day and month, and each older day has a header of its own.
- Step 8: the list keeps the fixture row and drops every other meeting, and the **Up next** line steps aside.
- Step 9: the empty state reads **No matches for “zzz”** with **Searched in All meetings.** under it and a **Clear search** button.
- Step 10: the field is empty and the full list is back under its day headers.
- Step 11: hovering the button shows **Copy summary (⇧⌘C)** when the notes have a summary heading, else **Copy notes (⇧⌘C)**. After the click it shows a check for a moment and the bar shows **Copied the summary** for about three seconds when the notes have a summary heading, else **Copied the notes**, **Copied the agenda** or **Copied the transcript**. TextEdit receives the summary's markdown without its heading, or the whole text the pane shows.
- Step 12: the bar shows the same toast again. The panel lists **Copy summary** `⇧⌘C` right under **Open meeting**, or **Copy notes** for a meeting whose notes have no summary heading.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when Return opens the meeting page, Escape returns to the list, the scope menu and the switch change what the page shows, and the copy button and Shift-Command-C put the summary on the pasteboard with a toast.
- FAIL when Return leaves the list unchanged, Escape does not bring the list back, the People view cannot be reached and left, or the copy button or Shift-Command-C copies nothing or the wrong text.

### Failure Triage

1. If the arrows fail to move the highlight, close any sheet or multi-line editor first. The Meetings search field itself does not block Up and Down.
2. Quit and reopen Skilled Transcriber, then open the row again, since a fresh window rebuilds the list.
3. Check the sidebar shows **Meetings** highlighted, since another page can hold a stale meeting page.
4. Widen the window to at least 667 points when the pane and its copy button are missing, since a narrower window hides the pane. Shift-Command-C still copies there.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: Close the TextEdit window without saving it.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meetings-screen.md`](../../feature-catalog/meetings-library/meetings-screen.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-078
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meetings-screen.md`
