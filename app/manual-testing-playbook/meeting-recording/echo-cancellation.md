---
title: "MUE-045 -- Echo cancellation"
description: "This scenario checks Echo cancellation for MUE-045: the speaker playback that the microphone hears is removed before the transcript is written."
version: 1.0.0.0
---

# MUE-045 -- Echo cancellation

---

## 1. OVERVIEW

This scenario checks that audio played by the Mac's speakers is removed from the microphone track before it reaches the transcript. Echo cancellation helps prevent duplication rather than guaranteeing that every remote sentence would appear twice without it. The separate microphone bleed filter can remove repeated lines too, so this scenario turns that filter off to isolate AEC. Echo cancellation has no setting and runs in every meeting that captures the microphone.

---

## 2. SCENARIO CONTRACT

Needs: recording, model-download, permission

Preconditions:
- Skilled Transcriber is installed and open.
- A meeting transcription model is downloaded and selected in Settings.
- Microphone access is granted to Skilled Transcriber in System Settings.
- A fixture audio file of part B exists and plays through the Mac's speakers.
- No headphones are connected and the speaker volume is comfortable.
- **Identify in-room speakers** is off in Settings.
- In **Settings** under **Meetings**, note the value of **Filter speaker bleed from mic lines** and turn it off. `microphoneBleedFilterEnabled` defaults to true and `TranscriptReconciler` applies `MicrophoneBleedFilter` separately from `neuralAec`.
- No meeting is recording.

- Feature ID: MUE-045
- Feature Name: Echo cancellation
- Scenario Objective: Speaker playback that the microphone hears does not appear a second time on the microphone lines of the transcript.
- Exact Prompt: `I want to play the other speaker through my Mac speakers and still get a transcript where their words are not repeated as mine.`

### Exact Command Sequence

1. Open the part B fixture audio file in QuickTime Player but do not play it yet.
2. Click **Meetings** in the sidebar, then press Command-N to start a meeting.
3. Wait for the running timer in the meeting header.
4. Start playback of part B through the Mac's speakers.
5. Read part A of the fixture script aloud at a normal pace, close to the microphone.
6. Click **Stop** when both parts end.
7. Wait for **Completed**, then click **Transcript**.
8. Read the lines labelled **You**.

### Expected Signals

- Step 2: a new meeting opens.
- Step 3: the meeting header shows a red dot beside a running timer.
- Step 4: part B is audible from the Mac's speakers.
- Step 6: the status changes to **Processing**.
- Step 7: the status shows **Completed** and the transcript opens.
- Step 8: the **You** lines hold the part A words and no part B sentence.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the lines labelled **You** contain only the words you read from part A, and no part B sentence appears on a **You** line.
- FAIL when a part B sentence appears on a **You** line, so the speaker playback was transcribed as your own speech.

### Failure Triage

1. Check that part B played through the Mac's speakers and not through headphones.
2. Check that the meeting microphone is the built-in microphone that can hear the speakers.
3. Find a part B phrase such as `four hundred and twenty tokens` in the transcript and note which label it carries.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no fixture audio file of part B is ready to play through the speakers.
- Undo: restore **Filter speaker bleed from mic lines** to the value you noted. Then open the fixture meeting, press Command-K, choose **Delete meeting…** and confirm **Delete**.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-recording/echo-cancellation.md`](../../feature-catalog/meeting-recording/echo-cancellation.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting recording
- Playbook ID: MUE-045
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-recording/echo-cancellation.md`
