---
title: "Related meetings"
description: "The meeting context rail lists up to two other meetings in the open meeting's folder, or meetings that share a participant when the meeting is unfiled."
trigger_phrases:
  - "related meetings"
  - "in folder meetings"
  - "meetings with shared people"
  - "other meetings with the same people"
version: 1.0.0.0
---

# Related meetings

## 1. OVERVIEW

The meeting context rail lists up to two other meetings in the open meeting's folder under the heading In folder name. An unfiled meeting falls back to meetings that share at least one participant.

A user meets it in the right rail of the finished meeting page.

---

## 2. HOW IT WORKS

`ContextRailModel` derives the related rows read-only. `ContextRailModel.relatedRows` keeps at most two rows and fills the folder-relative day label and duration label. For a filed meeting `MeetingDetailView.loadContextRail` reads same-folder siblings from the loaded folder meeting rows and hides the section when there are none. For an unfiled meeting it reads `controller.relatedMeetings`, which joins participants and orders by shared people count, then maps the rows into the same model. Selecting a row calls `controller.showRelatedMeeting`, which opens the chosen meeting only while the origin meeting stays selected. The folder heading chevron returns to that folder in the meetings browser.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-context-rail.swift` | Shared | line 13: ContextRailModel derives related rows, chapter markers and talk time |
| `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-context-rail.swift` | Shared | line 213: MuesliContextRail renders the In folder section and its 44 point list rows |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | loadContextRail reads same-folder siblings and the shared people fallback |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 2504: loadContextRail reads the related rows into the context rail and its navigation opens the chosen meeting |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | `relatedMeetings` reads the rows and `showRelatedMeeting` opens the chosen one |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | The participant join, the suppression filter and the ordering |
| `muesli-native/sources/muesli-core/storage-models.swift` | Shared | `RelatedMeeting` carries the identifier, the title, the start time and the shared names |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/meeting-participant-store-tests.swift` | Automated test | Checks that related meetings use stable identities and ignore removed participants |
| `muesli-native/tests/muesli-tests/meeting-page-tests.swift` | Automated test | Checks the rail related rows, folder title and unfiled fallback |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/related-meetings.md`
- Origin: upstream

Related references:
- [meeting-participants.md](meeting-participants.md) - The people that decide which meetings are related
- [meeting-detail.md](meeting-detail.md) - The meeting detail view that shows the rail
