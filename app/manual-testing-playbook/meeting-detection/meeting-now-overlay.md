---
title: "MUE-252 -- Meeting now overlay"
description: "This scenario checks Meeting now overlay for MUE-252: a veil over the whole active display shows a due calendar meeting before it starts with the selected theme artwork, offers its capture choice and join or transcribe action, and yields to Dismiss, Snooze, Reduce Motion and an established recording."
version: 1.2.0.0
---

# MUE-252 -- Meeting now overlay

---

## 1. OVERVIEW

This scenario checks that a calendar meeting one minute away raises the Meeting now veil over the whole active display, above every app, with its title, time, countdown, capture choice, join actions and the selected theme's artwork behind the card. It matters because the veil is the loudest prompt for a meeting about to start, it must not hide behind another app, and it must still let the person dismiss it without disturbing a recording already in progress.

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
- Scenario Objective: The veil covers the whole active display one minute before the fixture event starts, shows the selected theme artwork behind its card, shows the title, time, people, countdown, split action, capture switch, **Snooze 1 min** and **Dismiss**, turns the artwork and urgency motion still under Reduce Motion, and Escape closes it without stopping a recording.
- Exact Prompt: `I want Skilled Transcriber to stop me with a prompt over my whole screen when my meeting is about to start, whatever app I am in.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Under **Meeting notifications**, read **Meeting overlay** and **Overlay lead time** and note their values.
3. In Calendar, create the fixture calendar event with a start about one minute from now, a length of 15 minutes and the link in the location field.
4. Bring another app such as Safari to the front, leave Skilled Transcriber in the background and watch the screen for the minute before the start.
5. Read the overlay title, time, people, countdown, primary button, dropdown, capture switch, **Snooze 1 min** and **Dismiss**.
6. Click **Snooze 1 min** and wait 60 seconds while the event still runs.
7. Let a fixture event come due again while you type in the other app, type a few more letters, then press Escape while the overlay is up and check that any established recording keeps running.
8. In **Settings**, **Appearance**, select the **Aurora** theme and let another fixture event come due and check the overlay artwork. Set **Overlay artwork quality** to **Static** and let a fixture event come due again, then turn on **Reduce Motion** in System Settings, Accessibility, Display and let a fixture event come due again.
9. Let a fixture event come due, press Command-Tab to another app while the veil is up, wait a second, type a few letters and press Escape.
10. Let a fixture event come due while you dictate a sentence into a text field of another app, and finish the dictation after the lead time passed.
11. With a second display connected, let a fixture event come due with the pointer on one display, click into a document on the other display and type a sentence. Then rename a file on the desktop of that display, type in a document there while a floating video plays on the display with the veil, and type in a search panel that opens there. Last, press Command-Tab to an app whose document is behind the veil and whose floating video is on the other display, type a few letters and press Escape.
12. Open the delete confirmation of a meeting in Skilled Transcriber before the lead time, let a fixture event come due, and cancel the confirmation.
13. Let an event without a link come due and watch the card from the countdown until two minutes after the start.
14. Restore the theme, the **Overlay artwork quality** tier and the Reduce Motion setting noted before the check.

### Expected Signals

- Step 2: **Meeting overlay** reads on and **Overlay lead time** reads **1 minute before**.
- Step 4: the veil covers the whole display under the pointer, including the menu bar, above the app in front, and that app stays the active app behind it. Under the **Midnight** theme the desktop shows through as dim, blurred shapes and colours, and no text on it can be read.
- Step 5: the card shows the status with the clock and **Starts in 42 sec** at the left and the time range at the right, the event title, the platform row, the attendee stack and names without email addresses, the **Capture** label on its own line above the named **Live meeting** and **In person** segments and the source explanation **Records call audio and your microphone.**, then **Join & transcribe** with its dropdown at the left and **Snooze 1 min** and **Dismiss** with its escape cap at the right. In the last three seconds the clock and line turn amber. With an event without a link the card shows the **No meeting link** badge, **In person** on the Capture line, **Microphone only.** and **Transcribe only** alone. With microphone access off it shows **Microphone access is off.** with **Review access** and **Join only** alone.
- Step 6: the overlay closes for 60 seconds and returns at the start with **Starting now** while the event still runs.
- Step 7: the letters typed after the veil appears reach neither the other app nor a button on the card, Escape closes the overlay without a click first, and a meeting recording that was already running shows its recording state unchanged.
- Step 8: the card stays opaque over the animated aurora background, with the title, countdown and controls on the app's text and control roles. With **Overlay artwork quality** set to **Static**, the background, the urgency layer and the urgency glow all hold still. With Reduce Motion on, they stay still and the entrance animation does not play.
- Step 9: the veil stays, the letters do not land in the other app, and Escape closes the veil without a click.
- Step 10: no veil shows while the dictation runs, the whole sentence lands in the text field, and the veil appears within about a second after it.
- Step 11: the sentence, the file name, the text beside the floating video and the search text all arrive in full while the veil stays on its own display. The letters typed after Command-Tab do not land in the covered document, and Escape closes the veil. The search panel needs Accessibility access for Skilled Transcriber.
- Step 12: no veil shows over the confirmation, and it appears within about a second after the confirmation closes.
- Step 13: the buttons keep their place while the line changes from **Starts in** to **Starting now** and **Started 1 min ago**. The **No meeting link** badge may sit on its own line, and then it does so from the start.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the veil covers the whole active display above the app in front at the configured lead time, carries every listed control, draws the selected theme artwork behind its card, stops the artwork and urgency motion under Reduce Motion, returns after a 60 second snooze and closes on Escape without stopping a running recording.
- FAIL when no veil appears at the lead time, the veil covers only the Skilled Transcriber window or sits behind another app, the Capture label wraps one letter per line, a listed control is missing, Reduce Motion leaves the artwork or urgency motion running, snooze hides it past the event end, Escape does nothing while another app is active, a typed key joins or lands in the covered app, Escape stops working after an app switch, a dictated sentence is lost because the veil appeared, a document, the desktop or a search panel on another display loses its keys, the veil stays away after an alert closed, the buttons move while the clock runs, or Escape ends an established recording.

### Failure Triage

1. Check that the fixture event starts within the next minute and has a link in its location field while **Only show events with a meeting link** is on.
2. Check that **Meeting overlay** is on and **Auto-record calendar meetings** is off, because auto-record keeps its own prompt for a linked event.
3. Check whether another event starts at the same time or a recording is already running, because one overlay shows at a time and a running recording owns the surface.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example no meeting transcription model is downloaded.
- Undo: set **Meeting overlay** and **Overlay lead time** back to the values noted in step 2, put back the theme and Reduce Motion setting noted before step 8, stop any recording started by the scenario from the Skilled Transcriber menu, then delete the fixture calendar event.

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
