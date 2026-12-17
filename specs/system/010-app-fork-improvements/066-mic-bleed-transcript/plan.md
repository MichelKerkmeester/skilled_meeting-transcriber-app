---
title: "Implementation Plan: Phase 66: mic-bleed-transcript"
description: "How the mic route stops printing the far side twice: a pure trigram bleed filter at the reconciler, a line cap in the formatter, host-time anchored echo references, a default-off voice-processing experiment, and a repair command for stored meetings."
trigger_phrases:
  - "mic bleed transcript plan"
  - "bleed filter plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 66: mic-bleed-transcript

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, Swift Testing, AVFoundation, FluidAudio, SQLite through `DictationStore`, ArgumentParser for the CLI |
| **Where** | `muesli-app/native/muesli-native/sources/muesli-native-app`, `sources/muesli-core`, `sources/muesli-cli`, `tests/muesli-tests` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, then `bash scripts/fork.sh build` |
| **Build** | The signed fork build from the repository root; the LocalVQE runtime must be complete before a signed build |
| **Records** | The app feature catalog, the manual playbook, the changelog and `fork/markers.json`, then this skill's references |

### Overview

Five changes, ranked by impact per unit of risk. The filter and the line cap are deterministic and testable without audio. The reference change removes a structural misalignment. The voice-processing experiment is the only one that changes the audio graph, so it stays default off. The repair command reuses the filter and adds a guarded write path for the stored meetings.

The work splits in two lanes. Everything with prose, a data model or pure logic is a **logic** lane (DeepSeek). The settings row, the Command-K item, the progress and result states, and the measured audio verdict are the **visual** lane (Opus medium), because a designer owns the surface and a person has to listen to the result.

<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] This packet validates with `RESULT: PASSED`.
- [ ] The operator answers Q2 (default on or off), Q3 (the text-filtering principle), Q4 (repair default) and Q5 (where a repaired transcript lives).
- [ ] One meeting's diagnostics snapshot is read with the operator's yes, so Q7 is answered before item (a) is sized.

### Definition of Done

- [ ] The new and changed suites pass inside the gate, twice, with a delta against the baseline test count.
- [ ] `bash scripts/fork.sh build` prints its `ok` line.
- [ ] The catalog anchor checker holds its baseline after the source changes move lines.
- [ ] The synthetic fixture proves the filter on both sides of the threshold.
- [ ] The repair command refuses a missing recording, an unsafe drop and a stale transcript, each with a test.
- [ ] The changelog, the playbook and the skill references agree with the code.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:root-cause -->
## 3. ROOT-CAUSE VERDICT

Read `spec.md` section 4 for the line references. The short form:

| Layer | Fact | Confidence |
|-------|------|------------|
| Audio graph | No `setVoiceProcessingEnabled` anywhere; the only echo stage is `MeetingNeuralAec` with LocalVQE, DTLN as fallback | Confirmed by source read |
| Reference | Both streams start their own timeline at their first callback; local VQE gets a zero delay by design; the estimator's estimate is applied for DTLN only | Confirmed by source read |
| After transcription | `shouldKeepMicTurn` keeps every non-empty mic turn; the formatter does no text filtering | Confirmed by source read |
| Line shape | 5 second VAD chunks, 0.35 second reconciler merge, 2.0 second formatter consolidation, one label, no cap | Confirmed by source read, and it explains 2,798 characters |
| Mic labels | On by toggle only; needs two speakers over 5 seconds; runs on cleaned mic audio | Confirmed by source read |
| Residual after the neural stage | Assumed to be audible enough to transcribe | **Inferred**. Confirm with `aec.missingReferenceFrames`, `aec.processor` and `micDiarization.localSpeakers` from one new recording |

The inference does not gate the filter or the line cap. It gates only item (a)'s verdict, which is why item (a) carries a measurement step before its build step.

<!-- /ANCHOR:root-cause -->

---

<!-- ANCHOR:ranked-fixes -->
## 4. RANKED FIXES

Ranked by impact per unit of risk, highest first. Each item names its design, its files, its tests and its rollback.

### 4.1 Item (b), the bleed filter, rank 1

**Why first**: it is deterministic, it needs no audio device, it fixes new meetings and it is the engine the repair command reuses. A wrong threshold is recoverable; a wrong transcript is not, so the guard rails are part of the item.

**Design**

New file `muesli-native-app/microphone-bleed-filter.swift`:

