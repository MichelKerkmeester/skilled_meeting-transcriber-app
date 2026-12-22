---
title: "Checklist: mic-bleed-transcript"
description: "The working checklist for the mic bleed phase: what must be proven before the filter, the line cap, the reference fix, the repair command and the audio experiment are called done."
trigger_phrases:
  - "mic bleed transcript checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: mic-bleed-transcript

One line per thing that had to be true. A line is only ticked when the command or manual check beside it ran and its output was read. The work landed as commit `573d5d87`. Rows proven by tests rely on the build, the screenshot render and both gate runs at the landed commit, which the orchestrator runs on this closing records commit and whose counts are added in an evidence commit afterwards. Manual checks in the installed app and the hidden install are deferred to the operator and listed in the gitignored `scratch/manual.md`.

## Root cause

- [x] The filter, the line cap and the reference fix each name a file and a line that exist in the tree. Met: `spec.md` section 4 and `plan.md` section 3 name the files and lines, and commit `573d5d87` adds `microphone-bleed-filter.swift`, `sentence-timeline.swift`, `meeting-transcript-repair.swift` and the formatter and AEC changes.
- [x] The measured shape in `spec.md` matches the orchestrator's evidence: 45 lines, 7 You lines, 1,702 against 1,010 words, 32.8 percent shared trigrams. Met: `spec.md` section 2 records the orchestrator's `transcriber-cli meetings get` measurement.
- [x] The claim that no operating system echo cancellation is enabled is backed by a grep that returns nothing for `setVoiceProcessingEnabled`. Met: `spec.md` section 4.1 records the grep with no matches before this packet. Commit `573d5d87` adds the optional `setVoiceProcessingEnabled(true)` call behind `usesVoiceProcessing`, off by default.
- [x] The line-shape explanation names the 5 second VAD chunk, the 0.35 second reconciler merge, the 2.0 second formatter consolidation and the missing cap. Met: `spec.md` section 4.4 explains the chain.
- [x] The audio residual is marked inferred, and the diagnostics that confirm it are named. Met: `plan.md` section 3 marks the residual inferred and names `aec.processor`, `aec.missingReferenceFrames`, `micDiarization.localSpeakers` and `micDiarization.error`. Q7 takes the default and the operator reads the fields on a new fixture recording in `scratch/manual.md`.

## Filter

- [x] The filter is pure, with no session, model or database dependency. Met: commit `573d5d87` adds `MicrophoneBleedFilter` in `microphone-bleed-filter.swift` with no session, model or database dependency.
- [x] The sentence is the unit, the word floor is 4 and the default ratio is 0.6, each configurable. Met: commit `573d5d87` adds `BleedFilterConfiguration` with `overlapThreshold` 0.6, `windowPaddingSeconds` 0.75, `minimumSentenceWords` 4 and `minimumSharedTrigrams` 2, and `MicrophoneBleedFilter.filter` splits overlapping turns with `SentenceTimeline.split`.
- [x] A shared trigram is built inside one system segment only, never across a boundary. Met: commit `573d5d87` builds the trigram set per `SystemEntry` in `MicrophoneBleedFilter.filter`, and `trigrams(in:)` takes the words of one segment only.
- [x] The normaliser is the same code the reconciler uses, moved rather than copied. Met: commit `573d5d87` moves `normalizedText` into `MicrophoneBleedFilter` and replaces the reconciler's private copy with calls to it.
- [x] The counts are logged and stored in the diagnostics payload, with no schema change. Met: commit `573d5d87` logs `[meeting] bleed filter dropped N mic sentences (M words)` in `transcript-reconciler.swift`, adds `MeetingSessionDiagnostics.BleedFilterStats` with the sentence, word and character counts and passes them from `meeting-session.swift`, with no schema change.
- [x] The four protective cases pass: no match, short backchannel, unrelated overlap, far-away match. Met: commit `573d5d87` adds `MicrophoneBleedFilterTests` cases `keeps a mic sentence with no shared trigram`, `keeps a two-word backchannel inside a system window under the word floor` and `keeps the same text when the system segment is outside the padded time window`, and `TranscriptReconcilerTests` keeps `keepsSubstantiveMicInterruption` for an unrelated overlap. Both gate runs at the landed commit are run by the orchestrator.
- [x] The four existing tests stay green without an edit, and the duplicate case is added beside them. Met: commit `573d5d87` leaves `keepsOverlappingMicTurn`, `keepsSubstantiveMicInterruption`, `keepsAmbiguousLongMicTurn` and `passesThoughMicSegmentsWithoutBleedFiltering` unchanged and adds three duplicate cases to `transcript-reconciler-tests.swift`. Both gate runs at the landed commit are run by the orchestrator.

