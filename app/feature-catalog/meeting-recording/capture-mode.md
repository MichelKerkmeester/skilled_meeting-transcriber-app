---
title: "Live meeting or In person"
description: "Each meeting records as a Live meeting, the call audio plus your mic with the speakers split, or In person, the mic alone. The mode is picked on a Today card, from the Up next line's menu or a live row's actions, in the notification or in Settings, and switches while the meeting records."
trigger_phrases:
  - "capture mode"
  - "live meeting or in person"
  - "in person meeting"
  - "switch capture mode"
  - "record the room"
version: 1.0.0.0
---

# Live meeting or In person

## 1. OVERVIEW

Each meeting records as a Live meeting, the call audio plus your mic with the speakers split, or In person, the mic alone, like a voice note.

An event with a meeting link starts as a Live meeting and an event without one as In person, unless **Settings > Meetings > Recording > Capture mode** says otherwise. An upcoming Today card carries the switch at the end of its time line, and its context menu, the Up next line's menu and the Command-K panel list it as "Switch to In person" or "Switch to Live meeting" for an upcoming event, so the mode is picked before the meeting starts. While a meeting records, the mode can switch on the spot. On its page the control beside Stop is the recording bar's capture mode chip with the mode icon, mode word and caret. The chip opens a menu titled "Capture mode, <mode>" whose "Capture mode" section lists Live meeting and In person. The live meeting row's actions offer the switch with Command-L and the floating live transcript carries the segmented control. The meeting page names the mode on that chip, and a finished meeting names it in the header line, such as "Live meeting, then In person".

---

## 2. HOW IT WORKS

`MeetingCaptureModeSwitch` draws two icon segments in a track: `person.2.wave.2` for Live meeting and `person.2` for In person. The selected segment sits on the tinted plate with its outline, as the tinted segmented switch beside it draws, and its tooltip names the mode and its key. It comes in a mini size for a Today card and a compact size for a header and the floating panel.

An upcoming card reads `appState.eventCaptureModes`, the choices kept per event under `MeetingCaptureModeControl.choiceKey`, and falls back to the configured default resolved against the event's link. Each meeting of a repeating event has its own choice. A choice stays with its meeting when a calendar moves or renames it, also when a connected account says so before macOS Calendar and its copy takes the place in the list. A click calls `setCaptureMode(_:forEventID:)` with the key the controller consumes when that event's recording starts, so Join & transcribe, Transcribe only and the notification all start in the chosen mode. The notification's chevron menu adds a "Record as" section with the mode in force checked, because the card has no room beside its title and split button.

A live switch calls `setActiveMeetingCaptureMode`. `MeetingCaptureModeSwitchState` holds the asked-for mode while the engine applies it, so the control moves at once and stays disabled until the answer comes. An accepted switch pauses or resumes the system tap without losing audio and writes the ledger to the meeting row. All boundaries are on the recorded clock, which stands still in a pause. The first call audio after an in-person stretch takes the place the microphone is at, in the chunks, in the recording and in the echo canceller. A microphone that is away at a switch or a pause for a second or longer gets silence up to that moment first, so the clock does not stand still with it. Call audio that is missing when the meeting leaves the call is filled with silence first, so the file of the call audio is as long as the time in the call. A refused switch, for example when call audio cannot start, leaves the engine in its old mode: the control reads that mode back, the page's bar says "Couldn't switch to Live meeting" and an amber mark stays beside the control for four seconds. The floating panel and the notch transcript get the same state through `setMeetingCaptureMode`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-capture-mode-control.swift` | Handler | line 16: MeetingCaptureModeSwitchState keeps a switch in flight and a refusal |
| `native/sources/native-app/design-system/molecules/capture-mode-switch.swift` | Component | line 156: MeetingCaptureModeSwitch draws the icon and named styles with visible Live meeting and In person segments |
| `native/sources/native-app/meetings-today-overview.swift` | Handler | line 1474: timeLine puts the control at the end of a card's time line |
| `native/sources/native-app/controller.swift` | Handler | line 11131: setCaptureMode keeps an event's choice; line 11007: setActiveMeetingCaptureMode switches the live meeting |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1823: liveCaptureMode feeds the recording bar and the page state |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1823: liveCaptureMode feeds the capture mode chip beside Stop and the menu it opens |
| `native/sources/native-app/meeting-capture-mode-control.swift` | Handler | line 16: MeetingCaptureModeSwitchState keeps a switch in flight and a refusal |
| `native/sources/native-app/floating-meeting-transcript-panel.swift` | Handler | line 75: action returns the panel's hit zones for the two segments of the capture mode control |
| `native/sources/native-app/meeting-notification-controller.swift` | Handler | line 69: captureModeMenuEntries builds the Record as section |
| `native/sources/native-app/meeting-session.swift` | Shared | line 716: setCaptureMode switches the tap and writes the boundary |
| `native/sources/transcriber-core/meeting-capture-mode.swift` | Shared | line 12: MeetingCaptureMode, its default and its ledger |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-capture-mode-control-tests.swift` | Automated test | Checks the switch state, the refused-switch readback, the event resolution, the header summary, Command-L, the action items, the panel zones and the notification menu |
| `native/tests/transcriber-tests/meeting-capture-mode-tests.swift` | Automated test | Checks the link rule, the default, the per-event memory and the ledger |
| `native/tests/transcriber-tests/meeting-mode-switch-clock-tests.swift` | Automated test | Checks chunk times, the ledger and the recording around switches and pauses |
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks that a chosen mode survives a move that an account reports first |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/capture-mode.md`
- Origin: fork-added (capture-mode-switch)

Related references:
- [system-audio-capture.md](system-audio-capture.md) - Records the call audio a Live meeting adds to the mic
- [pause-resume-recording.md](pause-resume-recording.md) - Pause keeps its own behavior and is not a mode switch
- [floating-transcript.md](floating-transcript.md) - Shows the transcript with the mode control beside Pause
