---
title: "MUE-084 -- Meeting transcript view"
description: "This scenario checks Meeting transcript view for MUE-084: a finished meeting opens on its transcript as speaker gutter turns with time links, a find bar using the shared search highlight, a context rail and following playback, keeps a line added to the end, and a meeting being processed shows no document tabs."
version: 1.0.0.0
---

# MUE-084 -- Meeting transcript view

---

## 1. OVERVIEW

This scenario checks the transcript side of a finished meeting: speaker gutter turns with a fixed time gutter and speaker column, the find bar with the shared search highlight and the speaker filter, following playback, the context rail and an edit that survives a reopen. It ends with a meeting that is still being processed, which shows no document tabs. The fixture meeting was never summarized, so the page opens on the transcript and the added line sits at the end of the text. The transcript tab carries the visible page actions Add to notes and Export, with Copy transcript, Ask and Actions once in the shared header action bar.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and it is finished. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.
- That meeting was never summarized, so it has no written notes of its own.
- One more meeting in the library holds typed notes and no transcript.

- Feature ID: MUE-084
- Feature Name: Meeting transcript view
- Scenario Objective: The page opens on **Transcript** with speaker gutter turns. Each turn has a leading time-link pill, an avatar and name in the speaker column and message text beside them. A line typed into the transcript editor is still the last turn after reopening, and a meeting being processed shows no document tabs.
- Exact Prompt: `I want to read a meeting transcript and add a line to the end of it.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Click the row of `Lantern Orchard check-in`.
3. Read the tabs over the document and the first speaker gutter turn.
4. Press Command-K and choose **Edit transcript**.
5. Press Return at the end of the text and type `We keep the Kestrelite frames.`
6. Click the button that now reads **Done** and read the last gutter turn.
7. Click **Meetings ›** at the top, then click the row again.
8. Read the last gutter turn again.
9. Press Command F and read the bar above the transcript.
10. Type `Kestrelite` into the field whose placeholder reads **Find in transcript**.
11. Press Return twice.
12. Press Escape.
13. Click the time-link pill in the leading time gutter of a turn.
14. Click **Meetings ›** at the top, open the meeting that holds notes and no transcript, and press Command F.
15. Press Escape, then start a new meeting with Command N, speak one sentence, and stop it with the **Stop** button.
16. While the page shows the **Processing on this Mac** banner, read the page and confirm there are no Notes or Transcript tabs, only the progress banner and the notes area.
17. Wait until the **Processing on this Mac** banner is gone and the meeting finishes.

### Expected Signals

- Step 3: **Transcript** is the selected tab, white with a light rule under it. Each speaker gutter turn has a leading time-link pill, an avatar and name such as **Speaker 1** in the speaker column and message text beside them. The normal speaker column is 118 points wide. Narrow pages use a compact gutter and the narrowest pages stack the speaker above the message.
- Step 4: the pane becomes a plain text area holding the transcript. A checkmark button labelled **Done** appears in the header.
- Step 6: the speaker gutter turns return and the last turn holds the words you typed.
- Step 7: the meeting page opens again on the **Transcript** segment.
- Step 8: the last gutter turn still holds the words you typed, with **Unknown speaker** or the preceding speaker's name in its speaker column.
- Step 9: a bar above the transcript holds the search field, a counter, a previous button, a next button and a menu that reads **All speakers**, and the field takes the keyboard focus.
- Step 10: the counter reads a position such as **1 of 2**, the matching words inside the message text carry a tint, and the current match's gutter turn is outlined.
- Step 11: the counter steps to the next match and wraps around after the last one.
- Step 12: the field empties and the tint leaves the words.
- Step 13: the saved audio starts at that turn's moment and the gutter turn the audio has reached is tinted.
- Step 14: the global search panel opens, because that meeting has no transcript to search.
- Step 16: the page shows the **Processing on this Mac** banner with **Recording saved**, **Transcription** (**Transcribing**) and **Summary** (**Waiting for transcript**) rows, the notes area (**No notes for this meeting** with **Add notes** when the new meeting has no typed notes), and no **Notes** or **Transcript** tabs.
- Step 17: the banner is gone and the page now shows the **Notes** and **Transcript** tabs. Clicking **Transcript** shows the new meeting's speaker gutter turns.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the meeting opens on **Transcript** with a leading time-link pill, an avatar and name in the speaker column and message text beside them, the line added in the editor is still the last gutter turn after a reopen, and the processing meeting shows no document tabs.
- FAIL when the page opens on **Notes**, the pane shows no gutter turns, the time or speaker column is missing, the added line is gone after the reopen, or the processing meeting shows document tabs.

### Failure Triage

1. Click **Transcript** again, since the page keeps whichever segment you choose once the notes segment is opened.
2. Read the last line of the text in the editor, since a stray colon turns the words before it into a speaker label.
3. Quit and reopen Skilled Transcriber and open the row again, since an old page can show the text from the previous visit.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: select the `Lantern Orchard check-in` row in **Meetings**, press Control-X and confirm **Delete**, so the edited fixture recording leaves the library. Delete the short meeting of step 15 the same way.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/transcript-view.md`](../../feature-catalog/meetings-library/transcript-view.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-084
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/transcript-view.md`
