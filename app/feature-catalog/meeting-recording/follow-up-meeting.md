---
title: "Follow-up meeting"
description: "A completed meeting can start a linked follow-up meeting that carries the earlier notes into the new summary."
trigger_phrases:
  - "follow-up meeting"
  - "start a follow-up"
  - "linked meeting"
  - "continue a meeting thread"
version: 1.0.0.0
---

# Follow-up meeting

## 1. OVERVIEW

A completed meeting can start a linked follow-up meeting that carries the earlier notes into the new summary.

The control sits beside the resume action on a completed meeting. The follow-up is a new meeting row, so the earlier meeting keeps its own recording and notes.

---

## 2. HOW IT WORKS

On a completed meeting, the Command-K panel lists "Start a follow-up" under "Resume recording"; the compact quick notes header keeps it behind the chevron next to its "Resume" button. `canStartFollowUpMeeting` asks `MeetingFollowUpPolicy`, which allows the action only when the status is completed.

`startFollowUpMeeting` creates a new meeting with `createLiveMeeting`, stores `followUpToID` and inherits the predecessor folder. The title comes from `followUpTitle`. It writes "Follow-up: " before the predecessor title and strips repeated prefixes from chained follow-ups. An empty base title becomes "Follow-up meeting".

`carriedContext` seeds the summary prompt with the predecessor notes, but only when the predecessor has structured notes. The text is capped at `maxCarriedNotesLength` characters, and a truncation marker is added when it is cut. A line under the date of the meeting page names the thread: "Follow-up to" with the earlier meeting, "Followed by" with the next one or "Follow-ups · N" with a menu for several, and the number of meetings when the thread holds more than two. Each opens its meeting. A running meeting shows only the meeting it follows.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-follow-up-policy.swift` | Shared | line 25: canStartFollowUp allows a follow-up only from a completed meeting |
| `native/sources/native-app/controller.swift` | Handler | startFollowUpMeeting creates the linked meeting and carries the notes |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | The "Start a follow-up" menu item starts the new meeting |
| `native/sources/native-app/meeting-links-line.swift` | Handler | line 72: MeetingLinksLine draws the thread under the date line |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | createLiveMeeting stores follow_up_to_id and the predecessor record name |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-follow-up-tests.swift` | Automated test | Checks the completed-only gate, the title prefix and the carried notes |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/follow-up-meeting.md`
- Origin: upstream

Related references:
- [resume-meeting.md](resume-meeting.md) - Resume a finished meeting
- [start-stop-meeting.md](start-stop-meeting.md) - Start and stop a meeting recording
