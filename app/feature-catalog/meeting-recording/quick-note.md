---
title: "Quick note meeting"
description: "Start meeting, Command-N on an uncovered page, starts a meeting recording at once with no calendar event and no detected meeting. The shortcut is disabled while recording or starting and when global search or Meeting Now covers the page. Only the Meetings tab passes a selected folder."
trigger_phrases:
  - "quick note meeting"
  - "quick note"
  - "start a quick note"
  - "record a meeting without a calendar event"
version: 1.0.0.0
---

# Quick note meeting

## 1. OVERVIEW

Start meeting, Command-N on an uncovered page, starts a meeting recording at once with no calendar event and no detected meeting.

A person uses it when a conversation starts without a scheduled event. Command-N works on any uncovered page and is disabled when `isMeetingRecording`, `isMeetingStarting` or `isPageCovered` is true. `isPageCovered` means global search or Meeting Now. Skilled Transcriber opens the new meeting document. The Meetings tab passes its selected folder and other tabs pass no selected folder.

---

## 2. HOW IT WORKS

The person clicks **Start meeting** at the top of the sidebar, presses Command-N on any uncovered page, picks it in the action panel (Command-K) or clicks it in the empty state of a library with no meetings. Every one of them carries the same name. The action is disabled while a meeting is recording or starting. Command-N is also disabled when `isPageCovered` is true, which means global search or Meeting Now. It stays available while an earlier meeting is still processing, and Command-N also works in a narrow window whose open meeting hides the sidebar.

`startQuickNoteMeeting` calls `startMeetingRecordingFromEntryPoint` with the title "Meeting". `SidebarCaptureLogic.folderForNewMeeting` returns `selectedFolderID` only when `tab == .meetings` and nil otherwise. The start path checks onboarding, recording access and a downloaded transcription model. It creates the row with `createLiveMeeting` and starts the capture. Skilled Transcriber suppresses meeting detection while the recording runs, and the new meeting opens in the meeting document.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/controller.swift` | Handler | line 10148: startQuickNoteMeeting starts a meeting titled Meeting |
| `native/sources/native-app/meetings-view.swift` | Handler | The "Start meeting" action passes the selected folder to startQuickNoteMeeting |
| `native/sources/native-app/dashboard-root-view.swift` | Handler | The private `DashboardStartMeetingShortcutView` button calls `startMeetingFromCurrentPage` and declares `.keyboardShortcut("n", modifiers: .command)` |
| `native/sources/native-app/design-system/organisms/sidebar-view.swift` | Shared | `SidebarCaptureLogic.folderForNewMeeting` returns the selected folder only on the Meetings tab |
| `native/sources/native-app/app-state.swift` | Shared | `isPageCovered` identifies global search and Meeting Now |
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
