---
title: "Speaker name suggestions"
description: "A name the voice matcher is not sure enough to apply waits as a chip above the transcript until the user accepts or rejects it."
trigger_phrases:
  - "speaker name suggestions"
  - "suggested speaker name"
  - "accept a suggested name"
  - "reject a suggested name"
version: 1.0.0.0
---

# Speaker name suggestions

## 1. OVERVIEW

A name the voice matcher is not sure enough to apply waits as a chip above the transcript until the user accepts or rejects it.

A user meets the chips at the top of the transcript of an open meeting, while the "Transcript" side of the document picker is chosen.

---

## 2. HOW IT WORKS

### When a chip appears

The automatic pass stores a waiting suggestion for a label that clears the suggestion floor and the margin but scores under the level that names it on its own. With automatic naming off, a label that clears the floor and the margin waits as a suggestion whatever its score. The meeting detail view draws one chip for every waiting row of the open meeting, in speaker label order. A label can wait on more than one audio route, so one label can hold more than one chip.

### What a chip says

The chip joins the speaker label, the words "may be" and the display name of the person, so one reads "Speaker 1 may be" followed by that name, which is set in medium weight. When the stored name of the person cannot be read, the chip falls back to "a known voice". A Use button accepts the suggestion, with help text Use this name. The wide form has a Not this person button and the narrow form an xmark, both with help text Not this person.

### Accepting and rejecting

Accepting writes the person as a stated name on that label of this meeting. The chip passes the person it shows, so a suggestion replaced since the chip was drawn is refused rather than applied for a person the user never saw, and a second press after the first one saved reports no failure. The row keeps the batch of the suggestion, so an undo of the review also takes the accept back. The label's stored voice is marked as that person's, so it can teach later matches. The transcript then shows the name in place of the generic label. Accepting also removes the rows the same label held on other audio routes, so its other chips go. Rejecting records that the label is not that person, takes the waiting name away and stops the label's stored voice from teaching. The rejection is remembered, so every later pass skips that person for that label.

### No text is changed

A suggestion never changes any text. The saved transcript keeps its generic speaker labels. An applied name reaches the view, the export, the copied text and the summary input. A failed save shows "That change could not be saved." under the chips and the waiting name stays.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-speaker-assignment-view.swift` | Handler | line 942: MeetingSpeakerSuggestionChips draws one row per waiting name with Use and Not this person controls |
| `native/sources/native-app/meeting-speaker-assignment-view.swift` | Handler | line 135: suggestions keeps only the rows that still wait and orders them by speaker label |
| `native/sources/transcriber-core/speaker-assignment-service.swift` | Handler | line 60: accept turns the waiting row into a stated name and keeps its batch |
| `native/sources/transcriber-core/speaker-assignment-service.swift` | Handler | line 95: reject records the refusal and then lets the store drop the name |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 761: rejectSpeaker stores the rejection and takes the name and the teaching off that label and person |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1414: speakerDisplayNames resolves applied rows only, so a waiting name never reaches a line |
| `native/sources/transcriber-core/speaker-voiceprint-matcher.swift` | Shared | line 141: match proposes a name only above the floor, so a weak lead stays unnamed |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | Places the chips above the transcript while the transcript side of the document picker is chosen |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/speaker-assignment-service-tests.swift` | Automated test | Names `SpeakerAssignmentService` and checks that accept applies the suggestion with its batch, that reject removes it and leaves a remembered rejection, and that a suggested name stays out of the transcript |
| `native/tests/transcriber-tests/speaker-store-rule-tests.swift` | Automated test | Names `rejectSpeaker` and checks that a rejection withdraws the name on every route and stays keyed by label |
| `native/tests/transcriber-tests/speaker-meeting-view-tests.swift` | Automated test | Hosts the meeting detail view and checks that a shown name follows a rename while the view is open |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/speaker-name-suggestions.md`
- Origin: fork-added (speaker-identification)

Related references:
- [name-a-speaker.md](name-a-speaker.md) - Names a speaker from the speaker column through Search people
- [people-directory.md](people-directory.md) - The people a waiting name can belong to
- [../meeting-recording/voice-memory.md](../meeting-recording/voice-memory.md) - The stored voices behind a suggestion
