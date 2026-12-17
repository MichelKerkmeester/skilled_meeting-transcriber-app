---
title: "Voice samples of a person"
description: "The pane of a person on the People screen shows the stored voice samples of that person, which can be played or deleted one by one."
trigger_phrases:
  - "voice samples of a person"
  - "play a voice sample"
  - "delete a voice sample"
  - "person voice samples"
version: 1.0.0.0
---

# Voice samples of a person

## 1. OVERVIEW

The pane of a person on the People screen shows the stored voice samples of that person, which can be played or deleted one by one.

A user meets it on the People screen, in the pane on the right of the list, which follows the selected person under "Voices".

---

## 2. HOW IT WORKS

Selecting a person in the "Voices" list loads that person's samples into the pane. Between two hairlines the pane counts them under "Samples". Until the sample list has loaded, that count is the one the person row holds, so an unfinished read and a failed one never say "0 voice samples". Each sample then gets one line: a "Play" button, the sample drawn as bars and its length in minutes and seconds, such as "0:06". The hover help names the speaker label and the meeting. While the samples load the pane shows a small progress indicator, and a finished read with nothing stored says "No voice samples are stored for this person."

A line plays the stored part of the meeting recording. Return on the list and "Play sample" in the Command-K panel play the first sample of the selected person. `SpeakerSamplePlayer` takes the stored start and end, pulls them inside the recording that is still on disk, starts at the first bound and stops itself when the span has played. Only one sample plays at a time, so starting another stops the one before. The button turns into "Stop" while the file opens, and Return or the panel then stops it too. A stop pressed while the file opens or right after the sound starts silences the sample at once. A recording that is not kept leaves the note "The recording of this meeting is not kept, so this sample cannot play." A file that cannot be read leaves "The recording of this meeting could not be read." A sample with no stored start and end, or a range outside the file, leaves "This sample has no playable range in the recording." When the sound output refuses to start, the line drops its stop control and leaves "The sound output could not start, so this sample cannot play." A note stays under its line until a later play of that sample succeeds. Selecting another person stops the sound.

"Delete a sample…" in the Command-K panel lists the samples of the person by meeting and day, and a right click on a sample line offers "Delete sample…". Either asks "Delete this voice sample?" and the dialog says "The meeting and its transcript stay as they are." It offers "Delete sample" and "Cancel". A delete removes that one sample and then rebuilds the automatic names the sample backed. The deleted row leaves the list at once, even when the read that follows fails. When no sample of the person is left, the automatic name goes and the label may take the next voice that matches. While voice memory is on, a second stored sample can keep the name and the score follows the samples that remain. While it is off, the matcher does not run and the automatic names of that person are removed. A name a user confirmed stays as it is. The sample removal and the name changes are one write, so a failure leaves both as they were. Deleting the last sample of a person removes the person from "Voices", and the selection moves to the row that took its place. A delete that fails says "That sample could not be deleted." in a note pinned at the bottom of the screen.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 13: PersonVoiceDetailView shows the sample count, the play lines and the meetings of one person |
| `muesli-native/sources/muesli-native-app/people-view-model.swift` | Handler | line 356: deleteSample removes one sample, reads the person's samples again and keeps a failure message for the page |
| `muesli-native/sources/muesli-native-app/speaker-sample-player.swift` | Shared | line 89: playableRange decides from the kept recording whether a stored range can play |
| `muesli-native/sources/muesli-core/speaker-assignment-service.swift` | Shared | line 204: removeVoiceSample deletes a sample and rebuilds the automatic names it backed in one transaction |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 571: meetingIDsWithAutomaticNames lists the meetings where the matcher, not a user, named the person |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | Shows the pane beside the list, plays the first sample on Return, lists "Delete a sample…" in the panel, asks before a delete and pins the error note for a failed delete |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/speaker-sample-player-tests.swift` | Automated test | Checks the range pulled inside the file, a missing recording, a missing stored range, a range past the end of the file and a file that is not audio |
| `muesli-native/tests/muesli-tests/speaker-sample-removal-tests.swift` | Automated test | Checks that deleting the only sample behind an automatic name removes that name, that the label then matches the next clear voice, that a second sample keeps the name and that a confirmed name survives |
| `muesli-native/tests/muesli-tests/speaker-sample-removal-atomic-tests.swift` | Automated test | Forces a failing rename and checks that the sample and its automatic name stay as they were |
| `muesli-native/tests/muesli-tests/speaker-playback-export-tests.swift` | Automated test | Checks that a silent sample starts and stops, that the file opens and the sound starts off the main thread, that a stop while the file opens keeps it silent and that a stop while the sample starts silences it |
| `muesli-native/tests/muesli-tests/speaker-people-page-tests.swift` | Automated test | Checks that a failed sample read keeps its note and clears it when another person is selected |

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
