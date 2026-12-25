---
title: "MUE-054 -- Resume a finished meeting"
description: "This scenario checks Resume a finished meeting for MUE-054: a finished meeting reopens for more recording and the new words join the earlier transcript on the same meeting."
version: 1.0.1.0
---

# MUE-054 -- Resume a finished meeting

---

## 1. OVERVIEW

This scenario checks that **Resume recording** on a finished meeting records a second part onto the same meeting. It matters because the earlier transcript, notes and duration must stay together in one meeting. Without a summary backend the AI notes stay as they are and a warning shows. The transcript check does not depend on them.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A fixture recording of the Lantern Orchard script exists and its meeting is finished.
- A meeting transcription model is downloaded and chosen under **Final transcript** in the **Meetings** pane of Settings.
- **Microphone** and **System Audio** are granted in the **Permissions** section of Settings.
- No meeting is recording and no meeting is being re-transcribed.

- Feature ID: MUE-054
- Feature Name: Resume a finished meeting
- Scenario Objective: Resume adds a new spoken part to the earlier transcript of the same meeting and leaves one meeting row with a longer duration.
- Exact Prompt: `I want to add a second part to a meeting I already finished, without losing the first part.`

### Exact Command Sequence

1. Open Skilled Transcriber, click **Meetings** in the sidebar.
2. Click the fixture meeting of the Lantern Orchard recording.
3. Note the duration shown beside the date in the header, click at the end of the AI notes and type `Call the supplier`.
4. Press Option-Command-R, which the Command-K panel lists as **Resume recording**.
5. Wait until the header shows a running timer and say the last line of the fixture script aloud.
6. Click **Stop** in the header.
7. Wait until the **Notes** and **Transcript** tabs are shown again and compare the duration with the one you noted.
8. Click **Transcript** and read the end of the transcript.
9. When the save setting keeps recordings, open the **Recording part** menu above the player and play both parts.
10. Press Command-K, choose **Restore previous notes** and read the end of the AI notes. When the row is not there, read the notes as they are.
11. With the recording kept, press Command-K, choose **Re-transcribe** with a downloaded model, confirm and read the whole transcript when it is done.

### Expected Signals

- Step 3: the gray line under the title shows the meeting date and a duration, and the Command-K panel lists **Resume recording** with `⌥⌘R`.
- Step 4: the **Stop** control appears and the header shows **Preparing** or a running timer.
- Step 5: the timer in the header keeps running for as long as you speak.
- Step 6: the status chip reads **Processing** briefly.
- Step 7: the **Processing** tag is gone, the **Notes** and **Transcript** tabs are shown and the duration is larger than the value you noted.
- Step 8: the end of the transcript holds the words you just said and the words of the first recording are still above them.
- Step 9: the menu lists one part for each session that saved its audio, and each part plays its own session.
- Step 10: `Call the supplier` is in the AI notes. Without a working summary provider the notes were never replaced, and a warning under the title says so.
- Step 11: the words of the first recording are unchanged and only the text of the resumed part is new.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the earlier transcript is still shown, the new words follow it on the same meeting and the duration is larger than before.
- FAIL when a second meeting row appears, the earlier transcript is replaced, also after step 11, the new words never reach the transcript, a saved part is missing from the menu or the typed line cannot be brought back.

### Failure Triage

1. Reopen the meeting and click **Transcript** again after a minute.
2. Click **Transcript** (or the transcript glyph) during a resumed part and check that your words appear in the live transcript pane.
3. Check **Microphone** in **Permissions**, then resume again and speak one full sentence.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the fixture meeting is still processing, so its panel lists no **Resume recording**.
- Undo: open the fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/resume-meeting.md`](../../feature-catalog/meeting-recording/resume-meeting.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-054
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/resume-meeting.md`
