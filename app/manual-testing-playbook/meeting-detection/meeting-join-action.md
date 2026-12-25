---
title: "MUE-074 -- Default join action"
description: "This scenario checks Default join action for MUE-074: the chosen action becomes the join action on the upcoming Today card of the Meetings page, while the other two stay in the action panel."
version: 1.0.0.0
---

# MUE-074 -- Default join action

---

## 1. OVERVIEW

This scenario checks that the **Default action** setting decides which of the three meeting actions the **Up next** line of the Meetings page shows and that the other two stay in the line's menu. A person who joins calls in another client needs **Transcribe only** to record without opening a browser, so an action that still joins is a wasted click and a stray browser window.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, model-download, permission, recording

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted, so Skilled Transcriber can read the calendar that holds the fixture event.
- A meeting transcription model is downloaded and the **Transcription** section on the **Meetings** pane names a model.
- Microphone access is granted to Skilled Transcriber.
- **Default action** reads **Join & transcribe** and no meeting recording is running.

- Feature ID: MUE-074
- Feature Name: Default join action
- Scenario Objective: After **Default action** is set to **Transcribe only**, the event's **Today** card shows **Transcribe only** as its action, its menu keeps the other two actions, and Command-T alone starts a recording without opening a browser.
- Exact Prompt: `I join my calls in another app and I want the join button in Skilled Transcriber to record without opening a browser.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Under **Meeting notifications**, read **Default action** and note its value. It reads **Join & transcribe**.
3. Set **Default action** to **Transcribe only**.
4. In Calendar, create the fixture calendar event with a start five minutes from now, a length of 15 minutes and the link in the location field.
5. Click **Meetings** in the sidebar and click **All meetings** in column 1.
6. Read the action shown on the **Up next** line.
7. Right-click the **Up next** line and read the actions the menu offers.
8. Press Escape, then press Command-T once.

### Expected Signals

- Step 2: the caption under the row reads **Used in notifications and on Today's upcoming meetings.** followed by the hint to choose **Transcribe only** when joining in another browser.
- Step 3: **Default action** now reads **Transcribe only**, and the caption keeps only its first sentence.
- Step 6: the card shows **Transcribe only** as its action with the Return key cap.
- Step 7: the menu lists **Join & transcribe**, **Join only** and **Transcribe only** for that event, next to **Add to meetings** and **Hide from Today**, plus **Add to folder** when the library already has a folder.
- Step 8: a Skilled Transcriber window opens on the new meeting and no browser window appears, and the Skilled Transcriber menu then offers **Stop meeting recording**.
- In the prompt's chevron menu Transcribe only shows the waveform glyph.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the card shows **Transcribe only**, its menu keeps the other two actions and Command-T starts a recording in one press without opening a browser.
- FAIL when the card does not show **Transcribe only** or its menu is missing one of the other actions, or Command-T opens a browser instead of starting a recording.

### Failure Triage

1. Check the fixture event in Calendar. Without a link in its location field the event does not show on the **Up next** line at all while **Only show events with a meeting link** is on, which is the default.
2. Check that no meeting recording is running. While a recording runs no second one can start, so the card keeps only the part of the default that does not record: **Add to meetings** with **Transcribe only** set, **Join only** with a join default.
3. Check the **Transcription** section on the **Meetings** pane. When no model is ready, the click shows an alert titled **Meeting failed to start** instead of a recording.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: set **Default action** back to the value noted in step 2. Open the Skilled Transcriber menu and click **Stop meeting recording**. When the meeting has finished processing, open it on the **Meetings** page, press Command-K, choose **Delete meeting…** and confirm with **Delete**. Then delete the fixture calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/meeting-join-action.md`](../../feature-catalog/meeting-detection/meeting-join-action.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-074
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/meeting-join-action.md`
