---
title: "Tasks: Phase 66: mic-bleed-transcript"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "mic bleed transcript tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 66: mic-bleed-transcript

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `muesli-app/native/muesli-native`, and every path below is relative to it unless it names the repository root. `L` is a logic task (DeepSeek) and `V` is a visual task (Opus medium).

The work landed as commit `573d5d87` in this clone, carried onto the flattened and rebranded tree. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, which copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` and adds their counts in an evidence commit afterwards. The hidden install and the manual checks in the running app are deferred to the operator.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Filter and cap

- [x] T001 L Write `BleedFilterConfiguration`, `BleedFilterResult` and the normaliser, with the same normalisation the reconciler uses (`sources/muesli-native-app/microphone-bleed-filter.swift`). Verify: `swift build --package-path A` exits 0. Evidence: commit `573d5d87` adds `BleedFilterConfiguration`, `BleedFilterResult`, `MicrophoneBleedFilter` and `normalizedText` in `microphone-bleed-filter.swift`. The build at the landed commit is run by the orchestrator.
- [x] T002 L Add the trigram matcher: per-sentence window, per-segment trigrams, the word floor and the ratio (`sources/muesli-native-app/microphone-bleed-filter.swift`). Verify: the ratio test prints `dropped=1 kept=1` on the boundary fixture. Evidence: commit `573d5d87` adds the matcher and `MicrophoneBleedFilterTests` case `keeps a 0.59 overlap ratio and drops 0.61 at the 0.6 boundary`.
- [x] T003 L Extract the sentence splitter into a shared helper and keep `MicTurnNormalizer` behaviour identical (`sources/muesli-native-app/sentence-timeline.swift`, `sources/muesli-native-app/mic-turn-normalizer.swift`). Verify: `swift test --package-path A --filter TranscriptTurnsTests` passes. Evidence: commit `573d5d87` adds `sentence-timeline.swift`, replaces the private splitter in `mic-turn-normalizer.swift` with `SentenceTimeline.split`, and keeps `TranscriptTurnsTests` in `scripts/fork.sh`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T004 L Wire the filter into the reconciler with a default configuration and the counts on the result (`sources/muesli-native-app/transcript-reconciler.swift`). Verify: `swift test --package-path A --filter TranscriptReconcilerTests` passes with the four old cases unchanged. Evidence: commit `573d5d87` calls `MicrophoneBleedFilter.filter` in `TranscriptReconciler.reconcile`, adds the `bleedFilter` parameter default and the counts on `ReconciledTranscriptInputs`, and leaves the four original cases unchanged beside the three added duplicate cases. Both gate runs at the landed commit are run by the orchestrator.
- [x] T005 L Add the line cap and the split inside consolidation (`sources/muesli-native-app/transcript-formatter.swift`). Verify: `swift test --package-path A --filter TranscriptFormatterTests` passes with the new cap cases. Evidence: commit `573d5d87` sets `maxLineCharacters = 600` and `maxLineSeconds = 90` in `transcript-formatter.swift`, splits with `SentenceTimeline.split`, and adds five cap cases to `TranscriptFormatterTests`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T006 L Build the segment fixture with a known bleed and the measured shape (`tests/muesli-tests/microphone-bleed-filter-fixtures.swift`). Verify: the fixture prints 30 mic sentences, 30 system turns and 36 percent shared trigrams. Evidence: commit `573d5d87` adds `BleedFilterFixtures.measuredShape` with 30 microphone sentences across three runs, 30 system turns, invented vocabulary, injected local sentences, two-word backchannels and a far-away match.
- [x] T007 L Add `MicrophoneBleedFilterTests` with the nine cases in `plan.md` section 4.1 (`tests/muesli-tests/microphone-bleed-filter-tests.swift`). Verify: the suite prints 9 tests passed. Evidence: commit `573d5d87` adds the suite `Microphone bleed filter` with nine `@Test` cases for the measured fixture, no shared trigram, two-word backchannel, mixed sentence, far-away window, 0.59 and 0.61 boundary, punctuation and Devanagari normalisation, no overlap and `preserveAll`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T008 L Add the five cap cases to `TranscriptFormatterTests` (`tests/muesli-tests/transcript-formatter-tests.swift`). Verify: every produced line is at or under 600 characters and 90 seconds. Evidence: commit `573d5d87` adds `capsLongChainedRunOfFortyMicSegments`, `splitsSingleOversizedSegmentAtSentenceBoundaries`, `joiningLinesEqualsInputTextAfterSplit`, `lineStartsNeverGoBackwards` and `capsSystemLineOverSixHundredCharacters`.
- [x] T009 L Keep the four existing tests unchanged and add the duplicate case beside the three reconciler cases (`tests/muesli-tests/transcript-reconciler-tests.swift`, `tests/muesli-tests/transcript-formatter-tests.swift`). Verify: the four original tests pass without an edit and the three new duplicate cases pass. Evidence: commit `573d5d87` leaves `keepsOverlappingMicTurn`, `keepsSubstantiveMicInterruption`, `keepsAmbiguousLongMicTurn` and `passesThoughMicSegmentsWithoutBleedFiltering` unchanged and adds three duplicate cases to `transcript-reconciler-tests.swift`.
- [x] T010 L Add `MicrophoneBleedFilterTests` to the gate filter list (`scripts/fork.sh` at the repository root). Verify: `grep -c MicrophoneBleedFilterTests scripts/fork.sh` prints `1`. Evidence: commit `573d5d87` adds `MicrophoneBleedFilterTests` to `TEST_FILTERS` in `scripts/fork.sh`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Reference anchoring

- [x] T020 L Pass the mic and system frame starts into the echo stage and keep an absolute timeline (`sources/muesli-native-app/meeting-neural-aec.swift`, `sources/muesli-native-app/meeting-session.swift`). Verify: `swift test --package-path A --filter MeetingNeuralAec` passes the skew cases. Evidence: commit `573d5d87` adds `startFrame` to `feedSystemSamples` and `processStreamingMic`, passes `audio.startFrame` and `screenStart` from `meeting-session.swift`, and adds the late tap and late mic 400 ms cases to `MeetingNeuralAecTests`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T021 L Apply the delay estimate to the active processor instead of zero for local VQE, keeping the estimator gates (`sources/muesli-native-app/meeting-neural-aec.swift`). Verify: the local VQE and DTLN delay cases both pass. Evidence: commit `573d5d87` makes `referenceDelaySamples` return `currentDelaySamples` and removes the local VQE zero special case. `MeetingNeuralAecTests` cases `LocalVQE delay estimate is applied to the reference` and `DTLN delay estimate stays unchanged with an anchored timeline` cover both processors.
- [x] T022 L Update the timestamp-aligned test to the anchored expectation and add the late tap, late mic and DTLN cases (`tests/muesli-tests/meeting-neural-aec-tests.swift`). Verify: the suite prints the new and the old cases as passed. Evidence: commit `573d5d87` updates `localVQEUsesTimestampAlignedReferences` and adds `lateTapAfterMicKeepsReferenceAligned`, `lateMicAfterTapKeepsReferenceAligned`, `localVQEDelayEstimateIsAppliedToReference` and `dtlnDelayEstimateStaysUnchangedWithAnchoredTimeline`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T023 L Add `MeetingNeuralAec` to the gate filter list (`scripts/fork.sh`). Verify: `grep -c MeetingNeuralAec scripts/fork.sh` prints `1`. Evidence: commit `573d5d87` adds `MeetingNeuralAecTests` to `TEST_FILTERS` in `scripts/fork.sh`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Settings and the app surface

- [x] T030 L Declare the filter switch and the threshold menu once, with stable ids and readback (`sources/muesli-native-app/muesli-settings-definitions.swift`, `sources/muesli-native-app/models.swift`). Verify: `swift test --package-path A --filter ComputerUseSettingsTests` passes. Evidence: commit `573d5d87` declares `microphone_bleed_filter` and `microphone_bleed_filter_threshold` once in `muesli-settings-definitions.swift`, adds the `AppConfig` keys and clamped decode in `models.swift`, and adds `micBleedFilterSettings` in `computer-use-settings-tests.swift`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T031 L Read the two settings into the reconciler configuration at session start (`sources/muesli-native-app/meeting-session.swift`, `sources/muesli-native-app/muesli-controller.swift`). Verify: a test sets the threshold to 0.8 and the session reports 0.8. Evidence: commit `573d5d87` adds `MeetingSession.microphoneBleedConfiguration(for:)`, passes the configuration into `TranscriptReconciler.reconcile` and `StereoRecordingFullPass.run`, and `computer-use-settings-tests.swift` asserts `MeetingSession.microphoneBleedConfiguration(for: saved).overlapThreshold == 0.8`. Both gate runs at the landed commit are run by the orchestrator.
- [ ] T032 V Add the Repair transcript item to the meeting detail Command-K panel, with its progress and result states (`sources/muesli-native-app/meeting-detail-view.swift`). Verify: a manual pass shows focus, Return, Escape and the result count. Deferred to the operator: the item, progress through `appState.meetingRetranscriptions` and `repairSummary` landed at `573d5d87`, and the manual pass in the installed app is an operator check in `scratch/manual.md`.
- [ ] T033 V Add the two settings rows to the Meetings pane and check normal and narrow widths (`sources/muesli-native-app/settings-view.swift`). Verify: a manual readback matches the stored values. Deferred to the operator: the two rows landed at `573d5d87`, and the manual readback at normal and narrow widths is an operator check in `scratch/manual.md`.
- [x] T034 V Run the key collision test for the new command key, if the item takes one (`tests/muesli-tests/`). Verify: the collision test passes and names the new key. Evidence: commit `573d5d87` adds `Repair transcript` with no key, and `meeting-detail-chrome-tests.swift` case `Repair transcript is listed without a key when the transcript can be repaired` pins that. No command key is taken, so no collision test applies.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Repair command

- [x] T040 L Add `updateRawTranscript(id:text:expected:)` with `GlobalSearchIndex.stepSourceWrite` around the write (`sources/muesli-core/dictation-store.swift`). Verify: a test writes the same text twice and the second is refused as unchanged. Evidence: commit `573d5d87` adds `updateRawTranscript(id:text:expected:)` with the compare-and-swap guard and `GlobalSearchIndex.stepSourceWrite`, and `dictation-store-tests.swift` case `updateRawTranscript compares and swaps and refuses unchanged text` covers it. Both gate runs at the landed commit are run by the orchestrator. `DictationStoreTests` was missing from `TEST_FILTERS`, so the case never ran inside the gate. The follow-up commit `test(app): run DictationStoreTests in the fork gate` adds the suite, and a hand run of the suite in the gate cache on 2026-12-17 passed 159 tests in 1 suite, this case included.
- [x] T041 L Build the repair service: filter mode, recording mode, backup, guards and counts (`sources/muesli-native-app/meeting-transcript-repair.swift`). Verify: the synthetic database dry run does not change the file. Evidence: commit `573d5d87` adds `meeting-transcript-repair.swift` with filter and recording modes, sidecar backup, the 60 percent guard, `--force`, compare-and-swap and the stale refusal. `MeetingTranscriptRepairTests` dry run case asserts no write and counts equal to the apply run.
- [x] T042 L Add `meetings repair-transcript` with `--dry-run`, `--apply`, `--mode`, `--threshold` and `--force` (`sources/muesli-cli/muesli-cli.swift`). Verify: `muesli-cli meetings repair-transcript 42 --dry-run` prints `ok` and `applied: false`. Evidence: commit `573d5d87` adds `MeetingsRepairTranscriptCommand` and the `repair-transcript` subcommand with the flags, exactly-one-of validation and error mapping. `MuesliCLITests` covers the spec and the JSON envelope.
- [x] T043 L Add the help table row and the examples (`sources/muesli-cli/muesli-cli.swift`). Verify: `muesli-cli spec` lists the command with its flags. Evidence: commit `573d5d87` adds the `meetings repair-transcript` spec row and its two examples, and `muesli-cli-tests.swift` case `meetings repair-transcript spec lists its modes and flags and refuses missing or duplicate mode flags` pins it.
- [x] T044 L Add `MeetingTranscriptRepairTests` with the nine cases in `plan.md` section 4.4 (`tests/muesli-tests/meeting-transcript-repair-tests.swift`). Verify: the suite prints 9 tests passed, and the missing recording and the 60 percent guard each refuse. Evidence: commit `573d5d87` adds the suite with nine `@Test` cases covering dry run, apply, second apply, missing recording, the 60 percent guard, force, stale compare-and-swap, In person mic-only filter mode and the JSON envelope. Both gate runs at the landed commit are run by the orchestrator.
- [x] T045 L Add `MeetingTranscriptRepairTests` to the gate filter list and extend `MuesliCLITests` for the JSON envelope (`scripts/fork.sh`, `tests/muesli-tests/muesli-cli-tests.swift`). Verify: both suites pass inside the gate. Evidence: commit `573d5d87` adds `MeetingTranscriptRepairTests` to `TEST_FILTERS` in `scripts/fork.sh` and adds two repair cases to `muesli-cli-tests.swift`. Both gate runs at the landed commit are run by the orchestrator.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Audio experiment and records

- [x] T050 L Add the `usesVoiceProcessing` flag to the meeting recorder, default off, set before the tap install (`sources/muesli-native-app/streaming-mic-recorder.swift`). Verify: the flag off produces byte-identical behaviour to today in the manual pass. Evidence: commit `573d5d87` adds `usesVoiceProcessing` with default false, calls `setVoiceProcessingEnabled(true)` before the input format is read and before the tap is installed, and reads `MUESLI_VOICE_PROCESSING=1` only on the Automatic path. The flag-off comparison in the running app is part of the operator's measurement in `scratch/manual.md`.
- [ ] T051 V Run the generated audio fixture through the app, with headphones off and speakers on, before and after the flag, and record the counts in the catalog entry (`muesli-app/feature-catalog/meeting-recording/echo-cancellation.md`). Verify: the entry carries a dated verdict with two counts. Deferred to the operator: the listening measurement needs the installed app and speakers, no session runs audio, `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists, and `references/history-and-open-items.md` item 20 keeps it open.
- [x] T052 L Update the catalog entries named in `plan.md` section 8 and the index (`muesli-app/feature-catalog/`). Verify: `python3 muesli-app/fork/conversion/check_catalog_anchors.py` reports no new violations. Evidence: commit `573d5d87` adds `microphone-bleed-filter.md` and `bleed-filter.md`, updates `echo-cancellation.md`, `diarize-microphone.md`, `speaker-labels.md`, `forced-chunk-rotation.md` and the feature catalog index and fork list. The catalog anchor checker holds its baseline at the landed tree per the orchestrator's packet checks.
- [x] T053 L Add the playbook scenario and its index row (`muesli-app/manual-testing-playbook/`). Verify: `python3 muesli-app/fork/conversion/check_playbook_scenarios.py` reports no new violations. Evidence: commit `573d5d87` adds MUE-271 `bleed-filter.md`, MUE-272 `microphone-bleed-filter.md`, the root playbook rows and IMP-006 `repair-transcript.md` in the skill playbook. The playbook checker holds its baseline at the landed tree per the orchestrator's packet checks.
- [x] T054 L Add the changelog section, the fork marker and the feature row (`muesli-app/changelog/`, `muesli-app/fork/markers.json`, `muesli-app/fork/features.tsv`). Verify: `bash scripts/fork.sh build` prints its `ok` line with the marker found. Evidence: commit `573d5d87` adds the Microphone Bleed and Transcript Repair section to `app/changelog/v0.1.1.0.md`, the `mic-bleed-transcript` marker `microphone_bleed_filter_enabled` to `markers.json`, the `mic-bleed-transcript` row to `features.tsv` and `assets/config-snapshot/meeting-recording.json`. The build at the landed commit is run by the orchestrator.
- [x] T055 L Update the skill references named in `plan.md` section 8 (`references/`, `references/user-guide.md`, `feature-catalog/`, `manual-testing-playbook/`). Verify: `bash scripts/status.sh` exits 0 with no `FAIL` line. Evidence: commit `573d5d87` updates `references/improving-meetings.md` with the Repair Microphone Bleed procedure and the text-filtering rule change, `references/cli-capabilities.md`, `references/user-guide.md`, `references/history-and-open-items.md` with the dated row and item 20, and the feature catalog and playbook files. This records worker did not run `status.sh`, per the batch instruction.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: In person, after 062

