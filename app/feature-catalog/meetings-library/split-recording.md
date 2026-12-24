---
title: "Split a stored long recording"
description: "Split one stored long recording into separate meetings at clock cuts or long silences, dry run first, with one backup, the original .m4a kept and transcript lines moved by clock time."
trigger_phrases:
  - "split recording"
  - "split a long meeting"
  - "repair a merged recording"
  - "meetings split"
version: 1.0.0.0
---

# Split a stored long recording

## 1. OVERVIEW

Split one stored long recording into separate meetings at clock cuts or long silences, dry run first, with one backup, the original .m4a kept and transcript lines moved by clock time.

A user meets it in the meeting action panel as "Split recording" and on the command line as `transcriber-cli meetings split`: a plain `transcriber-cli meetings split ID --at 00:20:00` prints the plan and writes nothing; `--apply` writes it.

---

## 2. HOW IT WORKS

`MeetingSplitService.plan` reads the meeting, refuses a meeting that is still being recorded or transcribed, a missing audio file, a one-line transcript, a resumed meeting and any cut that leaves under 60 seconds on a side unless `--force` is passed, and otherwise builds one `MeetingSplitPlan` with the cuts, one `MeetingSplitSegment` per stretch, the line count and estimated size per segment, and the kept-versus-moved line counts. Explicit `--at` cuts are clock times made of digits, up to one day; `--detect-silence` uses `MeetingSilenceScanner` over the saved `.m4a` and proposes a cut at the midpoint of each quiet stretch at or above `--min-silence`, which defaults to 90 seconds. A midpoint that would leave a part under 60 seconds is left out, so silence at the start or the end does not cost the other cuts, unless `--force` is passed. The cuts and the end of the last part are bounded by the length of the audio, because the stored duration of a paused meeting includes the pause. A transcript line in the `[HH:mm:ss]` form belongs to the segment whose window holds its time, a line exactly on a cut lands in the later segment and a line without a time follows the line above it. `TranscriptTimeBase` reads from the stamps whether they show the time of day, as a live recording writes them, or count from 00:00:00, as an import and a re-transcription write them. In the second case the lines of a later segment count from the start of that segment's own audio. A cut is a place in the recording, so the pauses before a line are taken off its clock time first. A part after a pause starts at its real clock time and keeps the pauses inside it, and undo puts all of them back. At least nine in ten times have to fit the recording on one of the two clocks. A transcript that fits neither is refused with the advice to transcribe the meeting again, for example when the meeting was recorded in another time zone. A resumed meeting is refused, because its transcript holds every session and its recording holds one, so a cut would pair text with the wrong audio. So is one whose recording is a resumed part without text, which `recordingHoldsTranscript` reads from the store. The title and the formatted summary are left untouched on the original row and no summary is regenerated for the new rows. A later row keeps the people of the meeting, the names and rejected people of the speakers it quotes and the whole template with its layout. Voice samples stay with the original row.

A dry run runs the same plan and writes nothing. `--apply` makes one backup copy of the source recording, slices each present route (mic, system and saved recording) with `AVFoundationMeetingAudioSlicer`, updates the original row into the first segment, inserts one completed meeting row per later segment with its own start time, end time and duration, and writes one undo record beside the database before the transaction commits, so a record that cannot be written leaves the meeting whole. A transcript that changed or a meeting that was deleted while the audio was cut stops the split and removes the slices. One run at a time holds the lock file `meeting-split-<id>.lock` beside the database, so the app and the command line cannot split or restore the same meeting together. The second one is refused with the advice to wait. A split refuses to write a part or its backup copy over audio another meeting names, also when the name differs only in letter case or reaches the file through a link, and also the recording of an earlier session of a resumed meeting. Undo puts back the times and audio of the original meeting and keeps its title and notes as they are at that moment. `restoredTranscript` puts the transcript from before the split back, or joins the parts in order once one of them was edited. A part that was deleted, or transcribed again with other speaker numbers or times, counts with the lines the split gave it, and lines that count from the audio of their part go back to their place in the whole recording. Undo deletes the later parts: their notes and summaries move under their titles to the end of the restored meeting, and their titles are lost. `joinSplitSpeakers` moves their speaker names, rejections and people as well. A name the user confirmed goes before one that was heard. A name corrected in a later part replaces the one from before the split, on the voice sample as well, because the first part only kept a copy. When the first part got another name after the split too, or the undo record holds no speakers, the first part goes before a later one. A name the user rejected or removed in the first part stays away, because the untouched copy in a later part is no answer. When only a new pass over the first part lost the name, the copy gives it back. When a part was transcribed again since the split, `keptSpeakerLabels` judges each speaker number by its own lines, because two speakers can trade numbers while a third keeps most lines of the part. A name stays on a number that kept its voice. The other numbers of the first part get their earlier names and rejections back from the undo record, and confirmed voice samples move to the labels of their people. A name on another number of a later part, or one that meets another name on its label, goes to the list of names without a speaker. Undo then removes the backup copy, or puts it back as the original recording when that file is gone. When neither works the record stays, so the copy is still found once the parts are deleted. A record counts only when a meeting row still matches it, so one left by a process that ended before the commit is ignored and replaced by the next split. Once every part is deleted, or meeting history is cleared, the original, the backup copy and the undo record with the full transcript go too, because nothing in the library can reach them any more. While one part is left, all three stay. The split itself never deletes the original `.m4a` and the slices rejoin to the original duration. A part of a WAV recording is a WAV file and any other part is an `.m4a` file, also when the source is an MP3. An export that fails names the part and the reason of the system.

