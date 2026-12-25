---
title: "Microphone bleed filter"
description: "The microphone route drops its own sentences when their words repeat the system route in the same moment, and every transcript line is capped at 600 characters and 90 seconds."
trigger_phrases:
  - "microphone bleed filter"
  - "you line duplicate of system audio"
  - "speaker bleed transcript"
  - "repair transcript"
  - "bleed filter"
  - "microphone bleed repair"
version: 1.0.0.0
---

# Microphone bleed filter

## 1. OVERVIEW

The microphone route drops its own sentences when their words repeat the system route in the same moment, and every transcript line is capped at 600 characters and 90 seconds.

The filter is on by default. The threshold is a menu in Settings, from 0.4 to 0.9 with 0.6 as the default.

---

## 2. HOW IT WORKS

`MicrophoneBleedFilter.filter` runs in `TranscriptReconciler.reconcile` after the microphone turns are normalised and before the overlap windows are built. A microphone turn that overlaps a system segment in the padded window is split into sentences with `SentenceTimeline.split`. A sentence with at least 4 words is dropped when it shares at least 2 word trigrams with the system segments in the window and the shared share of its trigrams is at or above the threshold. Trigrams are built inside one system segment only, never across a segment boundary. The normaliser `MicrophoneBleedFilter.normalizedText` is the one implementation the reconciler uses as well.

The reconciler logs `[meeting] bleed filter dropped N mic sentences (M words)` when it drops a sentence, and the meeting diagnostics record the dropped sentence, word and character counts beside the AEC processor and reference frame counters. The app reads the switch and the threshold from `AppConfig` through `microphoneBleedFilterEnabled` and `microphoneBleedFilterThreshold`. The settings definitions are `microphone_bleed_filter` and `microphone_bleed_filter_threshold`.

`TranscriptFormatter.consolidate` splits any line that would exceed 600 characters or 90 seconds, on a sentence boundary when there is one and on word chunks otherwise, with interpolated starts that never go backwards.

`MeetingTranscriptRepair` and `transcriber-cli meetings repair-transcript` reuse the filter on a stored transcript. The command offers `--dry-run`, `--apply`, `--mode filter|recording`, `--threshold` and `--force`. Filter mode reads each session of a resumed meeting alone and leaves every line as it is that loses no sentence. Recording mode replaces only the session the recording holds when the meeting was resumed. Its pass numbers the speakers again, so the names move with their voices as in a re-transcription, and without voices they go to the list of names without a speaker. It writes a sidecar backup before one compare-and-swap write to `raw_transcript`, refuses a drop above 60 percent of microphone words without `--force`, a missing recording in recording mode, a recording that is not two-channel, a transcript that changed since it was read and, with `--apply`, a meeting that is being recorded or transcribed. The meeting page offers **Repair transcript** in its Command-K panel with the kept-versus-dropped result and leaves the summary untouched.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/microphone-bleed-filter.swift` | Shared | line 8: BleedFilterConfiguration holds the switch, threshold, padding and word floor; line 44: MicrophoneBleedFilter drops matching sentences and returns the counts |
| `native/sources/native-app/sentence-timeline.swift` | Shared | line 9: SentenceTimeline splits text into sentences with proportional times |
| `native/sources/native-app/transcript-reconciler.swift` | Shared | line 62: MicrophoneBleedFilter.filter drops matching microphone sentences before overlap windows are built |
| `native/sources/native-app/transcript-formatter.swift` | Shared | line 105: maxLineCharacters caps every line at 600 characters and 90 seconds |
| `native/sources/native-app/meeting-transcript-repair.swift` | Shared | line 132: MeetingTranscriptRepair runs filter and recording repair with backup and refusal guards |
| `native/sources/native-app/models.swift` | Shared | line 2201: microphoneBleedFilterEnabled and microphoneBleedFilterThreshold store the filter settings |
| `native/sources/native-app/settings-definitions.swift` | Handler | line 657: microphone_bleed_filter toggle and microphone_bleed_filter_threshold menu in the settings catalog |
| `native/sources/native-app/settings-view.swift` | Handler | line 3705: settingsControl renders the microphone_bleed_filter row in the Meetings pane |
| `native/sources/native-app/meeting-detail-view.swift` | Handler | line 1119: repairSummary formats the kept-versus-dropped result |
| `native/sources/native-app/controller.swift` | Handler | line 8481: repairMeetingTranscript runs the repair from the meeting page and stores progress |
| `native/sources/transcriber-cli/cli.swift` | Handler | line 788: MeetingsRepairTranscriptCommand declares repair-transcript and its flags |
| `native/sources/transcriber-core/dictation-store.swift` | Shared | line 4868: updateRawTranscript writes one compare-and-swap transcript change after a backup |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/microphone-bleed-filter-tests.swift` | Automated test | Names `MicrophoneBleedFilter` and checks the fixture, boundary, word floor, time window and normalisation cases |
| `native/tests/transcriber-tests/microphone-bleed-filter-fixtures.swift` | Fixture | Invented sentences in the measured shape with no real meeting content |
| `native/tests/transcriber-tests/meeting-transcript-repair-tests.swift` | Automated test | Names `MeetingTranscriptRepair` and checks dry run, apply, second apply, each session alone, a clean transcript, a mixed line, names after a new pass, the refusal guards and the JSON envelope |
| `native/tests/transcriber-tests/transcript-formatter-tests.swift` | Automated test | Names `TranscriptFormatter` and checks the 600 character and 90 second caps |
| `native/tests/transcriber-tests/transcript-reconciler-tests.swift` | Automated test | Names `TranscriptReconciler` and checks the duplicate drop beside the kept local cases |
| `native/tests/transcriber-tests/dictation-store-tests.swift` | Automated test | Names `DictationStore.updateRawTranscript` and checks compare-and-swap and unchanged refusal |

---

## 4. SOURCE METADATA

- Group: Meeting recording
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-recording/microphone-bleed-filter.md`
- Origin: fork-added (mic-bleed-transcript)

Related references:
- [echo-cancellation.md](echo-cancellation.md) - Echo cancellation
- [speaker-labels.md](speaker-labels.md) - Speaker labels
- [diarize-microphone.md](diarize-microphone.md) - Identify in-room speakers
- [forced-chunk-rotation.md](forced-chunk-rotation.md) - Chunk cut waits for the speech end
