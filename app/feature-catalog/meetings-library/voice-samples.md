---
title: "Voice samples of a person"
description: "The People table plays the newest stored voice sample of a person from the row, and the Command-K panel deletes the samples one by one."
trigger_phrases:
  - "voice samples of a person"
  - "play a voice sample"
  - "delete a voice sample"
  - "person voice samples"
version: 1.0.0.0
---

# Voice samples of a person

## 1. OVERVIEW

The People table plays the newest stored voice sample of a person from the row, and the Command-K panel deletes the samples one by one.

A user meets it on the People screen, in the Voice column of each row under "Voices" and in the Command-K panel of the selected person.

---

## 2. HOW IT WORKS

The Voice cell of a person's row counts the stored samples, such as "3 samples", beside a round play button and the sample drawn as bars. A person whose samples are all gone reads "No voice yet" in the tertiary ink and has no button.

The play button, Space on the selected row and "Play sample" in the Command-K panel play the newest sample of that person. The row reads it on its own when the person is not the selected one, so a row plays without waiting for a selection to load. `SpeakerSamplePlayer` takes the stored start and end, pulls them inside the recording that is still on disk, starts at the first bound and stops itself when the span has played. Only one sample plays at a time, so starting another stops the one before. The button turns into a stop button while the sample plays, and Space, the button or the panel then stops it. A stop pressed while the file opens or right after the sound starts silences the sample at once. A resumed meeting has one recording per session, and the sample plays from the one of the session that shows its label. A recording that is not kept, or a label that more than one session shows, leaves the note "No kept recording is known to hold this sample, so it cannot play." in the bar. A file that cannot be read leaves "The recording of this meeting could not be read." A sample with no stored start and end, or a range outside the file, leaves "This sample has no playable range in the recording." When the sound output refuses to start, the bar says "The sound output could not start, so this sample cannot play." Leaving the screen stops the sound.

"Delete a sample" in the Command-K panel, and in the right-click menu of the row, lists the samples of the person by meeting and day. A choice asks "Delete this voice sample?" and the dialog says "The meeting and its transcript stay as they are." It offers "Delete sample" and "Cancel". A delete removes that one sample and then rebuilds the automatic names the sample backed. The deleted row leaves the list at once, even when the read that follows fails. When no sample of the person is left, the automatic name goes and the label may take the next voice that matches. While voice memory is on, a second stored sample can keep the name and the score follows the samples that remain. While it is off, the matcher does not run and the automatic names of that person are removed. A name a user confirmed stays as it is. The sample removal and the name changes are one write, so a failure leaves both as they were. Deleting the last sample of a person removes the person from "Voices", and the selection moves to the row that took its place. A delete that fails says "That sample could not be deleted." in a note pinned at the bottom of the screen.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/people-table.swift` | Handler | line 314: PeopleVoiceCell shows the play button, the sample bars and the sample count of a row |
| `native/sources/native-app/people-view-model.swift` | Handler | line 696: firstSample finds the sample a row plays, from the open person's list or read on its own |
| `native/sources/native-app/people-view-model.swift` | Handler | line 580: deleteSample removes one sample, reads the person's samples again and keeps a failure message for the page |
| `native/sources/native-app/speaker-sample-player.swift` | Shared | line 89: playableRange decides from the kept recording whether a stored range can play |
| `native/sources/transcriber-core/speaker-assignment-service.swift` | Shared | line 204: removeVoiceSample deletes a sample and rebuilds the automatic names it backed in one transaction |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 189: meetingIDsWithAutomaticNames lists the meetings where the matcher, not a user, named the person |
| `native/sources/native-app/people-view.swift` | Handler | Plays the newest sample on Space or the row's button, lists "Delete a sample" in the panel, asks before a delete and pins the error note for a failed delete |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/speaker-sample-player-tests.swift` | Automated test | Checks the range pulled inside the file, a missing recording, a missing stored range, a range past the end of the file and a file that is not audio |
| `native/tests/transcriber-tests/speaker-sample-removal-tests.swift` | Automated test | Checks that deleting the only sample behind an automatic name removes that name, that the label then matches the next clear voice, that a second sample keeps the name and that a confirmed name survives |
| `native/tests/transcriber-tests/speaker-sample-removal-atomic-tests.swift` | Automated test | Forces a failing rename and checks that the sample and its automatic name stay as they were |
| `native/tests/transcriber-tests/speaker-playback-export-tests.swift` | Automated test | Checks that a silent sample starts and stops, that the file opens and the sound starts off the main thread, that a stop while the file opens keeps it silent and that a stop while the sample starts silences it |
| `native/tests/transcriber-tests/speaker-people-page-tests.swift` | Automated test | Checks that a failed sample read keeps its note and clears it when another person is selected |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/voice-samples.md`
- Origin: fork-added (people-page)

Related references:
- [people-page.md](people-page.md) - The page that lists the people and opens their samples
- [name-a-speaker.md](name-a-speaker.md) - Teaches the voice that a stored sample keeps
- [forget-voices.md](forget-voices.md) - Deletes every sample of a person at once
