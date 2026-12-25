---
title: "MUE-081 -- Meeting detail view"
description: "This scenario checks Meeting detail view for MUE-081: the approved page has an 80-point title and metadata header, an inset player and visible tab actions. Shift-Command-C or the Copy button copies and Escape goes back."
version: 1.0.0.0
---

# MUE-081 -- Meeting detail view

---

## 1. OVERVIEW

This scenario checks the approved meeting page: the path bar, the 80 point header with the title, metadata, folder chip and people control, the inset player card, the Notes and Transcript tabs, the notes reading surface with decision and action item rows, the context rail and the action bar in the header under the path bar. It also checks that the Command-K action panel opens under the Actions button, Shift-Command-C or the Copy button copies the shown document and Escape goes back. The meeting page shows the notes block editor with its block handle and the floating notes toolbar that comes with a selection, and the visible page actions beside the tabs.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and it is finished. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.
- That meeting was never summarized, so its notes still hold the transcript.
- No folder holds that meeting.
- No person is attached to that meeting.

- Feature ID: MUE-081
- Feature Name: Meeting detail view
- Scenario Objective: The 80-point header shows the title on its own line with metadata below it. The inset player sits above the tabs and their visible page actions. Shift-Command-C or the Copy button copies the shown document, Command-K lists every action and Escape goes back.
- Exact Prompt: `I want to read one meeting and drive its page from the keyboard.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Select the row of `Lantern Orchard check-in` and press Return.
3. Read the top of the page, the tabs, the notes surface and the rail.
4. Click an empty part of the page and press Shift-Command-C (or click the bar's Copy notes/Copy transcript button), then read the bar.
5. Press Option-Command-1 and read the pane and the bar.
6. Press Command-K, read the panel, type `export` and read what is left, then press Escape once to close the panel.
7. Narrow the window below 760 points and read the header padding, the player card width and the rail.
8. Widen the window again, then click the **Meetings** crumb in the path bar.
9. Click the back chevron, then the forward chevron, then press Command-[ and Command-].
10. Click the **Transcript** tab, then click the avatar or name of `Speaker 2` on any row.
11. Type the first letters of a person, choose them, then click **Undo** on the toast.
12. Press Escape to close the picker.
13. Press Command-K, then press Escape twice.

### Expected Signals

- Step 2: the list is replaced by the meeting page.
- Step 3: the path bar carries back, forward and the trail Meetings, each folder down to the meeting's own, then the meeting title. The header gives the title its own line and one metadata line with the date and time, the length and the folder chip. The avatar stack sits at the trailing edge beside the people count. Below it the 58 point inset player card holds the transport, waveform, time, speed control and space key cap, directly above the **Notes** and **Transcript** tabs with `⌥⌘1` and `⌥⌘2` key caps and the trailing **Add to notes** and **Export** actions. The transcript opens as speaker gutter turns with a time link gutter, a fixed speaker column and message text. Directly under the path bar the page's action bar reads the open tab with **Copy notes** or **Copy transcript**, **Ask** `⌘J` and **Actions** `⌘K`, and nothing runs along the bottom edge.
- Step 4: the bar shows the copy confirmation toast for about three seconds.
- Step 5: the **Notes** tab turns active with its indicator under the line and the pane shows the reading surface.
- Step 6: the panel opens at the top right, directly under the **Actions** button, and lists **Copy notes** `⇧⌘C`, **Show notes**, **Show transcript**, **Ask about this meeting**, then **Export** `⌘E`, **Regenerate summary** `⌘R`, **Regenerate with**, **Change template** `⌘T`, then **Rename…**, **Move to folder** `⇧⌘M`, **Edit people…** `⇧⌘P`, and **Delete meeting…** `⌃X` in coral as the last of the meeting's own rows. The panel holds no edit item while the notes show. While the transcript shows, its Notes group ends with **Edit transcript** `⌥⌘E`, titled **Done editing** during an edit and greyed during a re-transcription or split. Typing `export` leaves **Export** alone. The Escape closes the panel and leaves the meeting page open for the narrow-window check.
- Step 7: the sidebar collapses to the 68 point icon rail, the header padding narrows to 24 points, the player card keeps the page margin on each side and the context rail hides so one pane fills the width. Nothing clips or scrolls horizontally.
- Step 8: the Meetings part is a link, and clicking it opens the library root with no meeting carried over as the selection. Each folder part opens that folder.
- Step 9: back returns to the meeting page, forward returns to Meetings, and the two shortcuts do the same.
- Step 10: the shared action panel has the query label **Search people** and the placeholder **Search people…**. It lists everyone in People, **New person…** and **Just this line**.
- Step 11: every line of `Speaker 2` shows the chosen name, the All speakers filter lists it, and Undo puts `Speaker 2` back.
- Step 12: the picker closes.
- Step 13: The first Escape closes the panel and the second returns to Meetings when no text input holds the keyboard.
- On a meeting whose recording is gone, decisions and chapters show no play mark and chapter times stay as text.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the page draws the path bar with linked crumbs and working history, the 80-point title and metadata header with its people control, the inset player card, the Notes and Transcript tabs with their visible page actions, the notes reading surface and the context rail on a wide window. Shift-Command-C or the Copy button copies the shown document, the narrow rules hold below 760 points and the final Escape returns to Meetings.
- FAIL when an old date meetings column shows, the player card is missing above the tabs, Shift-Command-C or the Copy button copies the other document or nothing, a listed key does nothing, the context rail stays on a narrow window, or the final Escape stays on the page while no field holds the keyboard.

### Failure Triage

1. Click an empty part of the page before Shift-Command-C or Escape, since the title field keeps Return while it holds the caret.
2. Check whether the meeting was summarized earlier, since a summarized meeting shows AI notes and the My notes switch.
3. Widen the window past 760 points when the context rail is missing, since the rail hides below the narrow breakpoint.
4. Confirm the saved recording exists when the player card is missing, since the card shows only for a saved recording.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: Nothing to undo, because the scenario only reads the page and copies its text to the clipboard.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-detail.md`](../../feature-catalog/meetings-library/meeting-detail.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-081
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-detail.md`
