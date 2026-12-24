---
title: "MUE-082 -- Meeting notes editing"
description: "This scenario checks Meeting notes editing for MUE-082: a checkbox line typed into the notes renders as a checkbox row and survives a reopen, and a table, a code block and a rule render as blocks."
version: 1.0.0.0
---

# MUE-082 -- Meeting notes editing

---

## 1. OVERVIEW

This scenario checks how a meeting's notes are drawn from Markdown and that an edit made in the notes editor is kept by the meeting. The fixture meeting was never summarized, so its notes are the title and the transcript, which makes the added line easy to spot. The notes surface is the always-editable notes block editor with the block handles, the floating Notes toolbar that comes with a selection, the selection bubble and visible page actions.

---

## 2. SCENARIO CONTRACT

Needs: recording

Preconditions:
- Skilled Transcriber is open.
- The fixture recording is in the library with the title `Lantern Orchard check-in` and it is finished. Record the fixture script through the app if no such recording is there yet and set that title on the meeting.
- That meeting was never summarized, so its notes still hold the transcript. It is one of your ten newest meetings, so step 8 lists it.
- The `transcriber-cli` binary is available as the root playbook describes.

- Feature ID: MUE-082
- Feature Name: Meeting notes editing
- Scenario Objective: A checkbox line typed into the notes shows as a checkbox row and stays there after the meeting is reopened while the command reports `structured_notes`, and a table, a fenced code block and a rule typed below it render as blocks.
- Exact Prompt: `I want to add a checkbox line to a meeting's notes and find it there later.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar.
2. Click the row of `Lantern Orchard check-in`.
3. Click the **Notes** tab over the document, or press Option-Command-1.
4. Click into the notes text. The notes block editor is always editable, so no edit mode turns on and no Command-K choice is needed.
5. Click at the end of the text, press Return and type `- [ ] send the supplier the new order`.
6. Read the last line. The edit autosaves and there is no **Done** button to click.
7. Click **Meetings ›** at the top, then click the row again and read the end of the notes.
8. Run `transcriber-cli meetings list --limit 10` and read the entry for `Lantern Orchard check-in`.
9. Read the row of controls above the notes.
10. Click the square in front of `send the supplier the new order`.
11. Click **Meetings ›** at the top, then click the row again and read the last line.
12. Click the square in front of that line again.
13. Click **Meetings ›** at the top, then click the row again and read the last line.
14. Click into the notes text. At the end of the text, press Return and type these lines, each on its own line: `### level three`, `#### level four`, `* [ ] star task`, `| Item | Count |`, `| :--- | ---: |`, `| Boxes | 3 |`, an empty line, three backticks, `- [ ] not a task`, `let a: Array<Int> = []`, three backticks, an empty line, `---`, an empty line, `> - quoted point`, `> - [ ] quoted task`, an empty line, `1. first step`, an empty line, three spaces then `detail of the first step` and `2. second step`.
15. Read the end of the notes. The edit autosaves, and there is no **Done** button.
16. Click the square in front of `star task`, then reopen the meeting and read that line.

### Expected Signals

- Step 3: the pane shows the meeting title as a large heading and the transcript text below it.
- Step 4: the notes text takes the caret where you click, still drawn as styled text. No plain-text mode opens, no **Done** button appears and no `⌥⌘E` key cap shows, because `⌥⌘E` is the transcript edit toggle's shortcut.
- Step 6: the last line shows a small empty square followed by the words you typed, drawn as a checkbox row in the styled text.
- Step 7: after reopening, the square and the words are still the last line.
- Step 8: the command exits with status `0`, and its JSON output shows `notesState` as `structured_notes` for `Lantern Orchard check-in`.
- Step 9: no row of controls sits above the notes: **Template** and **Regenerate summary** sit beside the tabs, **Copy notes** sits in the header action bar, and all three are in the Command-K panel, where **Regenerate summary** is greyed out when the summary provider in Settings is not set up. No **AI notes / My notes** switch shows, because nothing was typed during this recording.
- Step 10: the empty square fills with a tick and the words stay as they were.
- Step 11: the last line still carries the tick, so the click saved the notes.
- Step 12: the tick leaves and the square is empty again.
- Step 13: the last line still shows an empty square.
- Step 15: `level three` and `level four` draw as two headings that read apart, `level four` in the quieter gray ink. `star task` shows an empty square like the line above it. The three table lines draw as a table on a slightly raised box with a hairline edge: a semibold header row and `3` right aligned under **Count**. The code block draws in a monospaced font on the same raised box and still reads `- [ ] not a task` with its dash and brackets and `let a: Array<Int> = []` with its angle brackets. The `---` draws as a thin horizontal rule. The two quote lines draw beside one bar as a bullet and an empty square, and the square takes no click. `detail of the first step` starts where the words `first step` start, not at the page edge, and the three lines read as one list with no extra gap before `2. second step`. No backtick, pipe or `>` shows anywhere.
- Step 16: the square in front of `star task` carries a tick after the reopen.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the typed line renders as a checkbox row and is still there after reopening while the command reports the meeting as `structured_notes`.
- PASS for steps 14 to 16 when the two headings read apart, the table, the code block, the rule and the quoted list draw as blocks, the detail line sits under its step, the code keeps every character and the star checkbox keeps its tick.
- FAIL when the line renders as plain text, disappears after reopening or the command still reports `raw_transcript_fallback`, or when a pipe, a backtick, a `>` or the `---` shows as text.

### Failure Triage

1. Click **Notes** again and read the pane, since the transcript segment can stay in front of the notes.
2. Reopen the meeting from the list and read the end of the notes, since the autosave can lag a second behind the typing.
3. Check the line starts with `-`, `*` or `+`, a space and `[ ]`, since a box without the space after the marker renders as plain text.
4. Check the table's second line holds only dashes, colons and pipes, since a table without its delimiter row stays text.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture recording is missing from the library.
- Undo: select the `Lantern Orchard check-in` row in **Meetings**, press Control-X and confirm **Delete**, so the edited fixture recording leaves the library.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-notes.md`](../../feature-catalog/meetings-library/meeting-notes.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-082
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-notes.md`
