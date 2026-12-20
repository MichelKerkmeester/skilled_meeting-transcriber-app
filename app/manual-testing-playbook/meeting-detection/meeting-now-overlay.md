---
title: "MUE-252 -- Meeting now overlay"
description: "This scenario checks Meeting now overlay for MUE-252: a full-window prompt inside Skilled Transcriber shows a due calendar meeting before it starts, offers its join or transcribe action, and yields to Dismiss, Snooze and an established recording."
version: 1.0.0.0
---

# MUE-252 -- Meeting now overlay

---

## 1. OVERVIEW

This scenario checks that a calendar meeting one minute away raises the full-window overlay inside Skilled Transcriber, with its title, time, countdown and join actions. It matters because the overlay is the loudest prompt for a meeting about to start, and it must still let the person dismiss it without disturbing a recording already in progress.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, model-download, permission, recording

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted, so Skilled Transcriber can read the calendar that holds the fixture event.
- A meeting transcription model is downloaded with **Models**.
- Microphone access is granted for Skilled Transcriber in System Settings.
- On the **Meetings** pane under **Meeting notifications**, **Meeting overlay** is on and **Overlay lead time** reads **1 minute before**.
- **Auto-record calendar meetings** is off and no meeting recording is running.

- Feature ID: MUE-252
- Feature Name: Meeting now overlay
- Scenario Objective: The overlay covers the Skilled Transcriber window one minute before the fixture event starts, shows the title, time, people, countdown, split action, capture switch, **Snooze 1 min** and **Dismiss**, and Escape closes it without stopping a recording.
- Exact Prompt: `I want Skilled Transcriber to stop me with a full window prompt when my meeting is about to start, without taking over the rest of my Mac.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Under **Meeting notifications**, read **Meeting overlay** and **Overlay lead time** and note their values.
3. In Calendar, create the fixture calendar event with a start about one minute from now, a length of 15 minutes and the link in the location field.
4. Leave Skilled Transcriber in the background and watch the Skilled Transcriber window for the minute before the start.
5. Read the overlay title, time, people, countdown, primary button, dropdown, capture switch, **Snooze 1 min** and **Dismiss**.
6. Click **Snooze 1 min** and wait 60 seconds while the event still runs.
7. Press Escape while the overlay is up and check that any established recording keeps running.

### Expected Signals

- Step 2: **Meeting overlay** reads on and **Overlay lead time** reads **1 minute before**.
- Step 4: Skilled Transcriber comes to the front once and the overlay covers the whole window, including the sidebar and the bottom edge, while the rest of the Mac stays usable.
- Step 5: the overlay shows one stable status line with **Starts in 42 sec** at the left and the time range at the right, the event title, the platform row, the attendee stack and names without email addresses, the **Capture** block with the named **Live meeting** and **In person** segments and the source explanation **Records call audio and your microphone.** above **Join & transcribe** with its dropdown, **Snooze 1 min** and **Dismiss** with its escape cap. With an event without a link the overlay shows **No meeting link**, **In person**, **Microphone only.** and **Transcribe only** alone.
- Step 6: the overlay closes for 60 seconds and returns at the start with **Starting now** while the event still runs.
- Step 7: the overlay closes and a meeting recording that was already running shows its recording state unchanged.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the overlay appears inside the Skilled Transcriber window at the configured lead time, carries every listed control, returns after a 60 second snooze and closes on Escape without stopping a running recording.
- FAIL when no overlay appears inside the Skilled Transcriber window at the lead time, a listed control is missing, snooze hides it past the event end, or Escape ends an established recording.

### Failure Triage

1. Check that the fixture event starts within the next minute and has a link in its location field while **Only show events with a meeting link** is on.
2. Check that **Meeting overlay** is on and **Auto-record calendar meetings** is off, because auto-record keeps its own prompt for a linked event.
3. Check whether another event starts at the same time or a recording is already running, because one overlay shows at a time and a running recording owns the surface.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: set **Meeting overlay** and **Overlay lead time** back to the values noted in step 2, stop any recording started by the scenario from the Skilled Transcriber menu, then delete the fixture calendar event.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/meeting-now-overlay.md`](../../feature-catalog/meeting-detection/meeting-now-overlay.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-252
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/meeting-now-overlay.md`
