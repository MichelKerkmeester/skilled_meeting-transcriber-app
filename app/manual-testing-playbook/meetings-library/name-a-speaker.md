---
title: "MUE-212 -- Name a speaker"
description: "This scenario checks Name a speaker for MUE-212: the avatar or name in a transcript row's speaker column opens Search people, names the person who spoke and takes the name back."
version: 1.0.0.0
---

# MUE-212 -- Name a speaker

---

## 1. OVERVIEW

This scenario checks the speaker column of a saved transcript. It names a numbered label after a fixture person, changes one stored line and takes the names back. It matters because a transcript of two voices is only useful when the reader can say who spoke. A chosen name must also never change the words that were said.

---

## 2. SCENARIO CONTRACT

Needs: model-download

Preconditions:
- Skilled Transcriber is installed and open.
- The **Final transcript** row in the **Transcription** section of **Settings** under **Meetings** names a downloaded meeting model.
- **Remember voices** is **On** in **Settings** under **Meetings**. A name still applies with the switch off, but then no voice sample is kept. Note your value first.
- A fixture audio file of the fixture script exists in a folder you choose, with part A read by one person and part B read by a different person, so the import finds two voices. A file read by one person gives a transcript without numbered labels.
- The library holds one completed meeting imported from that file. If the library has none, press Command-K and choose **Import audio file…** to import it.
- `Captain Teasel` and `Doctor Bramble` exist as people of a meeting. Add a missing person with Shift-Command-P on the meeting page, then **Add person**, **Enter a name…**, the name and **Add**.
- The label **Speaker 1** of that meeting holds no name. Click its avatar or name in the speaker column, then **Clear name**, if it already reads a name.
- No meeting is recording and no model download is running.

- Feature ID: MUE-212
- Feature Name: Name a speaker
- Scenario Objective: The speaker-column avatar or name takes Captain Teasel from the Search people panel and reads Speaker 1 again after Clear name, with the words of the line unchanged.
- Exact Prompt: `I want to name the speaker on a transcript line so I can read who said it, then take the name back.`

### Exact Command Sequence

1. Click **Meetings** in the sidebar and open the meeting imported from the fixture audio file.
2. Click **Transcript** and read the speaker gutter turns.
3. Click the avatar or name of **Speaker 1** in a row's speaker column.
4. Read the shared action panel.
5. Type `Teasel` in **Search people** and click `Captain Teasel`.
6. Read the speaker column and the words of the line.
7. Click the avatar or name that now reads `Captain Teasel` and read the panel again.
8. Choose **Just this line**, then choose `Doctor Bramble`.
9. Read that line and the toast, then click **Undo** on the toast.
10. Click the avatar or name that reads `Captain Teasel`, then click **Clear name**.
11. Read the speaker column and the words of the line.
12. Click the avatar or name of **Speaker 1**, choose **New person…**, type `Quillan Voss` in **Name** and click **Add**.
13. Read the speaker column and open **Edit people…** with Shift-Command-P.
14. Close the people panel. Click the avatar or name that reads `Quillan Voss`, choose **New person…**, type `captain teasel` and click **Add**. Open **Edit people…** again and read the list, then close it.
15. Read the speaker column, then click the avatar or name and choose **Clear name**.

### Expected Signals

- Step 2: every saved turn has a leading time-link pill, an avatar and name in the speaker column and message text beside them. The speaker column includes **Speaker 1** and **Speaker 2**.
- Step 3: the shared action panel opens from the avatar or name in the speaker column.
- Step 4: the panel has the query label **Search people** and the placeholder **Search people…**. It lists the fixture people, **New person…** and **Just this line**.
- Step 5: the list narrows to `Captain Teasel`.
- Step 6: every line of that speaker reads `Captain Teasel` in the speaker column. The words of every line stay unchanged and the saved toast offers **Undo**.
- Step 7: the panel lists the people, **New person…**, **Just this line** and **Clear name**.
- Step 8: only the chosen stored line reads `Doctor Bramble`. The other lines keep `Captain Teasel` and the toast offers **Undo**.
- Step 9: Undo puts the chosen line back under `Captain Teasel` without changing its words.
- Step 10: the panel closes after **Clear name**.
- Step 11: the speaker column reads **Speaker 1** again and the words stay unchanged.
- Step 12: **New person…** opens the **New person** alert with a **Name** field and **Add** and **Cancel** buttons. After **Add**, the speaker column reads `Quillan Voss`.
- Step 13: **Edit people…** lists `Quillan Voss` once.
- Step 14: the existing typed name chooses `Captain Teasel` instead of creating a duplicate. The speaker column reads `Captain Teasel` and **Edit people…** still lists one `Captain Teasel`.
- Step 15: **Clear name** returns the speaker column to **Speaker 1** and leaves the words unchanged.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the speaker-column avatar or name takes `Captain Teasel` from the Search people panel and reads **Speaker 1** again after **Clear name**, with the words of the line unchanged. **Just this line** changes one stored line and offers Undo. **New person…** adds a new person and chooses an existing typed name without a duplicate.
- FAIL when the avatar or name opens nothing, the panel lacks **Search people**, a whole-speaker pick changes only one line, **Just this line** changes other lines, Undo does not restore the line, **Clear name** leaves the applied name, the words change or **New person…** duplicates an existing person.

### Failure Triage

1. If no line reads **Speaker 1**, check that part A and part B are read by two different people with a short pause between them and that the meeting is completed.
2. If the avatar or name shows no panel, leave transcript editing first. `MeetingTranscriptView.transcriptTurn` supplies `TranscriptSpeakerPicker.trigger` only in the read view.
3. If **Search people** lists nobody, press Shift-Command-P for **Edit people…** and check both fixture names.
4. If a pick shows **That change could not be saved.**, the store refused the write and the label keeps its stored name.
5. If **Just this line** cannot find its stored line, reopen the meeting and choose a line that has not moved or changed since the panel opened.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded or the imported meeting carries no numbered speaker label.
- Undo: click each named avatar or name in the speaker column and choose **Clear name**. Remove any fixture person you added through **Edit people…**. Delete the fixture meeting with Command-K, then **Delete meeting…**, then **Delete**. Set **Remember voices** back to your value.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/name-a-speaker.md`](../../feature-catalog/meetings-library/name-a-speaker.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-212
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/name-a-speaker.md`