```text
struct BleedFilterConfiguration {
    var isEnabled: Bool = true
    var overlapThreshold: Double = 0.6      // tunable, 0.4 to 0.9
    var windowPaddingSeconds: Double = 0.75
    var minimumSentenceWords: Int = 4
    var minimumSharedTrigrams: Int = 2
    static let preserveAll = BleedFilterConfiguration(isEnabled: false)
}

struct BleedFilterResult {
    let micTurns: [SpeechSegment]
    let droppedSentences: Int
    let droppedWords: Int
    let droppedCharacters: Int
}

enum MicrophoneBleedFilter {
    static func filter(micTurns: [SpeechSegment],
                       systemSegments: [SpeechSegment],
                       configuration: BleedFilterConfiguration) -> BleedFilterResult
}
```

Rules, in order:

1. Split a mic turn into sentences when a system segment overlaps it and the turn is longer than 120 visible characters. Use the shared splitter from item (c), which gives each sentence a proportional time inside the turn.
2. Build the system candidate set from segments whose padded interval overlaps the sentence interval.
3. A system trigram is three consecutive normalised words **inside one system segment**; never across a segment boundary.
4. Normalise like `TranscriptReconciler.normalizedText` (`transcript-reconciler.swift:309-321`): lowercase, punctuation to space, collapse spaces, keep letters, marks and digits. Move that function into the filter file and have the reconciler call it, so there is one implementation and the two will not drift.
5. Drop the sentence when it has at least `minimumSentenceWords` words, at least `minimumSharedTrigrams` shared trigrams, and shared over total is at or above `overlapThreshold`. Otherwise keep it.
6. Count the drops. A kept sentence keeps its own interpolated times.

**Wiring**: `TranscriptReconciler.reconcile` gains `bleedFilter: BleedFilterConfiguration = .default` and calls the filter after `normalizedMicTurns` is built and before `buildWindows` (`transcript-reconciler.swift:52-57`). `ReconciledTranscriptInputs` gains `bleedFilter: BleedFilterResult` so both callers can report. Both callers pass the configuration resolved from `AppConfig`: the live session (`meeting-session.swift:1050`) and the saved stereo pass (`stereo-recording-full-pass.swift:47-59`, which gains the parameter). The parameter default exists so tests and any third caller keep compiling. The re-transcription path uses that same pass (`muesli-controller.swift:7247-7293`), so the filter reaches re-transcription without a second wiring.

**Guard rails**

- Word floor 4 keeps "yes", "right", "exactly", "mm-hmm".
- Padding 0.75 seconds on both sides of the sentence, so a slightly shifted chunk still matches.
- A sentence is the unit, not the turn, so the local half of a mixed turn survives.
- The drop count is logged as `[meeting] bleed filter dropped N mic sentences (M words)` and added to the diagnostics payload, not to the database schema.
- Below the threshold, nothing is marked: the plan chooses silent keep over a visible marker, because a marker on real speech is noise. Q2 covers the alternative if the operator prefers a marker.

**Tests**, new suite `MicrophoneBleedFilterTests` in `tests/muesli-tests/microphone-bleed-filter-tests.swift`, added to `TEST_FILTERS`:

| Case | Expected |
|------|----------|
| Identical mic and system sentence, same window | dropped |
| Mic sentence, no shared trigram | kept |
| Two-word backchannel inside a system window, text equal | kept by the word floor |
| Mixed sentence "so the plan is this. can you hear me okay" where only the second half matches | only the echo sentence dropped |
| Same text, system segment 60 seconds away | kept by the time window |
| Ratio 0.59 and 0.61 with the threshold at 0.6 | kept then dropped |
| Punctuation, case and Devanagari combining marks | normalisation holds, no false drop |
| No overlapping system segments | untouched, counts zero |
| `preserveAll` | every turn kept, for a user who turns the filter off |

**Existing tests**: the four named tests stay green without an edit. The first is two words and sits under the floor, the second shares no trigram, the third is far below the ratio, and the formatter test is unaffected because the filter runs upstream. Add the duplicate case beside each of the three reconciler cases. Keep `.preserveAll` as the configuration a user can choose and a test can pass when it needs the old behaviour. Q3 covers the principle change.

**Rollback**: remove the parameter's default use, or set the setting off. The filter is pure, so no state is written.

### 4.2 Item (c), the mic line cap, rank 2

**Why second**: it is the fix the user sees. Even with the filter on, a quiet bleed can chain two or three sentences into a block. A cap makes the transcript readable and gives the repair's filter mode sentence boundaries to work with.

