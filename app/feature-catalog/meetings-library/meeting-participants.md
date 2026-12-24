---
title: "Meeting participants"
description: "The meeting participants control lists the people attached to a meeting and lets the user add, remove and find them."
trigger_phrases:
  - "meeting participants"
  - "add people to a meeting"
  - "find participants"
  - "meeting attendees"
version: 1.0.0.0
---

# Meeting participants

## 1. OVERVIEW

The meeting participants control lists the people attached to a meeting and lets the user add, remove and find them.

The user opens it with "Add people" in the header of a meeting without people, with "Edit people…" in the menu under the people count, with Shift-Command-P, or with "Edit people…" on a row of the Meetings list, which opens the meeting with the sheet up.

---

## 2. HOW IT WORKS

The header reads "Add people" when the meeting has no participants. Otherwise it shows the faces and a count. A face opens the card of that person. The count opens a menu with one row per person, drawn with their initials, and "Edit people…" as the last row. The editor is a "People" sheet with a row per participant and a remove button on each. The sheet stays inside the window at every zoom and its list scrolls.

A recording that starts for a calendar meeting takes over the people invited to it, from macOS Calendar or from a connected account. When both have the meeting, the people of both copies count once each, whichever copy the list shows. A meeting page made before the start follows a change of the invited people when macOS Calendar reports one. It loses people only once every calendar has answered about the time of the meeting since the app started. Until then, such as after a start without a connection, people are only added. The page follows once more when the last answer arrives. A person you removed stays removed.

The "Add person" menu offers "Enter a name…", "Choose from Contacts…" and "Create new contact…". A typed name is attached as a manual participant. A chosen contact is resolved through `MeetingContactResolver` and attached with `attachMeetingParticipant`. Attaching or removing a person posts `.meetingParticipantsDidChange` and the view reloads.

The "Find participants" button sends part of the transcript and manual notes to the configured provider. Each suggestion shows an info button that opens its excerpt on a line under the row, an "Add" menu with "Add as new person" or a matching person and a dismiss button. The sheet always shows "AI may send part of this meeting to your provider."

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-participants-view.swift` | Handler | line 24: MeetingPeopleSheet shows the people, the ways to add one and the suggestions |
| `native/sources/native-app/meeting-contact-resolver.swift` | Shared | `MeetingContactResolver` resolves a contact through the contacts store before it is attached |
| `native/sources/native-app/controller.swift` | Handler | Reads and writes participants off the main actor and posts the change notification |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | `attachMeetingParticipant` and `removeMeetingParticipant` store the people rows |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-participant-store-tests.swift` | Automated test | Covers attach, remove, suggestions and merge behavior |
| `native/tests/transcriber-tests/meeting-detail-chrome-tests.swift` | Automated test | Opens the sheet from Add people and from the Meetings list, and holds its size inside the window |
| `native/tests/transcriber-tests/meeting-notification-controller-tests.swift` | Automated test | Checks that a meeting an account showed first is recorded with the guests of the Mac's copy |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/meeting-participants.md`
- Origin: upstream

Related references:
- [meeting-detail.md](meeting-detail.md) - Shows notes, transcript and media for one meeting
- [people-directory.md](people-directory.md) - Browses the people found in meetings
