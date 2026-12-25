---
title: "Name a speaker"
description: "The avatar or name in a transcript row's speaker column opens the shared people panel that names the person who spoke."
trigger_phrases:
  - "name a speaker"
  - "who is this speaker"
  - "click a speaker label"
  - "clear a speaker name"
version: 1.0.0.0
---

# Name a speaker

## 1. OVERVIEW

The avatar or name in a transcript row's speaker column opens the shared people panel that names the person who spoke.

A user meets it on the approved meeting page. Every saved turn keeps its time link in the leading gutter, its avatar and name in the speaker column and its message text beside them.

---

## 2. HOW IT WORKS

### The speaker column

`MeetingTranscriptView.transcriptTurn` builds each saved row through `TranscriberTranscriptTurn`. It wraps the avatar and name in `TranscriptSpeakerPicker.trigger`, so a click on either one opens the shared action panel. `MeetingSpeakerChip.title` only supplies the display name for that column. It does not draw a separate chip above the message.

A generic numbered label can take a whole-speaker pick. A reserved label such as You or Others and a label that already holds a name take a per-line pick instead. The panel explains when only one line can change.

### The shared action panel

The panel has the query label "Search people" and the placeholder "Search people…". It lists the people, "New person…" and "Just this line". A named speaker also has "Clear name". "New person…" opens the "New person" alert with a Name field and Add and Cancel buttons. An existing typed name chooses that person instead of creating a duplicate.

A whole-speaker pick assigns and locks the name and teaches the voice. The applied name appears in the speaker column without changing the stored words. "Clear name" removes the applied name and stops that label's stored voice from teaching the person.

### One stored line

"Just this line" opens the same people choices for one stored line. The writer moves that line to a fresh numbered label before it assigns the person, so the other lines keep their speaker. The saved toast offers Undo. Undo restores the earlier label and name when the store accepts the write.

A failed write leaves the stored label and name as they were and shows the failure in the toast. A line that moved or changed before the write is not rewritten.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-transcript-view.swift` | Handler | line 287: MeetingTranscriptView.transcriptTurn wraps the row avatar and name in the speaker picker trigger |
| `native/sources/native-app/transcript-speaker-picker.swift` | Handler | line 59: TranscriptSpeakerPicker.trigger opens Search people and TranscriptSpeakerPicker.sections builds the people, New person, Just this line and Clear name choices |
| `native/sources/native-app/transcript-speaker-picker.swift` | Handler | line 249: TranscriptSpeakerPickWriter saves a whole-speaker or one-line pick and its Undo |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | `speakerSections` supplies the people and `applySpeakerPick` writes the choice and offers Undo |
| `native/sources/native-app/design-system/molecules/transcript-turn.swift` | Shared | line 16: TranscriberTranscriptTurn draws the leading time gutter, speaker column and message text |
| `native/sources/native-app/meeting-speaker-assignment-view.swift` | Shared | line 783: MeetingSpeakerChip.title is only the display-name helper |
| `native/sources/native-app/meeting-speaker-assignment-view.swift` | Handler | line 22: MeetingSpeakerNamesModel.assign assigns a person and addOrChoosePerson adds or chooses a typed name |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/transcript-turns-tests.swift` | Automated test | Checks the speaker-column choices, whole-speaker and one-line picks, Clear name and label restoration |
| `native/tests/transcriber-tests/speaker-picker-add-person-tests.swift` | Automated test | Checks New person, an existing typed name, saved writes, Undo and refused writes |
| `native/tests/transcriber-tests/speaker-assignment-service-tests.swift` | Automated test | Checks that a chosen name is applied and locked and that it teaches the voice |
| `native/tests/transcriber-tests/meeting-page-tests.swift` | Automated test | Checks the saved gutter row and its speaker picker on the meeting page |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/name-a-speaker.md`
- Origin: fork-added (speaker-identification)

Related references:
- [speaker-name-suggestions.md](speaker-name-suggestions.md) - Proposed names that wait above the transcript for review
- [transcript-view.md](transcript-view.md) - The transcript whose gutter rows carry the speaker column
- [../meeting-recording/speaker-labels.md](../meeting-recording/speaker-labels.md) - Where the generic labels come from
