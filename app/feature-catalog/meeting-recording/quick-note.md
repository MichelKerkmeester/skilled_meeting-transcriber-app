---
title: "Quick note meeting"
description: "Start meeting, Command-N on any page, starts a meeting recording at once, with no calendar event and no detected meeting."
trigger_phrases:
  - "quick note meeting"
  - "quick note"
  - "start a quick note"
  - "record a meeting without a calendar event"
version: 1.0.0.0
---

# Quick note meeting

## 1. OVERVIEW

Start meeting, Command-N on any page, starts a meeting recording at once, with no calendar event and no detected meeting.

A person uses it when a conversation starts without a scheduled event. Skilled Transcriber opens the new meeting document and places the meeting in the folder selected on the Meetings screen.

---

## 2. HOW IT WORKS

The person clicks **Start meeting** at the top of the sidebar or presses Command-N on any page, picks it in the action panel (Command-K), or clicks it in the empty state of a library with no meetings. Every one of them carries the same name. The action is disabled while a meeting is recording or starting. It stays available while an earlier meeting is still processing, and Command-N also works in a narrow window whose open meeting hides the sidebar.

`startQuickNoteMeeting` calls `startMeetingRecordingFromEntryPoint` with the title "Meeting" and the folder selected in the list. The start path checks onboarding, recording access and a downloaded transcription model. It creates the row with `createLiveMeeting` and starts the capture. Skilled Transcriber suppresses meeting detection while the recording runs, and the new meeting opens in the meeting document.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | line 10150: startQuickNoteMeeting starts a meeting titled Meeting |
| `native/sources/native-app/meetings-view.swift` | Handler | The "Start meeting" action passes the selected folder to startQuickNoteMeeting |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | `startMeetingShortcut` keeps Command-N for the whole window |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | createLiveMeeting inserts the live meeting row |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/sidebar-layout-tests.swift` | Automated test | Checks the capture states, the folder a new meeting lands in and where Command-N lives |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/quick-note.md`
- Origin: upstream

Related references:
- [start-stop-meeting.md](start-stop-meeting.md) - Start and stop a meeting recording
- [follow-up-meeting.md](follow-up-meeting.md) - Follow-up meeting
