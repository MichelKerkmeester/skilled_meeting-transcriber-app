---
title: "Model choice per meeting"
description: "One small control names the live and the final transcription model of a meeting and changes them before, during and after it, or as the default."
trigger_phrases:
  - "choose the transcription model for a meeting"
  - "model choice per meeting"
  - "change the live model"
  - "default transcription model"
  - "which model made this transcript"
version: 1.0.0.0
---

# Model choice per meeting

## 1. OVERVIEW

One small control names the live and the final transcription model of a meeting and changes them before, during and after it, or as the default.

A user meets it in the date line of a live meeting, in the floating transcript, in the header of the meetings overview, on the "Up next" line and card and beside "Start meeting" in an empty library. "Re-transcribe" opens the same list.

---

## 2. HOW IT WORKS

### The two models

"Live text" is the model that writes while people talk. "Final transcript" is the model that writes the finished transcript of the whole recording. The list has one row for each, with its current model and a page of all models behind it. A model that is not downloaded stays in the list with "Download". A Mistral model without a key stays in the list with "Connect". A row also says when a model writes English only or does not write one of the languages the user named, and the live list says that live text has no speaker labels. A page of models opens with its current model highlighted, so Return keeps it. Settings says under each live model what it writes, such as "Live and final transcript".

### During a meeting

A new live model takes over from that moment without a gap in the recording. The final model applies to the whole recording when the meeting ends. When a hosted model is chosen, the line beside the control says that the whole recording goes to Mistral at the end. When recordings are not saved, the audio is kept only until that pass is done or closed. When the control and its line do not fit side by side, the whole line stands under the control. A narrow live page has the control in the date line of the meeting.

### Before a meeting

A choice on an upcoming event is stored with that occurrence and used however the recording starts: by button, by prompt or automatically. "Only the next meeting you start" keeps a choice for the next meeting that starts without an event and is used once. "Use the default" removes a stored choice. It is only used up once a recording runs, so a start that fails keeps it. A choice for an event is dropped a day after the event ends. When a calendar moves the meeting, the choice goes along, also when the list then shows the copy of another account. The choice remembers every copy of its meeting, so it holds after a restart and while an account does not answer. The occurrences of a series each have their own choice. When a whole series moves in macOS Calendar, also while the app is closed, each choice moves to the new time of its meeting, and one already made at that time wins. What was picked for a meeting is also kept with that meeting, for the last 200 meetings, and a resumed meeting uses it again.

### Default and order

"Make this the default" writes the same settings as the rows "Live transcript model" and "Final transcript" in Settings. The choice made during the meeting wins, then the one stored for it, then the default. Changing the default never rewrites a stored choice or a past meeting. When a chosen model cannot run at the start, the default takes over and a note under the control says so with the names that the control uses.

### After a meeting

The meeting header names the model or models that made the transcript, from the `transcription_model` column. A meeting from before that column shows nothing. "Re-transcribe" starts on the model that made the current transcript, and the question before the pass names the model that will run. A final pass that failed shows why, with "Try again" and "Dismiss". A pass that had to wait for another recording starts when the models are free. When the user edits the transcript or the notes before the pass writes its text, the edit stays. Nothing more is sent, no "Try again" is offered and the strip says so. "Re-transcribe" can still replace the edit, because it asks first. A resumed meeting drops the pass that its earlier session still had open.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/meeting-model-control.swift` | Handler | line 23: MeetingModelControl draws the chip and opens the list |
| `native/sources/native-app/meeting-model-menu.swift` | Shared | line 144: MeetingModelMenu builds the one list for every place |
| `native/sources/native-app/meeting-model-choice.swift` | Shared | line 323: MeetingModelResolver holds the order of precedence and the fallback note |
| `native/sources/native-app/meeting-model-choice.swift` | Shared | line 145: MeetingModelChoices stores the choices made before a meeting |
| `native/sources/native-app/meeting-model-controller.swift` | Handler | line 234: chooseLiveModelForActiveMeeting changes the live model of the running meeting |
| `native/sources/native-app/meeting-model-controller.swift` | Handler | line 247: chooseFinalModelForActiveMeeting changes the final model of the running meeting |
| `native/sources/native-app/meeting-model-controller.swift` | Handler | line 347: startFinalPass runs the final model over the finished recording |
| `native/sources/native-app/meeting-session.swift` | Shared | line 607: setLiveModel swaps the live model without touching the recorder |
| `native/sources/native-app/meeting-model-surfaces.swift` | Handler | line 134: MeetingModelStrip is the line under the recording bar |
| `native/sources/native-app/meeting-model-surfaces.swift` | Handler | line 217: FloatingMeetingModelRow is the row in the floating transcript |
| `native/sources/native-app/meeting-model-surfaces.swift` | Handler | line 250: MeetingStartModelControl is the control before a meeting |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 6277: updateMeetingTranscriptionModel stores which model made the transcript |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-model-choice-tests.swift` | Automated test | Checks the order of precedence, the stored choices, the fallback notes and the rows of the list |
| `native/tests/transcriber-tests/meeting-model-controller-tests.swift` | Automated test | Checks changes during a meeting, the final pass, Retry, waiting passes and the default against a stand-in service |
| `native/tests/transcriber-tests/meeting-model-render-shots.swift` | Automated test | Draws the control, its lists and its notes for the screenshot reference |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/meeting-model-choice.md`
- Origin: fork-added (meeting-model-choice)

Related references:
- [../transcription-models/mistral-backend.md](../transcription-models/mistral-backend.md) - The hosted models in the list
- [live-transcript.md](live-transcript.md) - Shows the live text
- [../meetings-library/re-transcription.md](../meetings-library/re-transcription.md) - Runs another model over a saved recording
- [../meetings-library/automatic-full-pass.md](../meetings-library/automatic-full-pass.md) - The pass after a meeting
