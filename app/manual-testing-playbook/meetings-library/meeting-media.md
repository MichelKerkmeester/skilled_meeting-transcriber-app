---
title: "MUE-092 -- Meeting video playback"
description: "This scenario checks Meeting video playback for MUE-092: a screen capture recorded with a meeting pauses, resumes, stops and then plays back in the media area."
version: 1.0.0.0
---

# MUE-092 -- Meeting video playback

---

## 1. OVERVIEW

This scenario checks the screen capture controls of a meeting and the video they produce. It records a display during the fixture script, pauses and resumes the capture, stops it and then stops the meeting. After the meeting finishes it opens the closed video card and plays the clip. It matters because the capture is the only record of what was on screen.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Microphone access for Skilled Transcriber is granted in System Settings.
- Screen Recording permission for Skilled Transcriber is granted in System Settings.
- A meeting transcription model is downloaded in **Models**.

- Feature ID: MUE-092
- Feature Name: Meeting video playback
- Scenario Objective: A confirmed screen capture starts, pauses, resumes, stops and the finished clip plays in the media area.
- Exact Prompt: `I want to record my screen during a meeting and then watch that clip back.`

### Exact Command Sequence

1. Click the Skilled Transcriber icon in the menu bar and choose **Start meeting recording** from the panel that opens.
2. Read the fixture script aloud for about fifteen seconds.
3. Press Command-K and choose **Record screen…**.
4. In the sheet choose **Entire displays**, pick a display and click **Record screen**.
5. Click **Pause screen**, then click **Resume screen**.
6. Click **Stop screen** and wait for **Saving screen recording…** to finish.
7. Click the Skilled Transcriber icon in the menu bar and choose **Stop meeting recording** from the panel that opens. Read the warning and confirm Stop recording (or press Command-Delete).
8. Wait until the meeting has finished and read the closed **Screen recording** card with **Show video**, or the closed head line on a short page.
9. Click **Show video**.
10. Click play and read the inline player and controls.

### Expected Signals

- Step 3: a sheet that reads **Choose what to record** opens.
- Step 4: the media area shows **Recording screen** beside a **Pause screen** button and a **Stop screen** button.
- Step 5: the label reads **Screen paused** with a **Resume screen** button, then **Recording screen** with **Pause screen** again.
- Step 6: **Saving screen recording…** shows, then the live recording row goes away. The finished video card does not appear while the meeting is still recording.
- Step 7: the warning offers **Stop recording** and **Cancel**, with **Cancel** as the default. Cancel, Return or Escape leaves the meeting recording running. Only after confirmation does the meeting stop and the panel show **Start meeting recording** again when it is ready.
- Step 8: the finished page shows a closed **Screen recording** card with **Show video**, or the closed head line on a short page. Its player is not loaded yet.
- Step 9: **Show video** opens the card under the audio player and loads the inline player.
- Step 10: the clip plays with its inline controls.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the capture starts only after the sheet, the label switches between **Recording screen** and **Screen paused**, **Stop screen** only saves the clip and removes the live row, and the finished meeting opens a closed video card whose **Show video** control loads a playing inline player.
- FAIL when **Record screen…** opens no sheet, the label never changes on pause, a finished video player appears immediately after **Stop screen** while the meeting is still recording, the meeting stops without confirmation, or no closed card and **Show video** sequence leads to a playing clip after the meeting finishes.

### Failure Triage

1. Check Screen Recording for Skilled Transcriber in System Settings, since a refusal leaves a **Review permissions** button in the media area.
2. Check that the Mac has at least 2 GB of free disk space.
3. Close any open dialog over the meeting window and try **Record screen…** again.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Screen Recording permission for Skilled Transcriber is refused.
- Undo: open the meeting and delete it with **Delete meeting…** in the Command-K panel.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meetings-library/meeting-media.md`](../../feature-catalog/meetings-library/meeting-media.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meetings library
- Playbook ID: MUE-092
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meetings-library/meeting-media.md`