**Design**

- Extract the sentence splitter from `MicTurnNormalizer.sentenceSplit` (`mic-turn-normalizer.swift:118-148`) into `muesli-native-app/sentence-timeline.swift` as `SentenceTimeline.split(text:start:end:)`, keeping the proportional weights and the minimum 0.05 second per unit. `MicTurnNormalizer.sentenceSegments` and the filter both call it; behavior is unchanged, which the existing normalizer tests prove.
- `TranscriptFormatter.consolidate` (`transcript-formatter.swift:100-133`) gains two constants, `maxLineCharacters = 600` and `maxLineSeconds = 90`. Before appending a segment, if the combined visible length or the combined duration would exceed either, flush the current line and start a new one. If one segment alone exceeds the cap, split it with `SentenceTimeline` and append the pieces.
- The timestamp stays the start of the new line, so a long block becomes several readable lines with interpolated starts. The join of all lines equals the text before the split.
- The formatter is shared with audio import (`audio-file-import-controller.swift:478`), so a long imported line is capped too. That is intended: one formatter rule for every transcript, and one test case covers it.

**Tests**, extend `TranscriptFormatterTests`:

| Case | Expected |
|------|----------|
| 40 mic segments of 40 words chained across 3 minutes | every line at or under 600 characters and 90 seconds |
| A single 1,200 character segment | split into at least two lines at a sentence boundary |
| The joined text | equals the supplied text with the same separators |
| Line starts | strictly non-decreasing |
| A system line over the cap | capped as well, since the rule is speaker agnostic |

**Rollback**: the constants are one edit; set both to `Int.max` to restore today's output.

### 4.3 Item (a), echo reference and voice processing, rank 3

Split into a1 and a2. a1 is logic and low risk; a2 is the audio-graph experiment and the only part a person must judge.

**a1, host-time anchored reference** (logic)

- `MeetingSession` passes the frame starts it already has: `audio.startFrame` on the mic (`meeting-session.swift:1483-1487`) and `screenStart` on the system (`meeting-session.swift:1495-1509`).
- `MeetingNeuralAec.feedSystemSamples(_:startFrame:)` and `processStreamingMic(_:startFrame:)` keep an absolute timeline, converting a frame start to an index once and trimming by absolute position. The first callback no longer defines zero.
- Remove the local VQE special case in `referenceDelaySamples` (`meeting-neural-aec.swift:251-254`) so the estimator's result applies to the active processor. Keep the estimator's candidate table (`meeting-neural-aec.swift:574-592`) and the confidence and repeat-support gates as they are.
- A frame whose reference is genuinely unavailable still gets zero padding, but the diagnostics must show a small `missingReferenceFrames` count, not a large one.
- Tests in `MeetingNeuralAec` (add the suite to `TEST_FILTERS`, it is not there today): a tap that starts 400 ms after the mic, a mic that starts 400 ms after the tap, a local VQE delay applied, a DTLN delay unchanged, and the existing timestamp-aligned test updated to the anchored expectation.

**a2, voice processing experiment** (visual plus measured verdict)

- `StreamingMicRecorder` gains an optional `usesVoiceProcessing` flag. When it is set, `startEngineWithTapLocked` calls `engine.inputNode.setVoiceProcessingEnabled(true)` before `MuesliAudioGraphInstallInputTap` (`streaming-mic-recorder.swift:262-278`), because the property cannot be changed after the tap is installed.
- Only the Automatic input path can use it. A chosen device runs `AudioQueueInputRecorder` (`audio-queue-input-recorder.swift:34`), which has no voice-processing unit, so the flag must refuse or fall back when a device is chosen. Say which in the settings note.
- Default off. The experiment runs from the playbook fixture with a known bleed, compares the counts before and after, and records the verdict in the catalog entry. Promote to default only by a separate operator decision.
- Risks to record: one channel at the hardware format, added automatic gain, possible interaction with `MeetingNeuralAec` (double suppression) and with mic diarization.

**Rollback**: a1 reverts to two self-anchored timelines in one commit; a2 stays off unless a setting is added, and the setting can be removed.

### 4.4 Item (e), the repair command, rank 4

**Why fourth**: it needs the filter and it writes the only copy of a transcript, so it comes after the deterministic pieces exist and after Q4 and Q5 are answered.

