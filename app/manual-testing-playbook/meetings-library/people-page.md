---
title: "MUE-217 -- People page"
description: "This scenario checks People page for MUE-217: the table lists the voice this Mac remembers for the fixture person with every field on its row, sorts by a header, edits the name in place, plays the voice on Space, folds out the meetings, points to the speaker name switches in Settings and keeps the stored voices when the forget dialog is cancelled."
version: 1.0.0.0
---

# MUE-217 -- People page

---

## 1. OVERVIEW

This scenario checks the **People** screen of the sidebar. It reads the table of voices, sorts it by a header, edits the fixture person's name in place and puts it back, plays the voice with Space, folds the person's meetings out and in, opens the Command-K panel, follows the voice settings sheet to the speaker name switches in **Settings**, opens the review from that sheet, and cancels the dialog that would forget every voice. It matters because this screen is where a person sees which voices the Mac keeps and where the switches that decide that are.

Design wave check: an empty People page shows the shared borderless empty state No people yet with Name a speaker in a meeting to keep a voice sample on this Mac., Start meeting with Command-N and Import audio, no scope or sort chips and the action bar heading the page with People and the Start meeting primary action, Ask and Actions.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded, so an import can run.
- The fixture audio file of the fixture script exists in a folder you choose. One person reads part A and another person reads part B, so the file holds two voices.
- **Remember voices** and **Name speakers automatically** are on while you import that file. Both switches sit in **Settings** under **Meetings**, in **Transcription**. Note their values first.
- Press Command-K and choose **Import audio file…** to import that file. The new meeting is completed. Open it and click **Transcript**, where the two voices appear as `Speaker 1` and `Speaker 2`.
- That meeting lists `Captain Teasel`. Add it with **Edit people…** (Shift-Command-P) on the meeting page, then **Add person**, **Enter a name…**, type `Captain Teasel` and click **Add**, if it is missing.
- `Speaker 1` carries the name `Captain Teasel`. With **Transcript** open, click the `Speaker 1` label above a transcript line, then type `Teasel` in **Search people** and click `Captain Teasel`, if it does not.
- That meeting is the only meeting on this Mac that names a voice.

- Feature ID: MUE-217
- Feature Name: People page
- Scenario Objective: The table lists the fixture person with one stored voice and every field on the row, a header click sorts it, Return edits the name and Escape puts it back, Space plays the voice, the right arrow folds out the meetings, its voice settings sheet leads to the switches in Settings and to the review, a cancelled forget dialog leaves the voices in place, and a typed email saves with the Manual badge while a malformed one is refused inline.
- Exact Prompt: `Show me the voices this Mac remembers and where the speaker name switches are.`

### Exact Command Sequence

1. Click **People** in the sidebar.
2. Click the chevron on the **Meetings** sidebar row so its folder list is closed, then read the rows above and below **People**.
3. Read the action bar at the top, the table header and the rows.
4. Press the down arrow and read the bar. Click the **Meetings** column header, read the header and the sort chip, then click **Name** twice and read them again.
5. With `Captain Teasel` selected, press Return, type ` Test`, press Escape, read the name, then press Escape again.
6. Press Space, listen, then press Space again. Select **Who is Speaker 2?**, click Play in the action bar and then click Stop, then select `Captain Teasel` again. Press the Right Arrow key, read the line under the row, then press the Left Arrow key.
7. Press Command-K and read the panel, then press Escape.
8. Press Command-K, choose **Voice settings and calibration…** and read the **Speaker names** section of the sheet.
9. Click **Open Settings** in that section.
10. Read the **Transcription** section of the **Meetings** page in **Settings**.
11. Click **People** in the sidebar, press Command-K, choose **Voice settings and calibration…**, click **Review…** in **Older meetings**, read the sheet that opens and press Escape to close it. Then press Command-K, choose **Voice settings and calibration…** again and read the **Calibration** section.
12. Click **Forget all voices** in the **Voice data** section, click **Cancel** in the dialog and click **Done**.
13. Click the **Email** cell of `Captain Teasel`, type `teasel-at-example`, press Return and read the row. Then replace it with `captain.teasel`, an at sign and `example.com`, press Return and read the row. Press Command-K, choose **Edit email**, delete the text, press Return and read the row.

### Expected Signals

