---
title: "Microphone bleed filter"
description: "The microphone route drops its own sentences when their words repeat the system route in the same moment, and every transcript line is capped at 600 characters and 90 seconds."
trigger_phrases:
  - "microphone bleed filter"
  - "you line duplicate of system audio"
  - "speaker bleed transcript"
  - "repair transcript"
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

`MeetingTranscriptRepair` and `muesli-cli meetings repair-transcript` reuse the filter on a stored transcript. The command offers `--dry-run`, `--apply`, `--mode filter|recording`, `--threshold` and `--force`. It writes a sidecar backup before one compare-and-swap write to `raw_transcript`, refuses a drop above 60 percent of microphone words without `--force`, a missing recording in recording mode, a recording that is not two-channel and a transcript that changed since it was read. The meeting page offers **Repair transcript** in its Command-K panel with the kept-versus-dropped result and leaves the summary untouched.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/microphone-bleed-filter.swift` | Shared | line 8: BleedFilterConfiguration holds the switch, threshold, padding and word floor; line 40: MicrophoneBleedFilter drops matching sentences and returns the counts |
| `muesli-native/sources/muesli-native-app/sentence-timeline.swift` | Shared | line 9: SentenceTimeline splits text into sentences with proportional times |
| `muesli-native/sources/muesli-native-app/transcript-reconciler.swift` | Shared | line 62: MicrophoneBleedFilter.filter drops matching microphone sentences before overlap windows are built |
| `muesli-native/sources/muesli-native-app/transcript-formatter.swift` | Shared | line 102: maxLineCharacters caps every line at 600 characters and 90 seconds |
| `muesli-native/sources/muesli-native-app/meeting-transcript-repair.swift` | Shared | line 125: MeetingTranscriptRepair runs filter and recording repair with backup and refusal guards |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | line 2199: microphoneBleedFilterEnabled and microphoneBleedFilterThreshold store the filter settings |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Handler | line 667: microphone_bleed_filter toggle and microphone_bleed_filter_threshold menu in the settings catalog |
| `muesli-native/sources/muesli-native-app/settings-view.swift` | Handler | line 3322: settingsControl renders the microphone_bleed_filter row in the Meetings pane |
| `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | Handler | line 1272: repairSummary formats the kept-versus-dropped result |
| `muesli-native/sources/muesli-native-app/muesli-controller.swift` | Handler | line 7688: repairMeetingTranscript runs the repair from the meeting page and stores progress |
| `muesli-native/sources/muesli-cli/muesli-cli.swift` | Handler | line 779: MeetingsRepairTranscriptCommand declares repair-transcript and its flags |
| `muesli-native/sources/muesli-core/dictation-store.swift` | Shared | line 4299: updateRawTranscript writes one compare-and-swap transcript change after a backup |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/microphone-bleed-filter-tests.swift` | Automated test | Names `MicrophoneBleedFilter` and checks the fixture, boundary, word floor, time window and normalisation cases |
| `muesli-native/tests/muesli-tests/microphone-bleed-filter-fixtures.swift` | Automated test fixture | Invented sentences in the measured shape with no real meeting content |
| `muesli-native/tests/muesli-tests/meeting-transcript-repair-tests.swift` | Automated test | Names `MeetingTranscriptRepair` and checks dry run, apply, second apply, the refusal guards and the JSON envelope |
| `muesli-native/tests/muesli-tests/transcript-formatter-tests.swift` | Automated test | Names `TranscriptFormatter` and checks the 600 character and 90 second caps |
| `muesli-native/tests/muesli-tests/transcript-reconciler-tests.swift` | Automated test | Names `TranscriptReconciler` and checks the duplicate drop beside the kept local cases |
| `muesli-native/tests/muesli-tests/dictation-store-tests.swift` | Automated test | Names `DictationStore.updateRawTranscript` and checks compare-and-swap and unchanged refusal |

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
