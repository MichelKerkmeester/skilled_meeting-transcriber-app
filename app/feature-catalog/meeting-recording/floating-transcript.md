---
title: "Transcript beside the indicator"
description: "Hovering the recording indicator during a meeting shows a compact live transcript panel beside it."
trigger_phrases:
  - "transcript beside the indicator"
  - "floating transcript"
  - "show meeting transcript on hover"
  - "meeting transcript panel"
version: 1.0.0.0
---

# Transcript beside the indicator

## 1. OVERVIEW

Hovering the recording indicator during a meeting shows a compact live transcript panel beside it.

A user sees it while a meeting records and uses its header to open the notes, switch between Live meeting and In person, pause or resume, hide the panel or copy the transcript. With a capture mode known the header shows no dot and no "Live" word, while "Paused" appears when paused. The capture mode row under the header shows the dot with the mode label and its detail. Only while no capture mode is known does the header show the dot with "Live" or "Paused".

---

## 2. HOW IT WORKS

`FloatingIndicatorController` owns a `FloatingMeetingTranscriptPanelController` and shows the panel when the pointer rests on the recording pill. The notch indicator hosts its own instance with `usesNotchBackground` set. `FloatingMeetingTranscriptPlacement` puts the panel on the side with room next to the indicator. It applies `screenInset` and clamps the frame to the visible screen.

The header shows "Live transcript" as a button that opens the meeting notes. With a capture mode known it shows no dot and no "Live" word ("Paused" appears when paused), while the capture mode row under the header shows the dot with the mode label and its detail. Only while no capture mode is known does it show the dot with "Live" or "Paused". It also shows a pause button with the help text "Pause meeting" or "Resume meeting", a chevron that hides the panel and a copy control. Under the header, one row holds the model control of the running meeting, and a note when a live model dropped out. The panel stays open while the model list is open. The body lists the captions in order and opens at the bottom.

The panel uses a 360 by 320 point frame from `panelSize`. `FirstMouseHostingView` accepts the first click. `FloatingMeetingTranscriptInteraction` maps a click in the header to dismiss, copy, open meeting or toggle pause by its horizontal position. The "Show transcript on hover" toggle in the Meetings settings pane hides the panel when it is off.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/floating-meeting-transcript-panel.swift` | Handler | line 169: FloatingMeetingTranscriptPanelController hosts the panel and routes its clicks |
| `native/sources/native-app/floating-indicator-controller.swift` | Handler | line 315: meetingTranscriptPanel shows the panel beside the floating indicator |
| `native/sources/native-app/notch-indicator-controller.swift` | Handler | line 283: meetingTranscript hosts the notch variant of the panel |
| `native/sources/native-app/settings-definitions.swift` | Handler | Defines the `meeting_hover_transcript` toggle |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/qol-tests.swift` | Automated test | Checks header click routing, placement and copy text for the floating panel |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/floating-transcript.md`
- Origin: upstream

Related references:
- [meeting-model-choice.md](meeting-model-choice.md) - The control in the panel
- [live-transcript.md](live-transcript.md) - Shows captions in the meeting Live tab
- [pause-resume-recording.md](pause-resume-recording.md) - Pauses and resumes the recording
