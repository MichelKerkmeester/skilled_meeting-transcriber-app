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

`MeetingSplitService.plan` reads the meeting, refuses a live recording, a missing audio file, a one-line transcript and any cut that leaves under 60 seconds on a side unless `--force` is passed, and otherwise builds one `MeetingSplitPlan` with the cuts, one `MeetingSplitSegment` per stretch, the line count and estimated size per segment, and the kept-versus-moved line counts. Explicit `--at` cuts are clock times; `--detect-silence` uses `MeetingSilenceScanner` over the saved `.m4a` and proposes a cut at the midpoint of each quiet stretch at or above `--min-silence`, which defaults to 90 seconds. A transcript line in the `[HH:mm:ss]` form belongs to the segment whose window holds its clock time, and a line exactly on a cut lands in the later segment. The formatted summary is left untouched on the original row and no summary is regenerated for the new rows.

A dry run runs the same plan and writes nothing. `--apply` makes one backup copy of the source recording, slices each present route (mic, system and saved recording) with `AVFoundationMeetingAudioSlicer`, updates the original row into the first segment, inserts one completed meeting row per later segment with its own start time, end time and duration, and records one undo record beside the database, all in one transaction. The original `.m4a` is never deleted, the slices rejoin to the original duration, and a second apply for the same meeting returns a no-op. The app's "Split recording" action calls the same service and reports the kept and moved line counts.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 52: MeetingSplitPlan holds the cuts, segments, line counts and estimates |
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 69: MeetingSplitError carries each refusal with its fix sentence |
| `native/sources/native-app/meeting-split-service.swift` | Shared | line 92: MeetingSplitService plans, dry runs, applies and records the undo |
| `native/sources/native-app/meeting-silence-scanner.swift` | Shared | line 28: MeetingSilenceScanner proposes cuts at long quiet stretches |
| `native/sources/native-app/meeting-detail-chrome.swift` | Handler | line 143: MeetingDetailActionLogic adds the Split recording action item |
| `native/sources/native-app/controller.swift` | Handler | line 16473: applyMeetingSplit runs the service for the app action, after previewMeetingSplit and before undoMeetingSplit |
| `native/sources/transcriber-cli/cli.swift` | Script | line 965: MeetingsSplitCommand declares meetings split and its options |
| `native/sources/transcriber-cli/meetings-end-command.swift` | Script | MeetingsSplitRunner builds the payload for dry run and apply |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/meeting-split-service-tests.swift` | Automated test | Covers dry run, apply, backup, original kept, rejoin, second apply no-op, boundary line, no system route and the four refusals |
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
