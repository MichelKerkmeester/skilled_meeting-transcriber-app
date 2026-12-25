---
title: "Related meetings"
description: "The meeting context rail lists the meetings that share a participant first, under 'With the same people', then the other meetings of the open meeting's folder, five rows to a page. The shared group loads for every meeting, the folder group only when the meeting is filed."
trigger_phrases:
  - "related meetings"
  - "in folder meetings"
  - "meetings with shared people"
  - "other meetings with the same people"
version: 1.0.0.0
---

# Related meetings

## 1. OVERVIEW

A finished meeting names the meetings that share a person with it first, then the other meetings of its folder.

A user meets it in the right rail of the finished meeting page. A page too narrow for the rail has "Related · N" on the line under the date.

---

## 2. HOW IT WORKS

`ContextRailModel.relatedRows` takes the meetings with shared people and the meetings of the folder and returns two groups, "With the same people" and "In <folder name>", without doubles and without the open meeting. The folder group's title falls back to "Related meetings" when the folder has no title. `MeetingDetailView.loadContextRail` reads the first group with `controller.relatedMeetings`, which joins participants and orders by shared people count, and the second from the loaded folder rows. The shared group loads for every meeting, filed or not, and the folder rows are built only when the meeting is filed. The rail shows five rows and "Show more" adds ten. The menu of the narrow page starts with ten and its "Show more" page lists them all with a search field. Selecting a row calls `controller.showRelatedMeeting`, which opens the chosen meeting only while the origin meeting stays selected. The folder heading chevron returns to that folder in the meetings browser.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/context-rail.swift` | Shared | line 15: ContextRailModel derives related rows, chapter markers and talk time |
| `native/sources/native-app/design-system/organisms/context-rail.swift` | Shared | line 261: TranscriberContextRail renders the In folder section and its 44 point list rows |
| `native/sources/native-app/meeting-links-line.swift` | Handler | line 49: MeetingRelatedMenu lists the same two groups on a page without the rail |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 4419: loadContextRail reads the related rows into the context rail and its navigation opens the chosen meeting |
| `native/sources/native-app/controller.swift` | Handler | `relatedMeetings` reads the rows and `showRelatedMeeting` opens the chosen one |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | The participant join, the suppression filter and the ordering |
| `native/sources/transcriber-core/storage-models.swift` | Shared | `RelatedMeeting` carries the identifier, the title, the start time and the shared names |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-participant-store-tests.swift` | Automated test | Checks that related meetings use stable identities and ignore removed participants |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the order of the two groups, that no meeting stands twice and the pages of Show more |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/related-meetings.md`
- Origin: upstream

Related references:
- [meeting-participants.md](meeting-participants.md) - The people that decide which meetings are related
- [meeting-detail.md](meeting-detail.md) - The meeting detail view that shows the rail
