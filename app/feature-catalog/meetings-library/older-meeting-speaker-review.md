---
title: "Review older meetings for speaker names"
description: "The review listens again to meetings that kept their recording and proposes names that the user accepts or rejects."
trigger_phrases:
  - "review older meetings for speaker names"
  - "review older meetings"
  - "older meeting speaker review"
  - "name speakers in older meetings"
version: 1.0.0.0
---

# Review older meetings for speaker names

## 1. OVERVIEW

The review listens again to meetings that kept their recording and proposes names that the user accepts or rejects.

A user meets it on the "People" screen as "Review older meetings…" in the Command-K panel, and in the "Older meetings" section of the "Voice settings and calibration…" sheet. There the row "Review older meetings" carries the button "Review…", which opens a sheet with the same title. After a review finishes, the section also shows the row "Undo last review" with the button "Undo".

---

## 2. HOW IT WORKS

### Opening the review

The "People" screen opens the review from its panel and draws it in the "Older meetings" section of its voice settings sheet. `reviewSection` puts the row label "Review older meetings" beside the description "Compare the recording with saved voices on this Mac. Names change only when you accept them." and the button "Review…". The button opens a sheet that holds `SpeakerBackfillReviewView` under the title "Review older meetings". The idle footer holds a quiet Cancel and the one primary Start review action, with no duplicate host Done. The host shows Done only once a finished report needs a clear exit. Closing the sheet during a run cancels that run. A finished review keeps its rows until the user undoes them, and the voice settings sheet keeps offering its undo after the review sheet closes.

### Candidates and skipped meetings

`candidates` offers every stored meeting that is finished, that kept a recording, that holds transcript text and that has no stored voice print. The recording is read only during the review, so a meeting whose file has gone still counts in the idle number and is skipped in the run. The run reads each candidate in turn and diarizes its recording again. The times in the transcript place its lines in the recording, both when they show the time of day and when they count from 00:00:00, as an import and a re-transcription write them. When more than one in ten times fall outside the recording on both clocks, the meeting is skipped, because lines at the wrong place could give a voice the label of somebody else. A resumed meeting is skipped for the same reason: its recording holds one session and its transcript holds all of them. A candidate whose recording, start time or transcript cannot be used is skipped and the run goes on. A store error stops the pass, removes its rows and shows "The review stopped: a meeting could not be read." The pass stores the voice samples it reads, so a reviewed meeting leaves the list until the review is undone. The finished state counts those meetings in a line that reads the number, then "skipped: the recording or the transcript could not be used."

### Idle, running and cancelling

Idle names each eligible recording before processing by title, date and duration, with the count at the top right reading "1 meeting to review" for one and the number then "meetings to review" for more. The button "Start review" stays off while nothing is offered. Running shows a progress bar and a line that begins with "Meeting" and counts the meeting in hand against the total. The button "Cancel" stops the run and removes the rows the run wrote, so the prints and the names of that pass go with it. The review then returns to idle. "Start review" stays off until that removal ends. A review reopened while an earlier removal still runs also keeps "Start review" off.

### Finished, decisions and undo

Finished shows one row per suggestion, or the line "No stored voice matched these meetings." when there is none. When every meeting of the pass was skipped, so no voice was compared, the line reads "No meeting could be reviewed." instead. A row reads the meeting title, then the speaker label with "may be" and the name of the person. The row shows the stored name as it is saved, so a person whose only name is an address or a phone number still shows that address or number here, while transcript text keeps the speaker label instead. "Accept" writes that name and the row then reads "Accepted". "Not this person" records a rejection and the row reads "Rejected". The pass asks the matcher for suggestions only, so no meeting is named until the user accepts a row. "Accept all" decides every row that has no decision yet. "Undo this review" removes every row of the pass and the names accepted there go with them. It also drops the rejections the pass recorded. The note under the buttons reads "Undo also removes names you accepted in this review."