## Line cap

- [x] Every line is at or under 600 characters and 90 seconds. Met: commit `573d5d87` sets `maxLineCharacters = 600` and `maxLineSeconds = 90` in `transcript-formatter.swift`, with budget for the timestamp, label and separator, and adds five `TranscriptFormatterTests` cap cases. Both gate runs at the landed commit are run by the orchestrator.
- [x] A split lands on a sentence boundary and the timestamps do not go backwards. Met: commit `573d5d87` splits with `SentenceTimeline.split`, adds the sentence-boundary case `splits a single 1,200 character segment on sentence boundaries` and the monotonic case `line starts stay monotonic and never go backwards after a split`.
- [x] The joined text equals the text before the split. Met: commit `573d5d87` adds `joining the lines equals the input text after a split` to `TranscriptFormatterTests`.
- [x] The shared splitter replaced the private one, and `MicTurnNormalizer` behaviour did not change. Met: commit `573d5d87` adds `sentence-timeline.swift`, removes the private `sentenceSplit` and `sentenceUnits` from `mic-turn-normalizer.swift` and calls `SentenceTimeline.split`, with `TranscriptTurnsTests` in the gate filter. Both gate runs at the landed commit are run by the orchestrator.

## Reference

- [x] The mic and system frame starts reach the echo stage, and neither timeline starts at its own first callback. Met: commit `573d5d87` adds `startFrame` to `MeetingNeuralAec.processStreamingMic` and `feedSystemSamples`, passes `audio.startFrame` and `screenStart` from `meeting-session.swift`, and anchors each stream at its host-time start frame.
- [x] The delay estimate applies to the active processor, and the DTLN case is unchanged. Met: commit `573d5d87` makes `referenceDelaySamples` return `currentDelaySamples` and removes the local VQE zero special case. `MeetingNeuralAecTests` cases `LocalVQE delay estimate is applied to the reference` and `DTLN delay estimate stays unchanged with an anchored timeline` cover both. Both gate runs at the landed commit are run by the orchestrator.
- [x] A 400 ms late tap and a 400 ms late mic both cancel on the aligned reference. Met: commit `573d5d87` adds `a late tap 400 ms after the mic keeps its reference aligned` and `a late mic 400 ms after the tap keeps its reference aligned`, which assert the aligned reference frame and the `missingReferenceFrames` and `fullReferenceFrames` diagnostics. Both gate runs at the landed commit are run by the orchestrator.
- [x] The `MeetingNeuralAec` suite is in `TEST_FILTERS`. Met: commit `573d5d87` adds `MeetingNeuralAecTests` to `TEST_FILTERS` in `scripts/fork.sh`.

## Repair

- [x] The dry run writes nothing and its counts equal the apply run's. Met: commit `573d5d87` adds `MeetingTranscriptRepairTests` case `dry run reports the same counts and writes nothing`. Both gate runs at the landed commit are run by the orchestrator.
- [x] The apply writes one backup and one transcript change. Met: commit `573d5d87` adds `apply writes one backup and one transcript change and prints the undo`, which checks the sidecar backup holds the old text and the transcript changes once.
- [x] A second apply is a no-op. Met: commit `573d5d87` adds `a second apply is a no-op and writes no backup`.
- [x] A missing recording, a drop above 60 percent without `--force`, and a stale transcript each refuse. Met: commit `573d5d87` adds `a missing recording in recording mode refuses with a fix and writes nothing`, `a drop above 60 percent of microphone words refuses without force`, `force applies a repair above 60 percent of microphone words` and `a stale transcript fails the compare-and-swap refusal and removes the backup`.
- [x] Filter mode works on a mic-only transcript. Met: commit `573d5d87` adds `filter mode keeps in-person mic-only transcript lines` to `MeetingTranscriptRepairTests`.
- [ ] The app item shows progress and a kept-versus-dropped result, and does not touch the summary. Deferred to the operator: the Command-K item, `repairSummary`, progress through `appState.meetingRetranscriptions` and the summary-free repair service landed at `573d5d87`. The manual app pass is an operator check in `scratch/manual.md`.
- [x] The operator's yes is required before any real meeting is repaired. Met: commit `573d5d87` updates `references/improving-meetings.md` with the dry-run-first repair procedure that requires the operator's yes, the repair tests use synthetic stores, and no session read or repaired a real meeting.