**CLI**: `muesli-cli meetings repair-transcript <id> (--dry-run | --apply) [--mode filter|recording] [--threshold 0.4-0.9] [--force]`, added to `MeetingsCommand` (`muesli-cli.swift:573`) and to the `spec` help table (`muesli-cli.swift:495-498`).

```
filter mode      parse raw_transcript lines into [SpeechSegment] by label
                 (You and Local speaker N are mic, everything else is system)
                 run MicrophoneBleedFilter with sentence splitting
                 rewrite the surviving lines
recording mode   require a two-channel recording
                 run StereoRecordingFullPass.run with the filter on
                 write the new transcript, no summary change
guard            refuse when the drop exceeds 60 percent of mic words without --force
                 refuse when the recording is missing in recording mode
                 refuse when the transcript changed since it was read (compare and swap)
backup           write the old raw_transcript to
                 <support>/transcript-backup-<id>-before-bleed-<date>.txt
output           JSON with applied, mode, keptLines, droppedLines, droppedWords, backup,
                 and the undo sentence
```

**Store**: one new method in `dictation-store.swift`, `updateRawTranscript(id:text:expected:)`, with `GlobalSearchIndex.stepSourceWrite` around the write like its neighbours. A compare-and-swap refuses when the stored text is not the text that was filtered.

**App**: a Repair transcript item in the meeting detail Command-K panel (`meeting-detail-view.swift`). It calls the same service, shows progress through `appState.meetingRetranscriptions`, and ends on "kept N of M mic lines". It does not run the summary. The surface is the visual lane.

**Tests**, new suite `MeetingTranscriptRepairTests`:

| Case | Expected |
|------|----------|
| Dry run | counts equal to the apply run, no file written, no database write |
| Apply | one transcript change, one backup with the old text, undo prints the backup path |
| Second apply | no-op, `applied: false` |
| Missing recording, recording mode | refused with a fix sentence, nothing written |
| Drop above 60 percent, no `--force` | refused |
| `--force` | applied |
| Stale transcript (CAS mismatch) | refused |
| Filter mode on an in-person, mic-only transcript | mic lines kept, no system match |
| CLI JSON | `ok`, `data` and `meta` follow the house envelope |

**Rollback**: restore the sidecar backup over `raw_transcript` through the same method, or run the command again on the original recording. The command never deletes the recording.

### 4.5 Item (d), In person mic diarization, rank 5

**Why last**: it is a different scenario, it does not fix this meeting, and it cannot land before packet 062.

