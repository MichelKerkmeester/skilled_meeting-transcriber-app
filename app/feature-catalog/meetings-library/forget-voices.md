---
title: "Forget stored voices"
description: "The People screen forgets the voice of one person or every stored voice on this Mac."
trigger_phrases:
  - "forget stored voices"
  - "forget this voice"
  - "forget all voices"
  - "remove stored voices"
version: 1.0.0.0
---

# Forget stored voices

## 1. OVERVIEW

The People screen forgets the voice of one person or every stored voice on this Mac.

A user meets both in the Command-K panel of the People screen. "Forget voice…" belongs to the selected person and "Forget all voices…" to the screen. The second also sits in the "Voice settings and calibration…" sheet.

---

## 2. HOW IT WORKS

### The voice of one person

"Forget voice…" is drawn in coral and answers Control X; a right click on a person row offers it too. The confirmation title starts with "Forget the voice of", then the name of the person and a question mark. The destructive choice is "Forget voice" and the other is "Cancel". The message reads "Deletes every stored voice sample of this person and the automatic speaker names and rejections that came with them. Names you confirmed and transcripts stay as they are." A forget that lands removes the person from "Voices", the selection moves to the row that took its place, and the action bar says "Voice forgotten".

### Every stored voice

"Forget all voices…" is drawn in coral in the panel, and the "Forget all voices" button sits in the sheet. Both are disabled when the page lists no person with a stored voice and no unnamed voice, unless the People read failed, because the empty lists then prove nothing. The confirmation asks "Forget all voices?", with the choices "Forget all voices" and "Cancel", and the message reads "Deletes every stored voice sample, automatic speaker name and rejection on this Mac. Names you confirmed, meetings, people and transcripts stay."

### What stays after a forget

One person's forget removes the samples and the rejections of that person and the automatic names built from them. The meetings that carried such a name are read before the delete, and their labels are matched again when voice memory is on. A label takes another known voice only when automatic naming is on. "Forget all voices" removes every sample, every rejection and every automatic name on this Mac.

Names you confirmed stay in both cases, with the meetings, the people and the transcripts. An undo of an earlier people merge still returns a confirmed name to the person it was confirmed for, because a forget leaves that name alone. It cannot bring back a name that was removed after the merge.

### When a forget fails

A failed forget leaves the samples and the names as they were. The People screen then pins "That voice could not be forgotten." at its bottom and the person stays selected. A failed "Forget all voices" says "Voices could not be forgotten." and leaves the selected person, the sample list and the calibration table as they were.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Handler | line 292: ForgetAllVoicesButton draws the "Forget all voices" button of the voice settings sheet and its confirmation |
| `muesli-native/sources/muesli-native-app/people-view.swift` | Handler | Lists "Forget voice…" and "Forget all voices…" in the panel, asks before each and shows the failure note |
| `muesli-native/sources/muesli-native-app/people-view-model.swift` | Handler | line 392: forgetVoices runs the forget of one person off the main actor, clears the detail on success and keeps it on failure |
| `muesli-native/sources/muesli-core/speaker-assignment-service.swift` | Shared | line 216: forgetVoices reads the meetings with automatic names, deletes the voice rows and matches those labels again in one transaction |
| `muesli-native/sources/muesli-core/speaker-identity-store.swift` | Shared | line 1520: forgetAllVoices deletes every voice print, every rejection and every automatic name on this Mac |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/speaker-sample-removal-tests.swift` | Automated test | Names `PeopleViewModel` and checks that forgetting a voice lets its labels match another known voice, that automatic names go with "Forget all voices" and that confirmed names stay |
| `muesli-native/tests/muesli-tests/speaker-forget-merge-tests.swift` | Automated test | Checks that "Forget all voices" empties the prints and the rejections, keeps a confirmed name and its merge journal and keeps the undo of that merge |
| `muesli-native/tests/muesli-tests/speaker-people-page-tests.swift` | Automated test | Checks that a failed forget returns false, keeps the selection, the samples and the calibration summary and sets the error message |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/forget-voices.md`
- Origin: fork-added (people-page)

Related references:
- [people-page.md](people-page.md) - The page that holds both buttons
- [voice-samples.md](voice-samples.md) - The samples a forget removes
- [../meeting-recording/voice-memory.md](../meeting-recording/voice-memory.md) - The setting that keeps voice samples
