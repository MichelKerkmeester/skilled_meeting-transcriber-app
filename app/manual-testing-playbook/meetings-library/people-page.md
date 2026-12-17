---
title: "MUE-238 -- People page"
description: "This scenario checks People page for MUE-238: the page lists the voice this Mac remembers for the fixture person, points to the speaker name switches in Settings and keeps the stored voices when the forget dialog is cancelled."
version: 1.0.0.0
---

# MUE-238 -- People page

---

## 1. OVERVIEW

This scenario checks the **People** screen of the sidebar. It reads the keyboard list of voices and the pane of the fixture person, opens the Command-K panel, follows the voice settings sheet to the speaker name switches in **Settings**, opens the review from that sheet, and cancels the dialog that would forget every voice. It matters because this screen is where a person sees which voices the Mac keeps and where the switches that decide that are.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download

Preconditions:
- Muesli is installed and open.
- A meeting transcription model is downloaded, so an import can run.
- The fixture audio file of the fixture script exists in a folder you choose. One person reads part A and another person reads part B, so the file holds two voices.
- **Remember voices** and **Name speakers automatically** are on while you import that file. Both switches sit in **Settings** under **Meetings**, in **Transcription**. Note their values first.
- Press Command-K and choose **Import audio file…** to import that file. The new meeting is completed. Open it and click **Transcript**, where the two voices appear as `Speaker 1` and `Speaker 2`.
- That meeting lists `Captain Teasel`. Add it with **Edit people…** (Shift-Command-P) on the meeting page, then **Add person**, **Enter a name…**, type `Captain Teasel` and click **Add**, if it is missing.
- `Speaker 1` carries the name `Captain Teasel`. With **Transcript** open, click the `Speaker 1` label above a transcript line, then type `Teasel` in **Search people** and click `Captain Teasel`, if it does not.
- That meeting is the only meeting on this Mac that names a voice.

- Feature ID: MUE-238
- Feature Name: People page
- Scenario Objective: The page lists the fixture person with one stored voice, its voice settings sheet leads to the switches in Settings and to the review, and a cancelled forget dialog leaves the voices in place.
- Exact Prompt: `Show me the voices this Mac remembers and where the speaker name switches are.`

### Exact Command Sequence

1. Click **People** in the sidebar.
2. Click the chevron on the **Meetings** sidebar row so its folder list is closed, then read the rows above and below **People**.
3. Read the list, the pane on the right and the bar at the bottom.
4. Press the down arrow, read the pane and the bar, then press the up arrow.
5. Press the down arrow, press Command-K and read the panel, then press Escape.
6. Press Command-K, choose **Voice settings and calibration…** and read the **Speaker names** section of the sheet.
7. Click **Open Settings** in that section.
8. Read the **Transcription** section of the **Meetings** page in **Settings**.
9. Click **People** in the sidebar, press Command-K, choose **Voice settings and calibration…**, click **Review…** in **Older meetings**, read the sheet that opens and click **Done**. Then press Command-K, choose **Voice settings and calibration…** again and read the **Calibration** section.
10. Click **Forget all voices** in the **Voice data** section, click **Cancel** in the dialog and click **Done**.

### Expected Signals

- Step 1: the screen opens with a search field reading **Search people…** and a chip reading **Everyone** on its right.
- Step 2: with the default order the row directly above **People** reads **Meetings** and the row directly below reads **Dictionary**. With a sidebar order saved before this page existed, **People** sits at the end.
- Step 3: the list opens with a raised block reading **ACTION NEEDED** in amber, **1 unnamed voice**, a line on naming voices and a **Name voice ↵** button. Under it one row reads `Speaker 2` with the fixture meeting title in gray, a day, the Return key and **name**. A second block follows, reading **VOICE MEMORY**, **1 named voice** and **Most heard: Captain Teasel, 1 meeting**, and under it one row reads `Captain Teasel` with its initials in a circle and **1 meeting** and **1 sample** at the right. The `Speaker 2` row is selected and the bar reads **Name voice**.
- Step 4: the down arrow selects `Captain Teasel`; the pane on the right shows the name, **Last heard** with a date, **Samples** reading **1 voice sample**, a line with a **Play** button and a length such as `0:12`, and **Meetings** with the fixture meeting. The bar reads **2 people** on the left and **Rename**, **Play sample**, **Ask** and **Actions** with their keys on the right. The up arrow selects `Speaker 2` again; the pane shows `Speaker 2`, **Not named yet** and **Open meeting**.
- Step 5: the panel lists **Play sample**, **Rename…**, **Merge with…**, **Open a meeting…**, **Delete a sample…** and **Forget voice…**, then **Ask about meetings**, **Review older meetings…**, **Voice settings and calibration…** and **Forget all voices…**. **Delete a sample…**, **Forget voice…** and **Forget all voices…** are drawn in red.
- Step 6: a sheet opens whose **Speaker names** section names **Remember voices, Name speakers automatically, Show live speaker names** with the line **These switches are in Settings, under Meetings.** and an **Open Settings** button. The sheet holds no switch.
- Step 7: the sheet closes and **Settings** opens on its **Meetings** page.
- Step 8: the **Transcription** section holds the rows **Remember voices**, **Name speakers automatically** and **Show live speaker names**, each with a switch.
- Step 9: the voice settings sheet closes and a sheet titled **Review older meetings** opens in its place, then **Done** closes it. **Calibration** shows **Calibration needs confirmed voice samples from at least two meetings.**
- Step 10: a dialog titled **Forget all voices?** opens with a **Forget all voices** button and a **Cancel** button. After **Cancel** and **Done** the list still shows `Captain Teasel` under **Voices**.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the list shows `Captain Teasel` with one stored voice and the pane details it, the arrows and Command-K work, **Cancel** on **Forget all voices?** leaves that row in place, **Open Settings** reaches the three switches and **Review…** opens the review sheet.
- FAIL when the sidebar has no **People** row, a section or the pane is missing, the sheet holds a switch or **Open Settings** lands elsewhere, **Review…** opens nothing, the pane shows no sample or **Cancel** empties the voice list.

### Failure Triage

1. Check that the `Speaker 1` label in the fixture meeting reads `Captain Teasel`. A stored voice comes only from a named label, so a label that still reads `Speaker 1` leaves the person without a sample.
2. Check that **Remember voices** is on now and was on during the import, since voice memory off stores no sample. Turn it on in **Settings** under **Meetings**, in **Transcription**.
3. Check the speech behind `Speaker 1`. A label with a few seconds of speech makes a weak sample, so read part A again at a normal pace, import the file once more and name `Speaker 1` in the new meeting.
4. If the screen shows **Voices could not be loaded.**, quit and reopen muesli and open **People** again.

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
- Playbook ID: MUE-238
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/people-page.md`