- Packet 062 adds `MeetingCaptureMode` and resolves the mode at start. The resolution point already exists in `muesli-controller.swift` where the session snapshot is built (`muesli-controller.swift:7291` shows the same `diarizeMicrophoneAudio` value for the full pass).
- The change: when the resolved mode is `inPerson` and the operator has not turned the toggle on, pass an effective `diarizeMicrophone` of true for that meeting only. The stored global setting stays as it is, and the diagnostics record that the default was applied.
- A one-time prompt is the alternative if Q6 asks for it; that is the visual lane.
- Tests: a resolution test in the 062 suite only. Add the case to `MeetingCaptureModeTests` (062's suite) with a test name that says in person defaults the mic diarization on. No new suite is needed here.

<!-- /ANCHOR:ranked-fixes -->

---

<!-- ANCHOR:architecture -->
## 5. ARCHITECTURE

```text
mic (AVAudioEngine tap, optional voice processing)
  -> microphoneExclusions.redact
  -> MeetingNeuralAec (aligned reference, delay for the active processor)
  -> StreamingVadController (5 s, 8 s hard limit)
  -> transcribeMeetingChunk (per chunk)
  -> MicTurnNormalizer (merge 0.35 s, sentence split)
  -> TranscriptReconciler
       -> MicrophoneBleedFilter   <-- new, sentence granularity, trigram + window
       -> windows and merge (0.35 s)
  -> TranscriptFormatter (consolidate 2.0 s, cap 600 chars / 90 s)   <-- changed
  -> raw_transcript

saved .m4a (2 channels)
  -> StereoRecordingFullPass -> same reconciler and formatter
  -> repair command (recording mode)
```

The filter sits at the reconciler because that is the only point that still has per-chunk times for both routes. The formatter has already lost them to consolidation, and the stored transcript has lost them entirely. That single placement is why one implementation serves the live meeting, a saved-recording re-transcription, and the repair command.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 6. IMPLEMENTATION PHASES

### Phase 1: Filter and cap, the deterministic half

T001 to T010. The filter file, its normalization move, the reconciler wiring, the shared sentence splitter, the formatter cap, the tests and the fixture. Evidence: the two suites and the full gate.

### Phase 2: Reference anchoring

T020 to T023. Host-time arguments, absolute timeline, delay for the active processor, tests, and the diagnostics count. Evidence: `MeetingNeuralAec` in `TEST_FILTERS` and the gate.

### Phase 3: Settings and the app surface

T030 to T034. Two settings definitions, the readback, the Repair transcript item, its progress and result. Evidence: `ComputerUseSettingsTests`, the main-menu key collision test, and a manual pass. Visual lane.

### Phase 4: Repair command

T040 to T045. Store method, service, CLI command, help table, backup, CAS, guards and tests. Evidence: `MeetingTranscriptRepairTests`, `MuesliCLITests`, a dry run and an apply on a synthetic database.

### Phase 5: Audio experiment and records

T050 to T055. The voice-processing flag, the measured fixture, the verdict, the catalog and playbook, the changelog and marker, `ARCHITECTURE.md`, the skill references. Evidence: the recorded verdict, the anchor checker, and this packet's checklist.

### Phase 6: In person, after 062

T060 to T062. The resolution, the 062 test case, and the note in the catalog entry. Evidence: 062's gate.

<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 7. TESTING STRATEGY

### Synthetic fixture with a known bleed

Two fixtures, one for the gate and one for the ear.

**Segment fixture**, committed, used by the gate:

```text
BleedFilterFixtures.measuredShape
  30 mic sentences, 30 system turns, invented words only
  36 percent of the mic trigrams also appear in the system route
  three mic runs, each long enough to consolidate past 2,000 characters
  4 injected local sentences with no system counterpart
  3 injected two-word backchannels
  1 injected sentence whose text repeats a system line 90 seconds away
```

Expected: every injected echo sentence dropped, every local sentence and backchannel kept, the far-away match kept by the window, and the formatter producing lines under both caps whose join equals the filtered text. The 36 percent shape lets the test assert the reported counts against the measured 32.8 percent without carrying any real content.

**Audio fixture**, generated at test time from invented text, used by the playbook and by item (a2): a two-channel file whose system channel is the generated speech and whose mic channel is the same audio at 0.5 gain plus a small room tail. No meeting content and no real voice enters the repository. It is not run in CI because it needs the ASR model and gives a model-dependent count.

### Suites and filters

| Suite | File | Filter entry |
|-------|------|--------------|
| `MicrophoneBleedFilterTests` | `microphone-bleed-filter-tests.swift` | new |
| `TranscriptFormatterTests` | `transcript-formatter-tests.swift` | existing, extended |
| `TranscriptReconcilerTests` | `transcript-reconciler-tests.swift` | existing, extended, four old cases kept |
| `MeetingNeuralAec` | `meeting-neural-aec-tests.swift` | **add**, not in the list today |
| `MeetingTranscriptRepairTests` | `meeting-transcript-repair-tests.swift` | new |
| `MuesliCLITests` | existing | extended for the new command |
| `ComputerUseSettingsTests` | existing | extended for the two settings |
| `MeetingCaptureModeTests` | 062's suite | extended for the In person default |

`scripts/fork.sh` `TEST_FILTERS` (`scripts/fork.sh:133` onward) gains `MicrophoneBleedFilterTests`, `MeetingNeuralAec` and `MeetingTranscriptRepairTests`.

### What is not a test

- The voice-processing verdict is a manual, recorded listening check with a before and after count. A headless unit test cannot prove an OS echo canceller works on real speakers.
- The Command-K item's focus, hit testing and progress states are manual, per `muesli-app/AGENTS.md` "Native UI and Recording Lifecycle".
- The repair on a real meeting is never run by a session. It is run by the operator, after a backup.

<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:records -->
## 8. DOCS AND RECORDS

### App

| File | Change |
|------|--------|
| `feature-catalog/meeting-recording/microphone-bleed-filter.md` | New entry: the filter, its threshold, its counts and its source anchors |
| `feature-catalog/meeting-recording/echo-cancellation.md` | The alignment change, the voice-processing flag, and what the diagnostics now say |
| `feature-catalog/meeting-recording/diarize-microphone.md` | The In person default from item (d) |
| `feature-catalog/meeting-recording/speaker-labels.md` | The You fallback and the filter interaction |
| `feature-catalog/meeting-recording/forced-chunk-rotation.md` | One sentence: the VAD chunk is not the transcript line, and the line cap is in the formatter |
| `feature-catalog/feature-catalog.md` | Index row and count |
| `manual-testing-playbook/meeting-recording/bleed-filter.md` | New scenario: the generated audio fixture, the counts, the threshold check, the repair run |
| `manual-testing-playbook/manual-testing-playbook.md` | Index row |
| `changelog/<next fork version>.md` | One section: the mic route, the filter and the repair |
| `fork/markers.json` | One marker string from the new code |
| `fork/settings.json` | One default row if the fork overlay carries the new setting |
| `fork/features.tsv` | One row |
| `ARCHITECTURE.md` | The audio to transcript diagram, and the new files in the source list |
| `database-schema.md` | No change unless Q5 chooses a versioned transcript field |

The catalog anchor checker is `muesli-app/fork/conversion/check_catalog_anchors.py`. Run it after the source edits, because every changed file moves line numbers.

### Skill

| File | Change |
|------|--------|
| `references/improving-meetings.md` | A repair procedure: dry run first, the two modes, the backup, the operator's yes |
| `references/cli-capabilities.md` | The new command, its flags and this setup's verdict |
| `references/history-and-open-items.md` | A dated line, the change to the "no text filtering" principle, and the open items |
| `references/user-guide.md` | When to wear headphones, when to run Repair transcript, what it does not fix |
| `feature-catalog/feature-catalog.md` | One row for the repair path |
| `manual-testing-playbook/manual-testing-playbook.md` | One scenario for the repair command |
| `assets/config-snapshot/` | The two new settings, once they exist |

<!-- /ANCHOR:records -->

---

<!-- ANCHOR:split -->
## 9. LOGIC VERSUS VISUAL

| Step | Lane | Why |
|------|------|-----|
| The filter, its normalization, the reconciler wiring, the counts | Logic (DeepSeek) | Pure functions and tests |
| The sentence splitter and the formatter cap | Logic (DeepSeek) | Pure functions and tests |
| a1 reference anchoring | Logic (DeepSeek) | Arithmetic and a fake engine timeline |
| The repair service, the store method, the CLI, the guards and the backup | Logic (DeepSeek) | Data and file writes with tests |
| The two settings definitions and their readback | Logic (DeepSeek) | One declaration each, per the Finite Settings rule |
| The voice-processing flag, default off | Logic (DeepSeek) | One flag and one call before the tap install |
| a2 listening check and verdict | Visual (Opus medium) | A person hears the difference; the design is the settings note and the verdict |
| The Repair transcript Command-K item, progress and result states | Visual (Opus medium) | A surface, with focus, hit testing and states to review |
| The In person default prompt, if Q6 chooses a prompt | Visual (Opus medium) | One surfaced question, one control |
| The catalog, playbook and skill prose | Logic (DeepSeek) | Text that must match the code |
| The decision page for a before and after transcript, if asked | Visual (Opus medium) | A rendered comparison |

<!-- /ANCHOR:split -->

---

<!-- ANCHOR:dependencies -->
## 10. DEPENDENCIES

- `meeting-neural-aec.swift`, `streaming-mic-recorder.swift`, `meeting-session.swift`, `meeting-mic-recording.swift` and `audio-queue-input-recorder.swift` as they stand today.
- `TranscriptReconciler`, `TranscriptFormatter`, `MicTurnNormalizer` and their four suites.
- `DictationStore` and `GlobalSearchIndex.stepSourceWrite` for the repair write.
- Packet 062 for item (d) only.
- One diagnostics snapshot from a new recording, with the operator's yes, for item (a)'s verdict.

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 11. ROLLBACK PLAN

| Step | Rollback |
|------|----------|
| Filter | One setting to off, or pass `.preserveAll`; no stored state |
| Line cap | Two constants to `Int.max` |
| a1 reference | Revert one commit; the old estimator path is otherwise untouched |
| a2 voice processing | The flag is off by default; remove the setting if it never ships |
| Settings | Remove the two definitions; `AppConfig` decodes absent keys with the default |
| Repair | The sidecar backup, restored through `updateRawTranscript`; the recording is never changed |
| In person default | One resolution branch, revert it; 062's mode is unaffected |

No schema migration is planned, so no rollback needs a database change. If Q5 chooses a versioned transcript field, its migration gets its own rollback line in the build task before it is applied.

<!-- /ANCHOR:rollback -->