A finished pass also leaves a row on the page. Once a review finishes, the "Older meetings" section draws a second row under "Review older meetings", labeled "Undo last review", with the description "Removes the names the last review wrote, including the ones you accepted, and drops the rejections it recorded." and the button "Undo". The row stands on the page rather than in the sheet, so closing the sheet keeps the chance to undo the pass. "Undo" removes the names and the stored voices the last review wrote, including the names the user accepted, and drops the rejections it recorded, then the row goes. An undo that fails keeps the row and shows the caption "The review could not be undone." The caption belongs to that review, so a later review's row starts without it. Only the newest finished review is kept, so a later pass replaces the row of the one before. The page holds no review after the app quits.

With voice memory off the sheet shows "Voice memory is off. Turn it on to review older meetings." in place of the states.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/people-view.swift` | Handler | line 1338: reviewSection draws the "Older meetings" row with its description and the button that opens the sheet |
| `native/sources/native-app/people-view.swift` | Handler | line 1366: lastReviewRow draws "Undo last review" with the button "Undo", reads the entry of the last review for this database and shows the caption of a failed undo |
| `native/sources/native-app/speaker-backfill-review-view.swift` | Handler | line 101: SpeakerBackfillLastReviews keeps the newest finished review and its decisions per database, so the page can undo it after the sheet closes |
| `native/sources/native-app/speaker-backfill-review-view.swift` | Handler | line 167: SpeakerBackfillReviewModel counts the candidates, runs the pass and records each choice |
| `native/sources/transcriber-core/speaker-backfill-service.swift` | Shared | line 134: candidates lists the finished meetings that kept a recording and carry no voice print |
| `native/sources/transcriber-core/speaker-backfill-service.swift` | Shared | line 460: undo drops every row one pass wrote and the rejections named with it |
| `native/sources/transcriber-core/speaker-identity-store.swift` | Shared | line 1439: deleteSpeakerRows removes the prints and the names of one batch |
| `native/sources/transcriber-core/speaker-backfill-alignment.swift` | Shared | line 16: SpeakerBackfillAlignment relates a fresh diarization to the labels a saved transcript shows |
| `native/sources/transcriber-core/speaker-assignment-service.swift` | Shared | line 53: accept keeps the batch of the suggestion, so an undo of the review also removes that name |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/speaker-backfill-service-tests.swift` | Automated test | Names `SpeakerBackfillService` in the candidate list, the prints and suggestions of a run, the undo of a whole batch, a missing recording, a cancel, a store failure and a run with voice memory off |
| `native/tests/transcriber-tests/speaker-backfill-alignment-tests.swift` | Automated test | Names `SpeakerBackfillAlignment` in the clear majority, the even split, the minimum share, the minimum duration and the one label to one speaker checks |
| `native/tests/transcriber-tests/speaker-backfill-review-busy-tests.swift` | Automated test | Checks that "Cancel" keeps the review busy and "Start review" off until the undo of its run ends |
| `native/tests/transcriber-tests/speaker-backfill-review-start-tests.swift` | Automated test | Checks that "Start review" stays off after "Cancel", returns after a failed undo and stays off in a reopened review |
| `native/tests/transcriber-tests/speaker-backfill-write-tests.swift` | Automated test | Checks the transcript lines of a run, a failed write that leaves no prints, the removal of the review rejections and the running state the model takes the moment a review starts |
| `native/tests/transcriber-tests/speaker-backfill-last-review-tests.swift` | Automated test | Checks that a finished pass files its report, that closing the sheet keeps the entry, that the page reads the same registry, that "Undo" removes the rows of the review and its rejections, that a refused undo keeps the row askable, that a newer pass replaces the older one and that two databases never share an entry |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/older-meeting-speaker-review.md`
- Origin: fork-added (speaker-identification)

Related references:
- [people-page.md](people-page.md) - The People page that opens the review
- [voice-memory.md](../meeting-recording/voice-memory.md) - The stored voices the review matches against
- [speaker-name-suggestions.md](speaker-name-suggestions.md) - The names a meeting suggests on its own