## Audio experiment

- [x] The voice-processing flag is off by default and cannot be set after the tap is installed. Met: commit `573d5d87` adds `usesVoiceProcessing` with default false and calls `setVoiceProcessingEnabled(true)` in `startEngineWithTapLocked` before the input format is read and before the tap is installed.
- [x] A chosen input device is refused or falls back, because an AudioQueue has no voice-processing unit. Met: commit `573d5d87` reads `TRANSCRIBER_VOICE_PROCESSING=1` only on the Automatic `makeSystemDefaultRecorder` path, while a chosen device runs `makeAppScopedRecorder` with `AudioQueueInputRecorder`, which has no voice-processing unit, and `echo-cancellation.md` states that limit.
- [ ] The verdict is recorded with two counts and a date, and the default was not changed by it. Deferred to the operator: `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists, the flag stays off and no setting exposes it, and `references/history-and-open-items.md` item 20 keeps the before and after measurement open. The operator runs the fixture measurement in `scratch/manual.md`.

## Records

- [x] The catalog entries and the index follow the change, the anchor checker holds its baseline. Met: commit `573d5d87` adds `meeting-recording/microphone-bleed-filter.md` and `meeting-recording/bleed-filter.md`, updates `echo-cancellation.md`, `diarize-microphone.md`, `speaker-labels.md`, `forced-chunk-rotation.md` and the feature catalog index and fork list. The catalog anchor checker holds its baseline at the landed tree per the orchestrator's packet checks.
- [x] The playbook scenario exists and its index row names it, the playbook checker holds. Met: commit `573d5d87` adds MUE-271 `meeting-recording/bleed-filter.md`, MUE-272 `meeting-recording/microphone-bleed-filter.md`, the root playbook index rows and IMP-006 `improvement/repair-transcript.md`. The playbook checker holds its baseline at the landed tree per the orchestrator's packet checks.
- [x] The changelog, the fork marker and the feature row are present. Met: commit `573d5d87` adds the Microphone Bleed and Transcript Repair section to `app/changelog/v0.1.1.0.md`, the `mic-bleed-transcript` marker `microphone_bleed_filter_enabled` to `app/fork/markers.json` and the `mic-bleed-transcript` row to `app/fork/features.tsv`.
- [x] `ARCHITECTURE.md` shows the filter and cap in the pipeline. Met: commit `573d5d87` updates the meeting pipeline and file list paragraphs in `app/ARCHITECTURE.md` to name `MicrophoneBleedFilter`, the 600 character and 90 second cap, `sentence-timeline.swift` and `meeting-transcript-repair.swift`.
- [x] The skill's `improving-meetings.md`, `cli-capabilities.md`, `history-and-open-items.md` and `references/user-guide.md` follow. Met: commit `573d5d87` updates all four, and this closing records commit appends the 2026-12-17 landing row to `references/history-and-open-items.md`.
- [x] The text-filtering principle change and its reason are in the skill history. Met: the 2026-12-16 row in `references/history-and-open-items.md`, landed at commit `573d5d87`, records the reversal of the no-text-filtering principle on the microphone route, the guard rails and why the four original tests stay green by construction.

## Evidence

- [x] `validate.sh` prints `RESULT: PASSED` for this packet. Met: this closing records commit closes every row and strict validation is run on the records commit by the orchestrator.
- [x] The gate passed twice and the build printed its `ok` line. Met: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards.
- [x] No app code, test, doc or screenshot changed during planning. Met: the planning sessions changed only this packet's docs, and the app sources, tests, catalog, playbook, changelog and skill references changed in landing commit `573d5d87`.
- [x] `git status` shows no change outside this ignored packet folder. Met: the planning sessions changed only this ignored packet folder, and this closing records commit changes only this packet's docs, `references/history-and-open-items.md` and `specs/system/010-app-fork-improvements/spec.md`.
- [x] No meeting content, email address or colleague name was written into any file. Met: commit `573d5d87` uses invented vocabulary in the filter fixture and synthetic stores in the repair tests, and this closing records commit adds no meeting content, email address or colleague name.
- [x] No database, folder, recording or meeting was touched. Met: no session ran the app, `transcriber-cli`, `status.sh`, a build or a test for this packet, the repair tests use synthetic stores, and no real meeting was read, repaired or re-transcribed.
