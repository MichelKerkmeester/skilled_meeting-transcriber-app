---
title: "MUE-083 -- Rich text notes editor"
description: "This scenario checks Rich text notes editor for MUE-083: empty notes offer Add notes with no toolbar, a floating bar appears only over a selection, and a *** line becomes a divider that copies back as ***."
version: 1.0.0.0
---

# MUE-083 -- Rich text notes editor

---

## 1. OVERVIEW

This scenario checks the notes editor inside a live meeting: the formatting commands, the style a heading and bold text get and the marker that a bullet and a checkbox line get. These commands sit on the editor itself and appear while the notes are editable: a recording, note-only or failed meeting. The run starts a recording and stops it at the end. The mode-based editor is replaced by the always-editable notes block editor with the floating Notes toolbar over a selection, the block handle and the selection bubble.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is open.
- A meeting transcription model is already downloaded, so a meeting can start.
- Skilled Transcriber holds the macOS Microphone permission.
- The fixture script is at hand, so the meeting you start in step 2 is a fixture recording.
- No meeting is recording.

- Feature ID: MUE-083
- Feature Name: Rich text notes editor
- Scenario Objective: Empty notes show Add notes and no toolbar, the floating bar shows only over a selection, a `***` line shows as a divider and Copy notes writes `***` back.
- Exact Prompt: `I want to take notes in a live meeting and shape them with the formatting buttons.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Press Command-K and check that **Start meeting** carries the Command-N key cap. Press Escape, then press Command-N.
3. Look at the My notes area, then click **Add notes**.
4. Type `Lantern Orchard notes` and press Return, type `***` and press Return, then type `keep the Kestrelite frames`.
5. Select `Kestrelite` with the mouse.
6. Click the **B** button on the bar that appeared. Select the whole line and press Command-B, then press Command-B again. Click **More formatting** (the three dots) on the same bar.
7. Press Escape, click once in the text so no text is selected, then press Command-Shift-M.
8. Click **Copy notes** in the page header, paste into TextEdit and look at the second line.
9. In TextEdit type three lines, `Harbor list`, `-----` and `Second part`, copy them, click at the end of the notes, press Return and paste. Then press Command-Z once and Shift-Command-Z once. Press Command-A and Backspace, wait a second and press Command-Z once.
10. On a new last line type `10:30 Call the supplier`, press Return, type `Send to <team>`, press Return, type `---`, press Return and type `**Owner** Sam` one key at a time.
11. Press Return and type `/usr/local 2 people`. Press Return, type `/`, press Escape, then press Backspace.
12. Without a click, type `/quo` and press Return. Type `Agreed by **Sam** today`, then click at the start of `today` and press Return. Press Command-Shift-M and type `after the quote`. Press Return, type `/div`, press Return and type `Next point`.
13. Point at the quote, click the **+** beside it and choose **Toggle**, since Return and **/** stay inside a quote. Type `Plan`, press Return and type `Hidden Quillmark step`. Click at the start of `Plan`, press Return, then press Backspace.
14. Type `last words` at the end of the notes and at once click **Dictations** in the sidebar. Press Command-[ and read the notes. Then click **Meetings** in the path bar, open the same meeting again and read the notes.
15. Press Command-A and Backspace, then paste these five lines from TextEdit: `## Action items`, `- [ ] Pack the Harbor lamp`, `- [ ] Count the frames`, `| Part | Count |` and `| --- | --- |`. Leave an empty line in TextEdit before the table. Point at the **Action items** heading, click **By owner**, then click **In order**. Click **Add action item**, type `Label the box` and press Return.
16. Click **Meetings** in the path bar, open the same meeting again and look at the table, then click into it. Make the window as narrow as it goes, point at a task and its grip. Drag the grip a short distance and press Escape, then open the grip menu.
17. Click **Stop**. Read the warning and confirm Stop recording (or press Command-Delete).

### Expected Signals

