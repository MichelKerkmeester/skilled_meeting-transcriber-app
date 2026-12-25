---
title: "MUE-039 -- Core Audio tap capture"
description: "This scenario checks Core Audio tap capture for MUE-039: the System Audio permission row reports access and the default tap records another app."
version: 1.0.0.0
---

# MUE-039 -- Core Audio tap capture

---

## 1. OVERVIEW

This scenario checks that the General pane reports the System Audio permission and that a meeting started in a silent room captures sound played by another app. The private aggregate device uses the single name `\(AppIdentity.displayName) System Audio` and tries the device UIDs `com.skilled.transcriber.system-audio-tap` and `com.skilled.transcriber.system-audio-tap-fallback`. These internals and the rebuild retry policy are not checked here.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for Skilled Transcriber in System Settings.
- Headphones are connected and selected as the sound output.
- The fixture audio file holds Part B of the fixture script.
- The fixture script is open and ready to read aloud.

- Feature ID: MUE-039
- Feature Name: Core Audio tap capture
- Scenario Objective: The General pane reports System Audio access and a meeting that starts in silence captures a file another app plays.
- Exact Prompt: `I want to check that Skilled Transcriber has system audio access and that my meeting records what another app plays.`

### Exact Command Sequence

1. Open the menu bar icon and choose **Settings…**.
2. Choose **General** and find **System Audio** under **Permissions**.
3. If the row shows **Grant**, click it and allow the request.
4. Open the menu bar icon and choose **Start meeting recording** while the room is silent.
5. Wait five seconds and look at the meeting header.
6. Play the fixture audio file into the headphones while you read Part A.
7. Click **Stop** in the meeting header.
8. Open **Meetings**, open the new row and click **Transcript**.

### Expected Signals

- Step 2: the **System Audio** row shows **Granted** or a **Grant** button.
- Step 3: the row changes to **Granted** after **Allow** and not before. After an earlier **Don't Allow** the button opens System Settings.
- Step 5: the header still shows the coral **Recording** tag and **Stop**. If macOS asks for system audio, the bar keeps the chosen mode and a note says that system audio waits for your answer. After **Allow** the note goes away, also when you answer later than 30 seconds. After **Don't Allow** the note says **System audio could not start** and offers **Try again** and **Open permissions**.
- Step 8: the transcript holds a line with `four hundred and twenty tokens`.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the **System Audio** row reports **Granted** and the transcript holds a line from the sound that only another app played.
- FAIL when the **System Audio** row is missing while meetings use the tap, or no transcript line carries the played sound.

### Failure Triage

1. Check that the row reads **Granted** after the request, because the tap cannot capture without it.
2. Check that the headphones are the sound output and their volume is audible.
3. Check that no note says **System audio could not start** or **No system audio heard yet**, because the meeting then records the microphone alone. Click **Open permissions** in the note, grant access and click **Try again**.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example the System Audio permission is not granted on this Mac.
- Undo: open **Meetings** and delete the fixture meeting row.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/core-audio-tap.md`](../../feature-catalog/meeting-recording/core-audio-tap.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-039
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/core-audio-tap.md`
