---
title: "MUE-049 -- Save the meeting recording"
description: "This scenario checks Save the meeting recording for MUE-049: the save choice decides whether the audio of a meeting is kept, dropped or asked about at the end."
version: 1.0.0.0
---

# MUE-049 -- Save the meeting recording

---

## 1. OVERVIEW

This scenario checks the **Save meeting recording** setting on its asking value: at the end of a meeting the app asks **Keep meeting audio?** and **Keep Audio** keeps the audio with the meeting. It matters because the default keeps no audio, so a user who wants playback and re-transcription must change the setting.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and selected in Settings.
- Microphone access is granted to Skilled Transcriber in System Settings.
- No meeting is recording.
- No screen recording will be started for this meeting, because an attached screen recording keeps the audio without the alert.

- Feature ID: MUE-049
- Feature Name: Save the meeting recording
- Scenario Objective: With the asking value set, the end of a meeting shows **Keep meeting audio?** and **Keep Audio** leaves a playable recording on the meeting.
- Exact Prompt: `I want Skilled Transcriber to ask me at the end of a meeting whether it should keep the audio.`

### Exact Command Sequence

1. Open **Settings** and choose **Meetings**.
2. In the **Recording** section, note the current value of **Save meeting recording** and choose **Ask every time**.
3. Click **Meetings** in the sidebar, then press Command-N to start a meeting.
4. Read the fixture script aloud at a normal pace.
5. Click **Stop**.
6. In **Keep meeting audio?**, click **Keep Audio**.
7. Wait until the **Processing** badge is gone and check that an audio player shows under the meeting title.
8. Press Command-K and check for **Show recording in Finder**.
9. Start another meeting, read the fixture script aloud for half a minute, then open Activity Monitor, select Skilled Transcriber and click **Force Quit**.
10. Open Skilled Transcriber again, click **Keep Audio** in **Keep meeting audio?** and open the interrupted meeting.

### Expected Signals

- Step 2: the control shows **Ask every time** and a **Recording format** row appears below it.
- Step 3: the meeting header shows a red dot beside a running timer.
- Step 5: the alert **Keep meeting audio?** appears with **Keep Audio** and **Don't Keep Audio**.
- Step 6: the alert closes.
- Step 7: the **Processing** badge is gone and the audio player is visible.
- Step 8: the panel lists **Show recording in Finder**.
- Step 10: the alert says the recording was interrupted, and the meeting shows an audio player that plays the script.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the alert appears at the stop, **Keep Audio** closes it and the completed meeting shows an audio player and **Show recording in Finder**, and the interrupted meeting plays its audio after the relaunch.
- FAIL when no alert appears at the stop, or when after **Keep Audio** the meeting has no audio player and no **Show recording in Finder** entry, or when the interrupted recording is gone after the relaunch.

### Failure Triage

1. Check that the meeting had no screen recording, because a screen recording keeps the audio without the alert.
2. Check that **Save meeting recording** still shows **Ask every time** before the stop.
3. Check the **Recording format** row, which only shows while the setting keeps audio.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the meeting has a screen recording, which keeps the audio without the alert.
- Undo: set **Save meeting recording** back to the value you noted, then open each fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/recording-save-policy.md`](../../feature-catalog/meeting-recording/recording-save-policy.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-049
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/recording-save-policy.md`