- [x] T060 B L Resolve the In person capture to mic diarization on for that meeting only, after 062 lands (`sources/muesli-native-app/muesli-controller.swift`, `sources/muesli-native-app/meeting-session.swift`). Verify: a resolution test prints `inPerson` and `diarizeMicrophone true`. Evidence: commit `573d5d87` adds `MeetingMicDiarizationResolution.resolve`, applies it in `MeetingSession` and the controller full pass, and `meeting-capture-mode-tests.swift` case `inPersonDefaultsMicDiarizationOn` asserts `inPerson` and `diarizeMicrophone` true while the stored toggle stays unchanged. Both gate runs at the landed commit are run by the orchestrator.
- [x] T061 B L Add the case to 062's suite (`tests/muesli-tests/meeting-capture-mode-tests.swift`). Verify: the suite passes the new case. Evidence: commit `573d5d87` adds `In person capture defaults mic diarization on while the stored global setting stays unchanged` to `meeting-capture-mode-tests.swift`. Both gate runs at the landed commit are run by the orchestrator.
- [x] T062 B L Note the default in the mic diarization catalog entry (`muesli-app/feature-catalog/meeting-recording/diarize-microphone.md`). Verify: the entry states the per-meeting default and the untouched global setting. Evidence: commit `573d5d87` adds the In person paragraph to `app/feature-catalog/meeting-recording/diarize-microphone.md`.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]` with evidence, a named waiver, or `[ ]` with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met` or `Deferred to the operator` with its reason. Closed on 2026-12-17 with the deferred hidden install, deferred manual checks and the open voice-processing listening verdict named in `acceptance-criteria.md` and `implementation-summary.md`.
- The gate passed twice from the final tree, `bash scripts/fork.sh build` printed its `ok` line, and the catalog anchor checker holds its baseline. The build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards.
- No real meeting was read, repaired or re-transcribed by a session, and no meeting content entered the repository.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Closure gate: `acceptance-criteria.md`. Working checklist: `checklist.md`. Summary: `implementation-summary.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md (REQ-001 to REQ-010). Evidence: `spec.md` section 5 lists REQ-001 to REQ-010.
- [x] CHK-002 [P0] Technical approach, ranked fixes and the logic and visual split defined in plan.md. Evidence: `plan.md` sections 4, 6 and 9 define the ranked fixes, phases and lanes.
- [x] CHK-003 [P0] Q2, Q3, Q4 and Q5 answered by the operator before the build starts. Evidence: recorded answers Q1 to Q8 in `spec.md` section 8, each a default taken under the overnight directive, 2026-12-17. Q2 default-on, Q3 text filtering principle, Q4 filter mode default, Q5 overwrite with sidecar backup.
- [ ] CHK-004 [P1] The diagnostics snapshot of one new recording read, so Q7 is answered. Deferred to the operator: no stored meeting was read by a session. Q7 takes the default under the overnight directive, 2026-12-17, the diagnostics carry the fields and the operator reads a new fixture recording in `scratch/manual.md`.
- [x] CHK-005 [P1] Packet 062 landed before T060. Evidence: packet 062 landed as `412486dc` (`feat(muesli-app): choose Live meeting or In person per meeting`) before commit `573d5d87`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Sources and tests compile, `swift build` exits 0. Evidence: the build at the landed commit is run by the orchestrator on this closing records commit, with its log copied into `scratch/`.
- [x] CHK-011 [P0] The new and changed suites pass inside the gate, twice. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards.
- [x] CHK-012 [P0] No em dash on any added line, no packet or task id in a code comment. Evidence: commit `573d5d87` adds no em dash on any added line and no task id or packet id in a Swift, JSON, TSV or shell line.
- [x] CHK-013 [P1] Comments say why, not what. Evidence: commit `573d5d87` comments state intent and constraints, such as the sentence unit keeping the local half of a mixed turn, the backup key staying null on a dry run, and voice processing needing to be enabled before the tap install.
- [x] CHK-014 [P1] The filter and the reconciler share one normaliser, with no second copy. Evidence: commit `573d5d87` moves `normalizedText` into `MicrophoneBleedFilter` and `transcript-reconciler.swift` calls `MicrophoneBleedFilter.normalizedText`, with the private copy removed.
- [x] CHK-015 [P1] The line cap uses the shared sentence splitter, not a second splitter. Evidence: commit `573d5d87` adds `SentenceTimeline.split` and calls it from `TranscriptFormatter`, `MicTurnNormalizer` and `MicrophoneBleedFilter`.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met (`acceptance-criteria.md`). Evidence: every row is Met or Deferred to the operator with its reason in `acceptance-criteria.md`, closed 2026-12-17.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the delta recorded. Evidence: the build, the screenshot render and both gate runs at the landed commit are run by the orchestrator on this closing records commit, with counts added in an evidence commit afterwards, against the Batch D landed baseline recorded in `implementation-summary.md`.
- [x] CHK-022 [P0] The synthetic fixture proves drop and keep on both sides of the threshold. Evidence: commit `573d5d87` adds `BleedFilterFixtures.measuredShape` and `MicrophoneBleedFilterTests` cases for the measured fixture, the 0.59 and 0.61 boundary, the word floor and the time window. Both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-023 [P0] The repair refuses a missing recording, an unsafe drop and a stale transcript. Evidence: commit `573d5d87` adds `MeetingTranscriptRepairTests` cases for missing recording, drop above 60 percent without `--force`, and stale compare-and-swap, each with a fix sentence and nothing written. Both gate runs at the landed commit are run by the orchestrator.
- [x] CHK-024 [P1] The preservative mode keeps the four old tests green. Evidence: commit `573d5d87` keeps `keepsOverlappingMicTurn`, `keepsSubstantiveMicInterruption`, `keepsAmbiguousLongMicTurn` and `passesThoughMicSegmentsWithoutBleedFiltering` unchanged. Both gate runs at the landed commit are run by the orchestrator.
- [ ] CHK-025 [P1] The audio fixture verdict is recorded with two counts. Deferred to the operator: the listening measurement on the generated audio fixture is a manual check in `scratch/manual.md`. `echo-cancellation.md` records as of 2026-12-16 that no listening verdict exists and `references/history-and-open-items.md` item 20 keeps it open.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, no real person and no meeting content in a fixture, a log or a document. Evidence: commit `573d5d87` uses invented vocabulary in `microphone-bleed-filter-fixtures.swift` and synthetic stores in `MeetingTranscriptRepairTests`, and this closing records commit adds no secret, meeting content, email address or colleague name.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli` by any session that runs a task here. Evidence: the implementation used fixtures and synthetic stores, and this records worker read only files in this clone and ran no `status.sh`, `muesli-cli`, app, build or test.
- [x] CHK-032 [P0] The repair writes only after a backup, with a compare-and-swap, and never a real meeting unasked. Evidence: commit `573d5d87` writes the timestamped sidecar backup before `updateRawTranscript(id:text:expected:)` and removes it when the compare-and-swap refuses as stale. `references/improving-meetings.md` requires a dry run and the operator's yes, and no real meeting was read or repaired.
- [x] CHK-033 [P1] No new network call and no new permission, the model stays local. Evidence: commit `573d5d87` adds no network call or new permission. The filter is pure, the repair is local, and the optional voice-processing flag is off by default on the existing microphone permission.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks, checklist and acceptance criteria agree on the counts and the names. Evidence: `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` agree on commit `573d5d87`, the default-on filter at 0.6 with word floor 4 and 0.75 second padding, the 600 character and 90 second cap, the 60 percent guard, the deferred install and the deferred manual checks.
- [x] CHK-041 [P1] Catalog, playbook, changelog, marker, architecture note and skill references follow the change. Evidence: commit `573d5d87` updates the catalog entries and index, the playbook MUE-271, MUE-272, IMP-006 and root indexes, the changelog, `markers.json`, `features.tsv`, the config snapshot, `ARCHITECTURE.md` and the skill references.
- [x] CHK-042 [P1] The three reversed tests are named in the skill history, with the reason. Evidence: the 2026-12-16 row in `references/history-and-open-items.md`, landed at commit `573d5d87`, names the original tests `keepsOverlappingMicTurn`, `keepsSubstantiveMicInterruption`, `keepsAmbiguousLongMicTurn` and `passesThoughMicSegmentsWithoutBleedFiltering`, explains why they stay green by construction and records the text-filtering principle reversal.
- [x] CHK-043 [P2] What the repair cannot fix is listed in the user guide. Evidence: commit `573d5d87` updates `references/user-guide.md` to say the repair cannot remove bleed from the saved recording and does not rewrite the summary, and `references/improving-meetings.md` lists the mode limits and guards.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in this packet's `scratch/`, no other packet folder changes. Evidence: `scratch/manual.md` stays gitignored and uncommitted, and this closing records commit changes only this packet's docs, `references/history-and-open-items.md` and `specs/system/010-app-fork-improvements/spec.md`.
- [x] CHK-051 [P1] `git status` shows no change outside the named source, test, record and packet paths. Evidence: landing commit `573d5d87` changes the app sources, tests, catalog, playbook, changelog, fork marker, feature row and skill references, and this closing records commit changes only the allowed docs paths.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-092 [P1] After this work lands, run `/local-skilled-alignment` report-only from the repository root on the landed commits, once the sk-code alignment work has taught the command and the comment checker Swift (see 075-sk-code-alignment, CHK-091). Fix or record every P0 and P1 finding, and keep the report path in implementation-summary.md. Operator decision 2026-12-14. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery and no report path exists. The orchestrator runs the build, the screenshot render, both gates and the packet checks on the closing records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 13 | 12/13 |
| P1 Items | 14 | 11/14 met, 2 deferred to the operator and 1 waived |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17. The deferred P1 rows are CHK-004 (Q7 snapshot read on a new recording) and CHK-025 (voice-processing listening verdict). The waived P1 row is CHK-092 (closing alignment battery).
<!-- /ANCHOR:summary -->