- Step 1: the screen opens with a search field reading **Search people or emails…**, a chip reading **Everyone** and a chip reading **Sort: Name, A to Z** on its right.
- Step 2: with the default order the row directly above **People** reads **Templates** and the row directly below reads **Dictionary**. With a sidebar order saved before this page existed, **People** sits at the end.
- Step 3: the header reads **Name**, **Email**, **Source**, **Meetings**, **Last met** and **Voice**, with an up arrow after **Name**. Under it a line in amber reads **NEEDS A NAME 1** and **Play a sample to identify the speaker**, over one row reading **Who is Speaker 2?** with the fixture meeting title, **1**, a day, a play button and **1 sample**. A gray line reads **VOICES 1**, over one row with a triangle, the initials in a circle, `Captain Teasel`, **No email**, **Local**, **1**, a day, a play button and **1 sample**. The **Who is Speaker 2?** row is selected and the bar reads **People** with **1 person · 1 unnamed** beside it on the left and **Play** with **Space** and **Name voice** with the Return key on the right.
- Step 4: the down arrow selects `Captain Teasel` and the bar shows **Edit email**, a button with no key cap, and **Rename** with the Return key. A click on **Edit email** puts the caret in the email, and Escape leaves it. With the window at its smallest width the bar still shows the whole totals, **Rename** and **Actions**, and **Edit email** and **Ask** are in the Actions panel only. After the **Meetings** click the header shows a down arrow after **Meetings** and the chip reads **Sort: Meetings, High to low**, while **Who is Speaker 2?** stays on top. Two clicks on **Name** bring back the up arrow and **Sort: Name, A to Z**.
- Step 5: Return puts the caret in the name inside a raised field and the bar reads **People**, `Captain Teasel · Name` and **Unsaved** once ` Test` is typed, with one **Cancel** and **Save** with Command-S. After the first Escape the field reads `Captain Teasel` again, and after the second the field closes and the row still reads `Captain Teasel`.
- Step 6: the first Space plays the stored sample and the play button turns into a stop button. The second Space stops it. The Right Arrow key turns the triangle down and shows the fixture meeting title and its day under the row. The Left Arrow key folds it in again.
- Step 7: the panel lists **Rename**, **Edit email**, **Play sample**, **Show meetings**, **Merge with**, **Open a meeting**, **Delete a sample** and **Forget voice…**, then **Ask about meetings**, **Review older meetings…**, **Voice settings and calibration…** and **Forget all voices…**. **Delete a sample**, **Forget voice…** and **Forget all voices…** are drawn in red.
- Step 8: a sheet opens whose **Speaker names** section names **Remember voices, Name speakers automatically, Show live speaker names** with the line **These switches are in Settings, under Meetings.** and an **Open Settings** button. The sheet holds no switch.
- Step 9: the sheet closes and **Settings** opens on its **Meetings** page.
- Step 10: the **Transcription** section holds the rows **Remember voices**, **Name speakers automatically** and **Show live speaker names**, each with a switch.
- Step 11: the voice settings sheet closes and a sheet titled **Review older meetings** opens in its place. Escape closes it. **Calibration** shows **Calibration needs confirmed voice samples from at least two meetings.**
- Step 12: a dialog titled **Forget all voices?** opens with a **Forget all voices** button and a **Cancel** button. After **Cancel** and **Done** the table still shows `Captain Teasel` under **VOICES**.
- Step 13: the malformed address keeps the field open with the warning **Enter a full address like** and a sample address under the row, and the bar shows **1 error** with Save off until the text changes. The good address saves, shows on the row and the source badge reads **Manual**. After clearing, the row shows the calendar or contact address it had before, or **No email**.
- Zoom review: with an address half typed, zoom in until the **Email** column leaves and back again. The field moves under the name and back, the caret and the typed text stay, and nothing is saved by the change.
- Layout: the action bar is the first row of the page with a small title, the **Meetings** counts right-align in one column, the play buttons line up down the table, the folded meetings sit under a thin guide with their days in the **Last met** column, and a person with more than five meetings ends the fold in a **Show N more** button that folds out more on a click.
- Library page review: unnamed voices show the speaker label and calendar meeting title on two lines at 200 percent and 520 pt, the bar says Rename with an editing context and Esc hint, the empty state links to Meetings, the compact count keeps the unnamed split, and the search highlight uses the shared component.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the table shows `Captain Teasel` with one stored voice and every field on its row, the header sorts and reverses, Return and Escape edit and restore the name, Space plays and stops the voice, the arrows fold the meetings, Command-K works, **Cancel** on **Forget all voices?** leaves that row in place, a typed email saves with the **Manual** badge and a malformed one is refused inline, **Open Settings** reaches the three switches and **Review…** opens the review sheet.
- FAIL when the sidebar has no **People** row, a group or a column is missing, the unnamed voice moves under the people after a sort, Escape keeps the typed text, the sheet holds a switch or **Open Settings** lands elsewhere, **Review…** opens nothing, Space plays nothing or **Cancel** empties the voice list.

### Failure Triage

1. Check that the `Speaker 1` label in the fixture meeting reads `Captain Teasel`. A stored voice comes only from a named label, so a label that still reads `Speaker 1` leaves the person without a sample.
2. Check that **Remember voices** is on now and was on during the import, since voice memory off stores no sample. Turn it on in **Settings** under **Meetings**, in **Transcription**.
3. Check the speech behind `Speaker 1`. A label with a few seconds of speech makes a weak sample, so read part A again at a normal pace, import the file once more and name `Speaker 1` in the new meeting.
4. If the screen shows **Voices could not be loaded.**, quit and reopen Skilled Transcriber and open **People** again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting on this Mac names a voice.
- Undo: click the chevron on the **Meetings** sidebar row to reopen its folder list. Open the fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**, which removes its voice samples. Set **Remember voices** and **Name speakers automatically** back to your noted values.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/people-page.md`](../../feature-catalog/meetings-library/people-page.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-217
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/people-page.md`