A meeting holds one split at a time. The same cuts, up to one second apart, or the same silence request return the saved split as a no-op, in a dry run and when applied. Other cuts are refused with the cuts that stand. A later part can be split by itself. In the app "Split recording" on such a meeting asks "Undo the earlier split?" with "Keep the parts" and "Undo split", also when the later parts were deleted. The notice of an applied split offers "Undo" for 8 seconds as well, but not when nothing changed, and it goes away when a recording starts. Undo first puts a later part that was split again together. It is refused while a part is being recorded or transcribed, and when a part was resumed after the split, also without text, because that session stands nowhere else. `refuseUnsafeUndo` looks at the first part and every later part, those of an inner split included, before the first inner undo, so a refused undo changes nothing.

The app's "Split recording" action calls the same service and reports the kept and moved line counts. It waits while the transcript is edited or another run is busy. An applied split from the command line tells an open app to read the library again.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 53: MeetingSplitPlan holds the cuts, segments, line counts and estimates |
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 70: MeetingSplitError carries each refusal with its fix sentence |
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 109: MeetingSplitService plans, dry runs, applies and records the undo |
| `native/sources/transcriber-core/meeting-split-speakers.swift` | Shared | line 38: MeetingSplitPart names a part undo joins, and joinSplitSpeakers joins its names, rejections and people |
| `native/sources/transcriber-core/transcript-time-base.swift` | Shared | line 12: TranscriptTimeBase tells whether the stamps show the time of day or count from the start of the audio |
| `native/sources/native-app/meeting-silence-scanner.swift` | Shared | line 28: MeetingSilenceScanner proposes cuts at long quiet stretches |
| `native/sources/native-app/meeting-detail-chrome.swift` | Handler | line 162: MeetingDetailActionLogic adds the Split recording action item |
| `native/sources/native-app/controller.swift` | Handler | line 18722: applyMeetingSplit runs the service for the app action, after previewMeetingSplit, which offers the undo of an earlier split, and before undoMeetingSplit |
| `native/sources/transcriber-cli/cli.swift` | Script | line 973: MeetingsSplitCommand declares meetings split and its options |
| `native/sources/transcriber-cli/meetings-end-command.swift` | Script | MeetingsSplitRunner builds the payload for dry run and apply |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-split-service-tests.swift` | Automated test | Covers dry run, apply, backup, original kept, rejoin, second apply no-op, other cuts refused, a repeated silence request, a deleted later part, a later part that was split again, the names of the part files, a real export, boundary line, both time bases, no system route, the refusals, a failed undo record, edits during the cut, overlapping runs, a start that is one hour off, the refusal of a resumed meeting, a paused meeting, silence at the edges, the template layout, audio named in another case or through a link, the backup copy after undo, a leftover record, notes, names, rejections and people of later parts, names after a new pass, speakers that traded numbers beside a dominant one, a name corrected in a later part, cuts that are no clock time, undo and its refusals |
| `native/tests/transcriber-tests/cli-tests.swift` | Automated test | Covers meetings signals and meetings split payload, refusal mapping and the command spec |

---

## 4. SOURCE METADATA

- Group: Meetings library
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meetings-library/split-recording.md`
- Origin: fork-added (call-end-detection)

Related references:
- [../meeting-detection/call-end-detection.md](../meeting-detection/call-end-detection.md) - Detects the end of each call source and splits at boundaries
- [re-transcription.md](re-transcription.md) - Runs the recording through transcription again