- Step 2: the action panel lists **Start meeting** with its Command-N key cap, then the meeting page opens and the header shows a red dot beside a running timer once the capture starts.
- Step 3: before the click the notes area is one quiet line, **No notes for this meeting**, with an **Add notes** button and no editor frame or toolbar. After the click the editor takes the caret and still shows no toolbar.
- Step 4: the `***` line turns into a thin divider line across the notes column and its characters disappear from view.
- Step 5: a small bar of two rows appears just above the selection: the block type, the marks, the list buttons, the three dots and Ask, then **Improve writing**, **Proofread**, **Shorten** and **Make action item**. In a narrow notes column it is one row with the skills behind the three dots. It is narrower than the notes column and never covers the sidebar.
- Step 6: `Kestrelite` turns bold. The first Command-B turns the whole line bold, the second one takes all of it off, and the **B** button shows as on only in between. More formatting opens a panel under the bar listing To-do, Quote, Callout, Divider and Insert timestamp.
- Step 7: the bar disappears when the selection collapses, and a new line below the notes starts with the current clock time in square brackets. Every line typed before is still there.
- Step 8: the pasted text holds `***` on its own line, byte for byte.
- Step 9: `Harbor list` stays plain text with a thin divider line under it, not a heading, and `Second part` follows below. Command-Z takes the whole paste back and Shift-Command-Z brings the text and the divider back. The cleared notes leave an empty editor, and Command-Z brings all of them back.
- Step 10: the dashes turn into a divider line under `Send to <team>`, and `Owner` turns bold with its stars gone as soon as the second pair of stars is typed.
- Step 11: the block menu opens as soon as **/** stands on its line and closes again once no block matches, and the whole line `/usr/local 2 people` stands in the notes. Escape closes the menu, leaves the **/** and Backspace takes it away, all without a click.
- Step 12: the menu shows **Quote** alone, highlighted, while `/quo` stands in the notes. Return puts the quote in place of `/quo` and nothing else. `Sam` turns bold inside the quote, and `today` moves to a second line of the same quote. The mark and `after the quote` stand below the quote and outside it. `Next point` stands on its own line below a thin divider line.
- Step 13: `Hidden Quillmark step` stands below `Plan` the whole time, and after Return and Backspace the toggle looks as it did before.
- Step 14: both times every line typed since step 4 is there, unchanged, also `10:30 Call the supplier` and `last words`, and `Sam` is still bold with no stars in view.
- Step 15: the heading shows the count of done tasks. By owner shows both tasks under one group of people without an owner, and In order brings the note back as it was. The new task stands directly under the last task of the list.
- Step 16: the table is drawn with a header row until you click into it, then its source shows. The grip shows an open hand on hover and a closed hand during its own drag, and Escape restores the arrow without moving the block. The **+** keeps the arrow. In the narrow window no chip or control covers the words of a task, and the menu of the grip still holds **Insert below** when no **+** stands beside it.
- Step 17: the warning offers **Stop recording** and **Cancel**, with **Cancel** as the default. Cancel, Return or Escape leaves the recording running. Only after confirmation do the timer and the **Stop** button leave the header.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when no toolbar shows without a selection, one word turns bold, both marker lines show as dividers and the copied text holds `***` as typed.
- FAIL when a marker line stays visible as characters or turns the line above it into a heading, when the copy changes the marker characters, or when typed text is missing after the meeting is opened again.

### Failure Triage

1. Click inside a line before choosing a command, since the commands act on the caret or the selection.
2. Press Return at the end of a marked line and check that a fresh line keeps its marker, since the editor continues a marked line only when it holds text.
3. Check that the header shows the running recording timer, since the notes editor takes commands only while the meeting runs.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: after the meeting finishes, click **Meetings** in the sidebar, select the row of the meeting you recorded, press Command-K, choose **Delete meeting…** and click **Delete** in the **Delete Meeting** alert.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/rich-text-editor.md`](../../feature-catalog/meetings-library/rich-text-editor.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-083
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/rich-text-editor.md`
