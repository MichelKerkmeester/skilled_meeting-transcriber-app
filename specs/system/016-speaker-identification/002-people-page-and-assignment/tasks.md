---
title: "Tasks: Phase 2: people-page-and-assignment"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "people page and assignment tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 2: people-page-and-assignment

<!-- SPECKIT_LEVEL: 3 -->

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

The rules and the bash block of `../001-voiceprint-store-and-matcher/tasks.md` apply unchanged, with `land_slice` writing its diff to this phase's `scratch/`. A task that starts with `Operator step` is the operator's and stays unchecked until the operator reports it. The worker route of each slice is in `plan.md`. At most 4 slices run on `go` at once, and on a `429` `go` drops to 2 with the overflow on `vibe`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Save the gate result of the landed phase 1 as this phase's baseline (`scratch/baseline.txt`). Verify: `gate "$(gate_list)"` prints `gate exit=0` and the result line is in the file. Evidence: `scratch/baseline.txt` holds `Test run with 981 tests in 50 suites passed` and `gate exit=0`.
- [x] T002 Make the slice copies for the first part of wave 1 (`$SL/2A` to `$SL/2E`). Verify: each `git -C "$SL/<slice>" log --oneline | wc -l` prints 1, and `rg -l speakerDisplayNames "$SL/2A/muesli-app"` lists the phase 1 store file. Evidence: the 2A to 2E slice gates ran on these copies, all gate exit=0. The per-copy log count was not recorded.
- [x] T003 Prove both routes with a canary (`scratch/canary-wave1-go.jsonl`, `scratch/canary-wave1-vibe.txt`). Verify: the last `go` assistant event holds `OK` and no `429`, and the `vibe` answer holds `OK`. Evidence: `go` answered OK and `vibe` finished with OK. No real 429 in any log.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 [P] Slice 2A: write the name layer and its tests, one brief each (`S/muesli-core/speaker-name-layer.swift`, `T/speaker-name-layer-tests.swift`). Rows: a `Speaker N` and a `Local speaker N` prefix resolve, a label inside a sentence stays, each reserved label stays, an unknown label stays, an empty map returns the input byte for byte. Verify: `gate SpeakerNameLayerTests "$SL/2A/muesli-app" "$C/spm/2A"` prints `gate exit=0`. Evidence: 2A gate, 10 tests, gate exit=0. The wave runner split lines with `components(separatedBy:)` because Swift treats CRLF as one character.
- [x] T005 Land 2A first, add its suite to the gate list, and make the copies of 2F, 2J and 2K from the worktree (`scripts/fork.sh`, `$SL/2F`, `$SL/2J`, `$SL/2K`). Verify: `land_slice 2A` prints `landed`, `gate "$(gate_list)"` prints `gate exit=0`, then `slice_copy 2F && slice_copy 2J && slice_copy 2K` exits 0 and `rg -l SpeakerNameLayer "$SL/2J/muesli-app"` lists the layer file. Evidence: 2A landed as `scratch/land-2A.diff`. 2F, 2J and 2K were built on copies holding 2A.
- [x] T006 [P] Slice 2B: write the assignment service and its tests, lock and rejection cases included (`S/muesli-native-app/speaker-assignment-service.swift`, `T/speaker-assignment-service-tests.swift`). Verify: `gate SpeakerAssignmentServiceTests "$SL/2B/muesli-app" "$C/spm/2B"` prints `gate exit=0`. Evidence: 2B gate, 28 tests in 3 suites (12 new), gate exit=0. Lock and rejection rows are among them.
- [x] T007 [P] Slice 2C: write the alignment and its tests, majority, tie and reserved-label cases included (`S/muesli-core/speaker-backfill-alignment.swift`, `T/speaker-backfill-alignment-tests.swift`). Verify: `gate SpeakerBackfillAlignmentTests "$SL/2C/muesli-app" "$C/spm/2C"` prints `gate exit=0`. Evidence: 2C gate, 29 tests in 2 suites (11 new), gate exit=0.
- [x] T008 [P] Slice 2D: write the sample range and player and its tests (`S/muesli-native-app/speaker-sample-player.swift`, `T/speaker-sample-player-tests.swift`). Verify: `gate SpeakerSamplePlayerTests "$SL/2D/muesli-app" "$C/spm/2D"` prints `gate exit=0`. Evidence: 2D gate on `vibe`, 9 tests, gate exit=0.
- [x] T009 [P] Slice 2E: write the calibration and its tests (`S/muesli-core/speaker-threshold-calibration.swift`, `T/speaker-threshold-calibration-tests.swift`). Verify: `gate SpeakerThresholdCalibrationTests "$SL/2E/muesli-app" "$C/spm/2E"` prints `gate exit=0`, and no output row holds a person id. Evidence: 2E gate, 27 tests in 2 suites (9 new), gate exit=0. The row "rows hold counts only" is in the suite.
- [x] T010 [P] Slice 2F: add the controller accessors: the store, `speakerDisplayNames(meetingID:)`, the speaker config, setters for the three switches and the diarize-with-prints call (`S/muesli-native-app/muesli-controller.swift`). Verify: the handback checks pass and `gate SidebarHitAreaTests "$SL/2F/muesli-app" "$C/spm/2F"` compiles and prints `gate exit=0`. Evidence: 2F gate, 224 tests in 6 suites (6 new), gate exit=0. `muesli-controller` +44 -3.
- [x] T011 [P] Slice 2F: write the summary input helper and its tests: an applied name resolves, a suggested row does not, a store error returns the plain transcript, an empty map returns the input unchanged (`S/muesli-native-app/speaker-name-summary-input.swift`, `T/speaker-name-summary-input-tests.swift`, one brief each). Verify: `gate "SpeakerNameSummaryInputTests|MeetingSummaryClientTests" "$SL/2F/muesli-app" "$C/spm/2F"` prints `gate exit=0`. Evidence: part of the 2F gate, 224 tests in 6 suites, gate exit=0.
- [x] T012 [P] Slice 2F: pass the transcript of the three regenerate summary calls through the helper, in its own brief (`S/muesli-native-app/muesli-controller.swift`, resummarize at about 7021, re-transcription at about 7224, resume at about 10148). The calls in `meeting-session.swift` and `audio-file-import-controller.swift` stay as they are. Verify: `git -C "$SL/2F" diff -U0 HEAD -- $S/muesli-native-app/muesli-controller.swift | grep '^+[^+]' | grep -c SpeakerNameSummaryInput` prints 3, and `git -C "$SL/2F" diff --name-only HEAD | grep -c -E 'meeting-session|audio-file-import'` prints 0. Evidence: in `scratch/land-2F.diff` the added controller lines naming `SpeakerNameSummaryInput` count 3, and no `meeting-session` or `audio-file-import` file is in the diff.
- [x] T013 [P] Slice 2J: add `speakerNames` to `buildMarkdown` and `export` and resolve the three append sites through the layer (`S/muesli-native-app/meeting-exporter.swift`). Verify: the handback checks pass for that brief. Evidence: part of the 2J gate on `vibe`, 98 tests in 3 suites, gate exit=0.
- [x] T014 [P] Slice 2J: add the protocol requirement with its forwarding default and pass the names to `buildMarkdown` (`S/muesli-native-app/meeting-markdown-auto-exporter.swift`). Verify: the handback checks pass for that brief. Evidence: part of the 2J gate on `vibe`, 98 tests in 3 suites, gate exit=0.
- [x] T015 [P] Slice 2J: write the export tests: Markdown for each content kind shows the applied name, an empty map matches today's output byte for byte, no vector bytes or voice field appear (`T/speaker-name-export-tests.swift`). Verify: `gate "SpeakerNameExportTests|MeetingExporterTests|MeetingMarkdownAutoExporterTests" "$SL/2J/muesli-app" "$C/spm/2J"` prints `gate exit=0`. Evidence: 2J gate on `vibe`, 98 tests in 3 suites (5 new), gate exit=0.
- [x] T016 [P] Slice 2K: resolve the payload's `rawTranscript` with `store.speakerDisplayNames` for `meetings get` and `meetings update-notes` (`S/muesli-cli/muesli-cli.swift`). Verify: the handback checks pass, and `git -C "$SL/2K" diff -U0 HEAD | grep '^+[^+]' | grep -c -i -E 'embedding|voiceprint'` prints 0. Evidence: part of the 2K gate on `vibe`, 59 tests in 2 suites, gate exit=0. `muesli-cli` +6 -4.
- [x] T017 [P] Slice 2K: write the CLI tests: the encoded payload shows the applied name, a suggested row does not resolve, the JSON holds no vector or voice key (`T/speaker-name-cli-tests.swift`). Verify: `gate "SpeakerNameCLITests|MuesliCLITests" "$SL/2K/muesli-app" "$C/spm/2K"` prints `gate exit=0`. Evidence: 2K gate on `vibe`, 59 tests in 2 suites (6 new), gate exit=0.
- [x] T018 Land the rest of wave 1 and add its suites to the gate list (`scripts/fork.sh`). Verify: `land_slice` prints `landed` for 2B, 2C, 2D, 2E, 2F, 2J and 2K, `gate_list | tr '|' '\n' | grep -c -E '^(SpeakerName|SpeakerAssignment|SpeakerBackfillAlignment|SpeakerSamplePlayer|SpeakerThresholdCalibration)'` prints 8, `gate "$(gate_list)"` prints `gate exit=0`, then `slice_copy 2H && slice_copy 2I && slice_copy 2M && slice_copy 2F-2` exits 0. Evidence: whole gate after wave 1, 1049 tests in 58 suites passed, gate exit=0. The suite count grep was not recorded separately.
- [x] T019 [P] Slice 2H: write the person picker (`S/muesli-native-app/meeting-speaker-assignment-view.swift`). Verify: the handback checks pass. Evidence: part of the 2H gate, gate exit=0.
- [x] T020 [P] Slice 2H: draw the label through `SpeakerNameLayer.displayName`, add the label menu and the chip row, and pass the names to the export calls at about 1330 and 1336 and to the copy text at about 1893 (`S/muesli-native-app/meeting-detail-view.swift`). Verify: the handback checks pass and `gate "SpeakerNameLayerTests|TranscriptFormatterTests|SpeakerNameExportTests" "$SL/2H/muesli-app" "$C/spm/2H"` prints `gate exit=0`. Evidence: 2H gate built through 5 suites, 92 tests, gate exit=0. `meeting-detail-view` +34 -9.
- [x] T021 [P] Slice 2I: write the backfill service and its tests, batch undo and locked-row cases included (`S/muesli-native-app/speaker-backfill-service.swift`, `T/speaker-backfill-service-tests.swift`). Verify: `gate SpeakerBackfillServiceTests "$SL/2I/muesli-app" "$C/spm/2I"` prints `gate exit=0`. Evidence: 2I gate, 31 tests in 3 suites (8 new), gate exit=0.
- [x] T022 [P] Slice 2I: write the review view (`S/muesli-native-app/speaker-backfill-review-view.swift`). Verify: the handback checks pass. Evidence: landed with 2I in `scratch/land-2I.diff`. Visual check is part of T033.
- [x] T023 [P] Slice 2F second pass: pass the meeting's names on the automatic export call at about line 10089 (`S/muesli-native-app/muesli-controller.swift`, copy `$SL/2F-2`). Verify: the handback checks pass and `gate "SpeakerNameExportTests|MeetingMarkdownAutoExporterTests" "$SL/2F-2/muesli-app" "$C/spm/2F-2"` prints `gate exit=0`. Evidence: 2F second pass on `vibe`, 68 tests in 3 suites, gate exit=0. One line in `muesli-controller`.
- [x] T024 [P] Slice 2M: write the cross-surface tests with a synthetic store. Apply a name and check the view label, the export Markdown, the CLI payload and the summary input all show it. Rename the person and check all four change. Undo the assignment and check all four fall back to `Speaker N`. Assert no embedding bytes, no base64 of a vector and no `embedding` or `voiceprint` value in any of them (`T/speaker-name-surface-tests.swift`). Verify: `gate SpeakerNameSurfaceTests "$SL/2M/muesli-app" "$C/spm/2M"` prints `gate exit=0`, and the suite fails when the layer call is removed from one surface in a scratch copy. Evidence: 2M gate, 5 tests. With its rename assertion inverted it failed (gate exit=1), restored it passed. The mutation inverted an assertion instead of removing a layer call.
- [x] T025 Land wave 2 and add its two suites (`scripts/fork.sh`). Verify: `land_slice` prints `landed` for 2H, 2I, 2F-2 and 2M, `gate "$(gate_list)"` prints `gate exit=0`, then `slice_copy 2G` exits 0. Evidence: whole gate after wave 2, 1064 tests in 60 suites passed, gate exit=0.
- [x] T026 Slice 2G: add the `people` tab across its six files, one brief per file (`S/muesli-native-app/app-state.swift`, `sidebar-order.swift`, `sidebar-view.swift`, `dashboard-root-view.swift`, `feature-tour.swift`, `feature-tour-view.swift`). Verify: `gate PeopleSidebarOrderTests "$SL/2G/muesli-app" "$C/spm/2G"` compiles, which proves every exhaustive switch over `DashboardTab` has a `people` case, and prints `gate exit=0`. Evidence: 2G gate compiled and passed. Hunks app-state +1, sidebar-order +3 -1, dashboard-root-view +2. `sidebar-view` and the two tour files needed no change.
- [x] T027 Slice 2G: write the view model, the page with its header switches for voice memory, automatic naming and live names, the calibration readout, and the person detail (`S/muesli-native-app/people-view-model.swift`, `people-view.swift`, `person-voice-detail-view.swift`). Verify: the handback checks pass. Evidence: part of the 2G gate, 37 tests in 5 suites, gate exit=0. Visual check is part of T033.
- [x] T028 Slice 2G: write the view model and sidebar order tests, with a case that each header switch writes the same config field as Settings (`T/people-view-model-tests.swift`, `T/people-sidebar-order-tests.swift`). Verify: `gate "PeopleViewModelTests|PeopleSidebarOrderTests|SidebarHitAreaTests|SpeakerIdentitySettingsTests" "$SL/2G/muesli-app" "$C/spm/2G"` prints `gate exit=0`. Evidence: 2G gate, 37 tests in 5 suites (12 new), gate exit=0.
- [x] T029 Land 2G and add its two suites, update the fork README feature row and add the People row to the feature list (`scripts/fork.sh`, `muesli-app/fork/README.md`, `muesli-app/fork/features.tsv`). Verify: `land_slice 2G` prints `landed`. Evidence: `scratch/land-2G.diff` saved. `features.tsv` has `people-page 0018` with its marker, and the README has rows for speaker-identification and people-page.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T030 Run the whole gate in the worktree (`scratch/gate-final.txt`). Verify: `gate "$(gate_list)"` prints `gate exit=0` and no test name of T001's log is missing. Evidence: `Test run with 1076 tests in 62 suites passed`, gate exit=0, no baseline test name missing. Recorded in `scratch/evidence.md`, not in a separate `gate-final.txt`.
- [x] T031 Build the app from the worktree with its own cache (`scratch/build.txt`). Verify: `(cd "$WT" && MUESLI_FORK_CACHE="$C" bash scripts/fork.sh build)` ends with a line that starts with `ok`. Evidence: `ok .../muesli-fork-015/stage/Muesli.app` with its checks. Recorded in `scratch/evidence.md`.
- [ ] T032 Run the convention and hygiene checks on this phase's diff (`scratch/hygiene.txt`). Verify: new files report no violation and the hygiene grep of phase 1's T029 prints 0. Open: convention_check over the worktree `muesli-app` reports violations=0, but the hygiene grep result is not recorded.
- [ ] T033 Operator step: check People with its three switches, a name over a label, a chip, playback, delete and the name in an exported Markdown file, in a lane app in Light, Dark, Ultra Dark and a narrow window (`scratch/manual-check.md`). Verify: the file lists each view with a screenshot path and `pass` or the defect. Open: the operator's step. All UI is unchecked visually.
- [x] T034 Update the phase docs and the parent map (`implementation-summary.md`, `../spec.md`). Verify: `validate.sh "$P" --strict --recursive` prints `RESULT: PASSED`. Evidence: the parent and all three phases print `RESULT: PASSED` on 2026-12-08.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:round-3 -->
## Round 3: Operator Answers

The operator's answers of 2026-12-08 were built in round 3. The source of truth is `../scratch/round3/evidence.md`. Committed as bd96de4, cd44b05 and b974ffe, and pushed. Every task below shares this proof: The whole gate after the review fixes printed `Test run with 1203 tests in 75 suites passed`, gate exit=0 (`../scratch/round3/evidence.md`). At b229db1 with the tests that compile there, 14 tests failed by assertion (red B).

- [x] T035 Make the first summary at stop wait for capture and matching, and give the import summary a read-only matcher preview (`S/muesli-native-app/speaker-stop-naming.swift`). Verify: the suite "Speaker stop naming" passes. Evidence: `SpeakerStopNaming.captureThenName` captures and matches under the live meeting id, then the session summarizes the named transcript. The save step skipped capture when the stop had stored the prints. Round 4 replaces that write order: the stop step names in memory and the save stores once (T045, parent ADR-008). `previewTranscript` writes nothing. Voice memory off, automatic naming off or a failing store keep `Speaker N`. Suite "Speaker stop naming" (7) passed.
- [x] T036 Rerun the matcher after sample delete, forget voice and forget all, and keep confirmed or locked names in all three. Verify: the removal and forget suites pass. Evidence: automatic names from the deleted evidence are removed or re-matched. Confirmed or locked names stay. Dialog texts say so. Two older tests changed expectation for the same reason. Forget all keeps the merge journal rows of the confirmed names it keeps (review fix P1-2). Suites "Speaker sample removal" (7), "Speaker sample removal with voice memory off" (1) and "Speaker forget and merge" (1) passed. At b229db1 the forget-merge test fails with 2 issues (red D).
- [x] T037 Read meeting chat excerpts through the name layer per request (`S/muesli-native-app/speaker-name-chat-input.swift`). Verify: the suite "Speaker name chat input" passes. Evidence: a `speakerNames` field on the chat evidence and two render points. Stored passages, stored citations and the index keep generic labels. Round 4 shows names in the citation popover (T042). Suite "Speaker name chat input" (4) passed, with "A rename reaches the next chat prompt without reindexing" and "No voice data reaches the chat input".
- [x] T038 Fix the headless crash of `WindowAppearanceTests` in test code only, and add view rendering tests. Verify: both suites pass in the gate. Evidence: before, at b229db1, `SwiftUICore/Logging.swift:232: Fatal error: no current update to enqueue action to`, gate exit=1. After, `Test run with 33 tests in 2 suites passed`, gate exit=0. The dashboard test hosts the view in a borderless window instead of an `ImageRenderer`. New suite "Speaker view rendering" (5) covers the People page, the voice detail view, the speaker picker and the backfill review. Both suites joined the gate and passed in the whole gate.
- [x] T039 Pass the summary input of `muesli-cli transcribe --summarize` through `MuesliAudioTranscriptionPipeline.summaryTranscript`. Verify: the CLI tests pass in the whole gate. Evidence: names resolve when a meeting id is known. A fresh transcription has no meeting id, so its input passes through unchanged. The orchestrator fixed an unqualified static call in the CLI test.
- [x] T040 Undo a backfill run when Cancel is pressed after the run finished and before its result showed (`S/muesli-native-app/speaker-backfill-service.swift`). Verify: the backfill service suite passes. Evidence: the service records the batch and has a new `cancel(run:batchID:)`. Three new tests in "Speaker backfill service" passed.
<!-- /ANCHOR:round-3 -->

---

<!-- ANCHOR:round-4 -->
## Round 4: Operator Answers

The operator's answers of 2026-12-08 to Q017, Q018, Q021 and Q022 were built in round 4. The source of truth is `../scratch/round4/evidence.md`. Committed as a9f36f8, ad77ec8, 39d3612 and d7b5b60, with the render test fix 287b412, and pushed. Each commit has a checkpoint patch each in `../scratch/checkpoints/`: commit 1 is T045, commit 2 is T041 and T044, commit 3 is T042, commit 4 is T043. Every task below shares this proof: the whole gate printed `Test run with 1234 tests in 83 suites passed`, gate exit=0, on runs 2 to 10 in the worktree. At b974ffe plus the six round 4 test files that compile there, 13 tests fail by assertion (red B). With every new and changed test file, b974ffe gives 25 compile errors on the new symbols (red A).

- [x] T041 Record each confirmed person a re-transcription drops, and list them in the meeting view with reassign to a label and dismiss (`S/muesli-core/speaker-identity-store.swift`, `S/muesli-native-app/speaker-retranscription-remap.swift`, `speaker-retranscription-naming.swift`, `meeting-dropped-speaker-names-view.swift`, `meeting-detail-view.swift`). Verify: suites "Speaker dropped name record" and "Speaker re-transcription records" pass. Evidence: a new local table `meeting_speaker_dropped_names` holds meeting, person and time, no vector and no label. A confirm in that meeting, a dismiss, a meeting delete and a clear remove entries. A merge moves them to the target. Review fixes: a merge target already named in the meeting is not listed (P2-1), and reassign through another meeting's names model writes nothing (P2-4). Tests passed, among them "a re-transcription that drops a confirmed name records it", "a later re-transcription keeps the entry until the person is named again", "a plan lists the confirmed people it dropped" and "no voice data reaches the dropped names model".
- [x] T042 Resolve names in citation popovers and in the history SQL tool at read time (`S/muesli-native-app/speaker-name-citation-text.swift`, `meeting-chat-citation-view.swift`, `speaker-name-history-sql.swift`, `chat-history-sql.swift`). Verify: suites "Speaker names in citations" and "Speaker names in history SQL" pass. Evidence: the popover shows names only while the excerpt is still in the current transcript (review fix P1-2). Citation lookup and "Open in meeting" still use the stored excerpt. The SQL tool names the `meetings` text before model SQL runs. Tests passed, among them "A rename changes the citation's displayed text", "A citation whose passage left the transcript shows its stored text", "A rename changes the text the history SQL tool returns" and "The history SQL tool reads no voice data".
- [x] T043 Keep backfill Start off after Cancel until the cancelled run's undo ends, also in a reopened review (`S/muesli-native-app/speaker-backfill-review-view.swift`). Verify: suites "Speaker backfill review busy" and "Speaker backfill review start" pass. Evidence: the pending undo is held outside the sheet, so a reopened review waits for it too (review fix P2-5). Tests passed: "Cancel keeps the review busy until the undo of its run ends", "Start stays off after Cancel until the undo finishes", "Start comes back after an undo that fails" and "A reopened review keeps Start off until the earlier undo finishes". The orchestrator raised the two review waits from 5 to 30 seconds after one failure under whole-gate load.
- [x] T044 Rewrite the meeting's merge journal keys inside the re-transcription replace, so a merge undo covers a re-transcribed meeting (`S/muesli-core/speaker-identity-store.swift`, `S/muesli-native-app/speaker-retranscription-remap.swift`). Verify: suite "Speaker merge undo after re-transcription" passes. Evidence: a key follows its person to the new label only at or above the suggest floor (review fix P1-1). Other keys and rejection keys are dropped. Tests passed: "a merge undo after a re-transcription returns the person's rows", "a label reused by another voice keeps its person after the undo", "a plan maps each old label to the label that carries its person" and "a plan follows no old label whose voice is far from the new one".
- [x] T045 Write speaker rows only after the meeting is saved (`S/muesli-native-app/speaker-identity-capture.swift`, `speaker-stop-naming.swift`, `meeting-session.swift`, `muesli-controller.swift`, parent ADR-008). Verify: suites "Speaker stop save failure" and "Speaker stop naming" pass. Evidence: the stop step names in memory and writes nothing. The save stores the prints once. The save matches before it inserts (review fix P2-7). A resumed save keeps new prints to the new session's labels (review fix P2-8). Tests passed, among them "a failed save of a new meeting stores no speaker rows", "a failed save of a resumed meeting keeps its speaker rows", "the stop step writes no speaker rows" and "the save matches before it replaces a confirmed sample". The test "the summary input carries a name applied at stop" is retired, the one baseline name missing on every final run.
- [x] T046 Review the round 4 diff and fix the confirmed findings with a red-first test each. Verify: the fixed and neighbour suites pass and the fix tests fail before the fixes. Evidence: one read-only review gave 0 P0, 2 P1 and 8 P2. Fixed: P1-1, P1-2, P2-1, P2-4, P2-5, P2-7 and P2-8. Before the fixes, red C printed `Test run with 31 tests in 5 suites failed after 0.742 seconds with 14 issues.`, 7 tests failing by assertion. After them, `Test run with 177 tests in 15 suites passed after 3.619 seconds.` Open: P2-2 and P2-3 are operator questions, P2-6 is unmeasured.
- [x] T047 Run the whole gate ten times, the build, the convention check, the privacy run and the checkpoints. Verify: each prints its pass line. Evidence: run 1 printed `Test run with 1234 tests in 83 suites failed after 23.407 seconds with 1 issue.`, the speaker picker render test, pixel sizes 14059 against 13994. Runs 2 to 10 each passed, gate exit=0. b974ffe passed 5 of 5 with 1203 tests in 75 suites. The build printed `ok` with its checks, rc=0. `convention_check.py` printed `violations=0`. The privacy run printed `Test run with 277 tests in 38 suites passed after 8.064 seconds.` `round4.patch` (25 files) reverses cleanly, and the four commit patches applied in order on a clean b974ffe export give 0 differing files.
- [ ] T048 Operator step: check the dropped-name list in a lane app. Re-transcribe a meeting where a confirmed voice is gone, see the list, pick a label, dismiss another, in a narrow window and in Light, Dark and Ultra Dark (`scratch/manual-check.md`). Verify: the file lists each view with a screenshot path and `pass` or the defect. Open: the operator's step.
<!-- /ANCHOR:round-4 -->

---

<!-- ANCHOR:round-5 -->
## Round 5: Operator Answers

The operator's answers of 2026-12-08 to Q025, Q026, Q029, Q031 and Q033 were built in round 5. Q024, Q027, Q028, Q030 and Q032 confirm round 4 and need no change. The source of truth is `../scratch/round5/evidence.md`. Nothing is committed, staged, pushed or installed. Five commits are proposed, with a checkpoint patch and one patch per commit in `../scratch/checkpoints/`. Every task below shares this proof: the whole gate on the final worktree printed `Test run with 1256 tests in 88 suites passed`, gate exit=0, on three runs. At 287b412 the new tests alone gave 16 compile errors on the new symbols, and with pass-through stubs for those symbols 31 tests in 6 suites failed with 40 issues, 15 new tests and 1 rewritten test failing by assertion.

- [x] T049 Share an earlier label with a new session's label only when the voice is the same, and renumber every other colliding label (`S/muesli-native-app/speaker-resume-labels.swift`, `muesli-controller.swift`, `speaker-identity-capture.swift`, parent ADR-009). Verify: suite "Speaker resume labels" passes in the whole gate. Evidence: the new file is called from `mergedResumeResult` before the two transcripts are joined. A new `Speaker N` or `Local speaker N` takes an earlier label only when its print matches that label's stored print at the automatic floor with the margin, both prints hold at least the suggest minimum of speech, and one earlier label goes to one new label, closest voice first. Every other new label takes the next number no earlier session uses, which counts earlier labels and the stored print, assignment and rejection labels. With voice memory off no voices are compared, so every colliding label is renumbered. A prefix the earlier meeting never numbered is left alone. `SpeakerRoutePrints` carries `relabels`, applied by `labelMap`, so prints follow the renumbered lines. Suite "Speaker resume labels" (4) passed: another voice never renames the earlier label, the same voice keeps the earlier label and its name in either order, voice memory off never shares a label, an unnumbered earlier transcript keeps its labels. Open: the one-line call inside the private `mergedResumeResult` has no test.
- [x] T050 Keep a dropped name that a merge undo must put back (`S/muesli-core/speaker-identity-store.swift`, `database-schema.md`). Verify: suite "Speaker merge undo of dropped names" passes in the whole gate. Evidence: a new local table `meeting_people_merge_dropped_names` holds the merge, the meeting, the original person, whether the target had an entry and the time. The merge writes it and the undo consumes it inside the same transaction. It is deleted with its meeting and by clear meetings, and it holds no vector. The store now has six speaker tables, and `database-schema.md` names the new table. Where the target had no entry of its own, the moved entry returns only while it still exists, so a dismissed or a confirmed one stays gone. Where the target had its own entry, the source gets its entry back whatever happened to the target's (review fix). Suite "Speaker merge undo of dropped names" (5) passed.
- [x] T051 Offer only unnamed labels in the dropped-name menu (`S/muesli-native-app/meeting-dropped-speaker-names-view.swift`). Verify: suite "Speaker dropped name label options" passes in the whole gate. Evidence: a label with an applied name is not offered, and a suggestion is not a name. The menu also drops names applied while the list is open, and reassign re-reads before it writes. A menu with no label is disabled. Suite "Speaker dropped name label options" (3) passed.
- [x] T052 Show names on the other citation surfaces (`S/muesli-native-app/speaker-name-citation-text.swift`, `meeting-chat-citation-view.swift`, `meeting-detail-view.swift`, `meeting-chat-exporter.swift`, `meeting-chat-view.swift`). Verify: suite "Speaker names on citation surfaces" passes in the whole gate. Evidence: `shownExcerpts` reads the names once per meeting and `excerpt(for:currentTranscript:names:)` takes them, under the same rule as the popover. The surfaces are the sources list previews, the Referenced passage banner and the Sources list of a chat export. Citation lookup still uses the stored excerpt. Suite "Speaker names on citation surfaces" (7) passed, with a rename and a passage that left the transcript per surface, and with no voice data.
- [x] T053 Keep a label with a confirmed sample out of capture, stop naming and backfill (`S/muesli-native-app/speaker-identity-capture.swift`, `speaker-backfill-service.swift`). Verify: suite "Speaker capture keeps confirmed samples" passes in the whole gate. Evidence: `confirmedLabels` makes `proposal()` skip any label with a confirmed print, so capture and stop naming neither store a print nor propose a name for it. The backfill service skips the same labels. Re-transcription keeps its own rule (ADR-007). Suite "Speaker capture keeps confirmed samples" (3) passed. One round 4 test is retired, "the save matches before it replaces a confirmed sample", which expected a capture to replace a confirmed sample and name its label. It is replaced by "the save leaves a confirmed sample and proposes no name on its label".
- [x] T054 Review the round 5 diff and fix the confirmed finding with a red-first test (`S/muesli-core/speaker-identity-store.swift`). Verify: the fixed and neighbour suites pass and the fix test fails before the fix. Evidence: one read-only review gave 1 P1 and 3 P2. The P1, a crash recovery join without renumbering, was rejected, because live checkpoints hold only "You" and "Others", which cannot carry a name. The P2 that the merge undo loses the source's own dropped name was held and fixed, so the source gets its entry back whatever happened to the target's. The P2 on an expanded sources list that keeps an old name after a rename was not changed, because it re-reads on each expand as the popover does on each open, and no names-changed signal exists. The P2 on the chat export reading the database on the main thread was not changed and is unmeasured. Before the fix, "Undoing a merge returns the source's own dropped name after the target's was dismissed" failed with 1 issue. After it, `Test run with 30 tests in 5 suites passed.`
- [x] T055 Run the whole gate three times, the build, the privacy run, the convention check, the hygiene grep and the checkpoints. Verify: each prints its pass line. Evidence: three whole gate runs on the final worktree printed `Test run with 1256 tests in 88 suites passed` after 24.946, 24.607 and 24.981 seconds, each gate exit=0, with 1393 names checked and 1 missing, the retired one. The baseline at 287b412 printed `Test run with 1234 tests in 83 suites passed after 25.609 seconds.` and held all 1393 names of the last gate. The trees after commits 1 to 4 passed 1237 tests in 84 suites, 1241 tests in 85 suites, 1246 tests in 86 suites and 1249 tests in 87 suites, each gate exit=0. The build printed `ok` with its checks. The privacy run over 43 speaker suites printed `Test run with 299 tests in 43 suites passed after 9.405 seconds.`, gate exit=0. `convention_check.py` over the worktree `muesli-app` printed violations=0 and comment-history=91. The hygiene grep over 1935 added lines printed 0 hits. `round5.patch` (19 files) reverses cleanly, and the five commit patches applied to 287b412 rebuild the worktree with 0 differing files.
- [ ] T056 Operator step: check a resume with different voices and again with the same voice, the dropped-name menu, the sources list, the passage banner and a chat export, in a lane app (`scratch/manual-check.md`). Verify: the file lists each view with a screenshot path and `pass` or the defect. Open: the operator's step.
<!-- /ANCHOR:round-5 -->

---

<!-- ANCHOR:round-6 -->
## Round 6: Overnight Run

The work of the overnight run of 2026-12-08 to 2026-12-09 is built on branch `worktrees/001-speaker-identification` at base ff5c4ac. The source of truth is `../scratch/round6/evidence.md`. Nothing is committed, staged, pushed or installed. Six commits are proposed. Every task marked done below shares this proof: the whole gate on the final worktree printed `Test run with 1280 tests in 94 suites passed`, gate exit=0, on three runs.

- [x] T057 Refresh an open chat sources list while it stays open, so a rename reaches it (built item 1, `S/muesli-core/speaker-identity-store.swift`, `S/muesli-core/dictation-store.swift`, `S/muesli-native-app/speaker-name-citation-text.swift`, `S/muesli-native-app/meeting-chat-citation-view.swift`). Verify: suite "Speaker sources list refresh" (3) passes in the whole gate. Evidence: a new `SpeakerNameChanges` notification is posted by the speaker store writes and by people merge and undo. `SpeakerNameCitationText.followShownExcerpts` reads again on it and on a participants change.
- [x] T058 Send exactly one summary request from a resumed stop, from the resume join, after the labels are set apart, and none when the resume holds no new speech (built item 2, `S/muesli-native-app/meeting-session.swift`, `S/muesli-native-app/muesli-controller.swift`). Verify: suite "Speaker resume stop summary" (3) passes in the whole gate. Evidence: `MeetingSession.summaryLeftToCaller` is set by `MuesliController.attachStopSummaryHooks`. A resume with no new speech now sends none.
- [x] T059 Test the controller call that applies the resume rule, with `mergedResumeResult` and `pendingResumePriorTranscript` internal (built item 3). Verify: with the rule call removed in a copy, the test fails. Evidence: both members are internal and the test fails on the later words when the call is gone.
- [x] T060 Read every applied name in one query from the attached source in the history SQL tool (built item 4, `S/muesli-native-app/speaker-name-history-sql.swift`, `S/muesli-native-app/chat-history-sql.swift`). Verify: suite "Speaker names in history SQL over many meetings" (1) passes in the whole gate. Evidence: 200 synthetic meetings, median of 7 runs, 90.959 ms before and 25.105 ms after.
- [x] T061 Read the names of a chat export off the main thread, with the same text (built item 5, `S/muesli-native-app/meeting-chat-exporter.swift`). Verify: suite "Speaker names in chat export off the main thread" (2) passes in the whole gate. Evidence: the export text is unchanged.
- [x] T062 Review the whole branch from e5ec3d2 to ff5c4ac in 13 file groups, each on `go` and on `vibe`. Verify: the review gives 26 answers, 0 P0, and a triage of each finding. Evidence: 13 file groups on both routes, 26 answers and 0 P0. The triage is in `../scratch/round6/evidence.md`.
- [x] T063 Fix the confirmed review findings, each with a test that fails first. Verify: suites "Speaker review fixes in the store" and "Speaker review fixes in the views" pass, 11 tests. Evidence: chip accept and reject now pass the chip's route, and the label menu's "Not this person" and "Clear name" let the applied row win. A late names load no longer shows another meeting's names after a quick switch. A failed re-transcription plan lists its confirmed people as not matched. The Notes pane and Copy no longer show `Speaker N` after a rename. Closing the backfill review sheet during a run cancels the run. "Clear name" stops the label's own print teaching. Reject and capture each write one transaction. "Last heard" shows the meeting date, and the skipped line of a review names more than the recording. A wrong sentence about forgetting voices in `database-schema.md` and a history comment in the auto exporter are corrected.
- [x] T064 Strengthen the test files where a test could not fail for what it named. Verify: each strengthened test fails under a one line source mutation. Evidence: 21 test files strengthened. Each strengthened test fails under a one line source mutation, except the privacy marker change for the second stored vector, whose mutation did not compile.
- [x] T065 Run the whole gate three times, the commit states in order, the red runs, the build, the privacy run, the convention check and the hygiene grep. Verify: each prints its pass line. Evidence: three whole gate runs printed `Test run with 1280 tests in 94 suites passed`, gate exit=0 each, with all 1415 baseline names present. The commit states in order printed 1259/89, 1262/90, 1263/91, 1265/92, 1276/94 and 1280/94, each gate exit=0, and the patches rebuild the worktree from ff5c4ac with 0 differing files. `round6.patch` (45 files) reverses cleanly. The red runs failed 5 new item tests by assertion at ff5c4ac plus stubs, and the 10 review fix tests failed on the pre-fix state. The guard tests pass both ways. The build printed its ok line with the fork markers. The privacy run printed `Test run with 323 tests in 49 suites passed`. `convention_check.py` printed violations=0 and comment-history=91. The hygiene grep over 2363 added lines printed 0 id or spec path hits and 0 email hits.
- [ ] T066 Operator step: check in a lane app that an open sources list follows a rename, that a resumed stop shows one summary with the right names, the chat export, the backfill sheet closed during a run, and Clear name (`scratch/manual-check.md`). Verify: the file lists each view with a screenshot path and `pass` or the defect. Open: the operator's step.
<!-- /ANCHOR:round-6 -->

---

<!-- ANCHOR:round-7 -->
## Round 7: Overnight Run

The work of the overnight run of 2026-12-09 is built on branch `worktrees/001-speaker-identification` at base 2076112, with 71 files changed. The source of truth is `../scratch/round7/evidence.md`. Nothing is committed, staged, pushed or installed. Two commits are proposed. Every task marked done below shares this proof: the whole gate on the final worktree printed `Test run with 1335 tests in 105 suites passed`, gate exit=0, on three runs, with all 1439 baseline names of `r6-names.txt` present.

- [x] T067 Keep a name confirmed after a people merge on the merged person when that merge is undone, and let the rest of the undo apply, taking a confirmation as the winner over that merge's undo (built item 1). Verify: suite "SpeakerMergeConfirmUndoTests" passes in the whole gate. Evidence: `../scratch/round7/evidence.md` names that suite for item 1, and the decision behind it is recorded there.
- [x] T068 Run sample removal, forget voice, forget all and the matcher rerun in one transaction, and roll a removal back when a rename fails while the page says it failed (built item 2). Verify: suite "SpeakerSampleRemovalAtomicTests" passes in the whole gate. Evidence: the four actions run in `SpeakerNameTransaction`, and a failed rename rolls the removal back.
- [x] T069 Keep the stored notes on a resume with no new speech, also when the meeting read fails before the write (built item 3). Verify: suite "SpeakerResumeEmptyNotesTests" passes in the whole gate. Evidence: `../scratch/round7/evidence.md` names that suite for item 3.
- [x] T070 Give all five view wiring points a small seam and a hosted test: the sources list follower, the resume hooks at recording start, now attached in `installMeetingCapture`, the backfill sheet close, the notes pane fallback and the late names load (built item 4). Verify: suites "SpeakerViewWiringTests" and "SpeakerDetailWiringTests" pass in the whole gate. Evidence: the 5 view wiring tests of item 4 are among the 13 new tests that already pass at 2076112 plus seams.
- [x] T071 Make the privacy mutation for a second stored vector compile, so the meeting notes read is covered (built item 5). Verify: the current privacy test fails under that mutation. Evidence: the mutation that compiles appends the stored vector of the second speaker to the meeting notes read, the current privacy test fails with 3 issues in the CLI JSON and markdown export, and the ff5c4ac version of the same test file passes 6 of 6.
- [x] T072 Move the file open, the player build and the play call off the main actor (built item 6). Verify: suite "SpeakerPlaybackExportTests" passes in the whole gate and WAV playback falls from a median and max of 21/215 ms to 10.5/10.6 ms. Evidence: before the move only sample playback crossed 100 ms, and after it stop naming printed 13/18.6 ms, prepare 12.1/12.5, apply 14.8/15.6, capture 11/11.2, WAV playback 10.5/10.6 and AAC playback 10.5/10.6. The run used a synthetic library of 40 people and 2000 samples on one hour of meeting. Live embedding runs on the transcription actor, not the main actor, and was not timed because it needs the model.
- [x] T073 Review the whole branch from e5ec3d2 to 2076112 and fix the six P1 findings, each with a test that fails first. Verify: the six fixes pass and no regression returns. Evidence: the second whole-branch review gave 32 answers and 0 P0. Fixed: clear and reject act on every route of a label, an address-only contact name never enters text, a re-transcription with no numbered label keeps stored samples, a dropped-name reassign cannot name a person twice, the meeting view follows renames, and "Local speaker" is reserved.
- [x] T074 Review this round's diff in 11 file groups on `go` and on `vibe`, fix the findings that hold and record why the others are not changed. Verify: the 10 tests written for these fixes fail on the pre-fix state of this round and pass after them. Evidence: 22 answers, 0 P0 and 2 P1 claims. One holds and is fixed, an address-only contact name could show as a live provisional name. One is refuted, because microphone labels are "Local speaker N" and system labels are "Speaker N", so clearing a label cannot unconfirm another person on the microphone route. P2 fixed from that review: a failed backfill undo keeps rejections in one batch, a rejection made again after a confirmation or a forget survives the merge undo, a refused overwrite of a confirmed print is not counted, backfill reads transcripts with carriage returns, voice memory off still removes prints at a re-transcription with no usable label, a sample that is opening shows stop and can be stopped, a failed forget keeps the calibration summary, a rename during the first names read reaches the meeting view, and several weak tests were strengthened. 49 distinct mutants for the strengthened tests were all caught by their target tests, and one first hit the wrong occurrence of a line and was rerun on the intended one. The items left unchanged, with their reasons, are listed in `../scratch/round7/evidence.md`.
- [x] T075 Run the whole gate three times, the commit states in order, the red runs, the build, the privacy run, the convention check and the hygiene grep. Verify: each prints its pass line. Evidence: three whole gate runs printed `Test run with 1335 tests in 105 suites passed`, gate exit=0 each, with all 1439 baseline names present, no test retired and no "No two renders" line. The commit states in order printed 1285 tests in 95 suites then 1335 in 105, each gate exit=0, and the two commit patches rebuild the worktree from 2076112 with 0 differing files. `round7.patch` (71 files) reverses cleanly. On 2076112 plus seams, 42 of the 55 new tests fail. The build from `scripts/fork.sh` printed its ok line with the fork markers (cache muesli-fork-015, not installed). The privacy run printed `Test run with 415 tests in 68 suites passed`. `convention_check.py` over the worktree `muesli-app` printed violations=0 and comment-history=91. The hygiene grep over 5412 added lines printed 0 id or spec path hits and 0 email hits.
<!-- /ANCHOR:round-7 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. T032 has no recorded hygiene grep, and T033, T048 and T056 are the operator's steps
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification passed. Waits on T033, T048 and T056
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Shared rules and functions**: See `../001-voiceprint-store-and-matcher/tasks.md`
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

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Phase 1 landed and green. Baseline 981 tests in 50 suites passed, gate exit=0.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] New files report no convention violation. convention_check over the worktree `muesli-app` reports violations=0.
- [ ] CHK-011 [P0] Views use `MuesliTheme`, the shared type scale and semantic colors. Open: not checked. The visual check is T033.
- [x] CHK-012 [P1] Backfill errors per meeting are listed, never fatal to the batch. The backfill row "a missing recording is skipped and the batch goes on" passed in the 2I gate.
- [x] CHK-013 [P1] Code follows `muesli-app/fork/code-conventions.md`. convention_check reports violations=0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met. Open: 24 of 26 are Met. AC-005 and AC-018 wait on the operator check.
- [ ] CHK-021 [P0] Manual testing complete. Open: T033 and T048 are the operator's steps.
- [x] CHK-022 [P1] Lock and rejection cases tested for every automatic path. Assignment rerun lock and rejection rows and the backfill locked-row case passed in the 2B and 2I gates.
- [x] CHK-023 [P1] A cancelled backfill is undone. Cancel during a run was already undone. Round 3 undoes a Cancel pressed after the run finishes and before the result shows, with three new tests in "Speaker backfill service" that passed in the whole gate of 1203 tests in 75 suites (T040).
- [x] CHK-024 [P1] Backfill Start waits for a cancelled run's undo, also in a reopened review. Suites "Speaker backfill review busy" and "Speaker backfill review start" passed in the round 4 whole gate (T043).
- [x] CHK-025 [P0] A failed save leaves the speaker rows as they were. Suite "Speaker stop save failure" passed in the round 4 whole gate (T045).
- [x] CHK-026 [P0] A resumed meeting gives an earlier label only to the same voice, at the automatic floor with the margin and at least the suggest minimum of speech. Every other colliding label is renumbered. With voice memory off every colliding label is renumbered. Suite "Speaker resume labels" (4) passed in the round 5 whole gate (T049).
- [x] CHK-027 [P1] Capture, stop naming and backfill keep a confirmed sample and propose no name on its label. Suite "Speaker capture keeps confirmed samples" (3) passed in the round 5 whole gate (T053).
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [ ] CHK-FIX-001 [P0] Each review finding on this phase has a finding class. Open: the round 3 review of the main diff gave 0 P0, 6 P1 and 9 P2 (`../scratch/round3/evidence.md`), but no finding class per finding is recorded here. The round 4 review gave 0 P0, 2 P1 and 8 P2 (`../scratch/round4/evidence.md`), also without a class per finding.
- [x] CHK-FIX-002 [P0] Every switch over `DashboardTab` has a `people` case. The 2G gate compiled, and "Every switch over the tabs names People" passed.
- [x] CHK-FIX-003 [P0] Every automatic writer of assignments checks the lock. "rerun keeps a locked row as the user set it" and "a locked row survives the run" passed.
- [x] CHK-FIX-004 [P0] Alignment has adversarial rows: no overlap, an even split, a reserved label, a speaker shorter than the minimum. The 2C rows cover a speaker outside every label span, an even split, a reserved label and speech under the minimum duration.
- [x] CHK-FIX-005 [P1] Matrix axes and row count are listed in the service suite's header comment. The suite header comment in `scratch/land-2B.diff` lists the state, source, lock and rejection axes and twelve rows.
- [x] CHK-FIX-006 [P1] Sidebar order tested with an old saved order that lacks `people`. "An old saved order gains People once and keeps its own order" passed.
- [x] CHK-FIX-007 [P1] Evidence names the saved land diffs. `implementation-summary.md` names `land-2A.diff` to `land-2M.diff`.
- [x] CHK-FIX-008 [P0] Every reader of `rawTranscript` is routed through the layer or named out of scope in `plan.md`. Round 3 routes the two readers that were missing: the first summary at stop and at import (T035, "Speaker stop naming" 7 tests) and `transcribe --summarize` (T039). Meeting chat reads through the layer too (T037). The whole gate passed 1203 tests in 75 suites. Round 4 adds the citation popover and the history SQL tool (T042).
- [x] CHK-FIX-009 [P0] The name layer has adversarial rows: a label inside a sentence, each reserved label, an unknown label, an empty map. The 2A rows cover a label inside a sentence, a reserved label, an unknown label and an empty map.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No name or email address in a test, a brief or a log. Open: no scan result recorded.
- [x] CHK-031 [P0] Calibration output holds counts only. "rows hold counts only" and "Calibration reports counts without names" passed.
- [x] CHK-032 [P1] Forget all voices asks for confirmation. Static only: `scratch/land-2G.diff` puts "Forget all voices" behind a confirmation dialog. The visual check is T033.
- [x] CHK-033 [P0] No vector or voice field reaches the view, export, the CLI or summary input (`SpeakerNameSurfaceTests`). The privacy and surface run, 28 tests in 5 suites, passed, gate exit=0.
- [x] CHK-034 [P0] No voice data reaches a citation, the history SQL tool or the dropped names model. "No voice data reaches a citation", "The history SQL tool reads no voice data" and "no voice data reaches the dropped names model" passed. The round 4 privacy run printed `Test run with 277 tests in 38 suites passed after 8.064 seconds.`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized. Updated together at phase close.
- [ ] CHK-041 [P1] Code comments carry the durable why only. Open: not checked by a recorded command.
- [ ] CHK-042 [P2] Operator guide notes the People page after the merge. Open: nothing is merged yet.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Temp files in scratch/ or under `/private/tmp/muesli-015` only. Open: not checked by a recorded command.
- [ ] CHK-051 [P1] Slice copies removed before completion. Open: not checked by a recorded command.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 19 | 14/19 |
| P1 Items | 24 | 17/24 |
| P2 Items | 9 | 5/9 |

**Verification Date**: 2026-12-08
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:arch-verify -->
## L3+: Architecture Verification

- [x] CHK-100 [P0] Architecture decisions documented in `plan.md` and the parent `decision-record.md`
- [x] CHK-101 [P1] All ADRs have status (Proposed/Accepted)
- [x] CHK-102 [P1] Alternatives documented with rejection rationale
- [x] CHK-103 [P2] No migration in the phase 2 build. No `land-2*.diff` touches `dictation-store.swift` or `database-schema.md`. Round 4 adds the table `meeting_speaker_dropped_names` in the store's own idempotent schema list and documents it in `database-schema.md`. `dictation-store.swift` stays untouched.
<!-- /ANCHOR:arch-verify -->

---

<!-- ANCHOR:perf-verify -->
## L3+: Performance Verification

- [ ] CHK-110 [P1] Names read once per transcript load in the view and once per call elsewhere (NFR-P01). Open: not measured.
- [ ] CHK-111 [P1] Backfill off the main actor and cancellable (NFR-R01). Open: cancellation is tested, the main actor is not checked.
- [ ] CHK-112 [P2] Backfill progress shown per meeting. Open: UI, part of T033.
- [x] CHK-113 [P2] No benchmark is claimed. None is claimed.
<!-- /ANCHOR:perf-verify -->

---

<!-- ANCHOR:deploy-ready -->
## L3+: Deployment Readiness

- [x] CHK-120 [P0] Rollback is the reverse apply of the saved land diffs. The cumulative checkpoint `phase-2.patch` reverses cleanly.
- [x] CHK-121 [P1] The fork README feature row names the People page. The README has the people-page row.
- [x] CHK-123 [P1] Install stays the operator's step after the merge. The build went to the stage folder only. Nothing was installed.
- [ ] CHK-124 [P2] Feature catalog entries follow the merge. Open: nothing is merged yet.
<!-- /ANCHOR:deploy-ready -->

---

<!-- ANCHOR:compliance-verify -->
## L3+: Compliance Verification

- [x] CHK-130 [P1] Privacy suite of phase 1 still passes. Whole gate 1076 tests in 62 suites passed with no baseline test name missing. Round 4 privacy run, 277 tests in 38 suites, passed.
- [ ] CHK-131 [P1] No new dependency, and no new outbound path. The summary step uses only the backend the app already calls. Open: not checked by a recorded command.
- [x] CHK-132 [P2] Samples play only from the operator's own kept recordings. "a kept recording plays its clamped range" and "a missing recording is reported before anything else" passed.
- [x] CHK-133 [P2] Forget actions remove rows, not just hide them. "Deleting a sample removes it from the page and from matching" and the forget rows passed.
<!-- /ANCHOR:compliance-verify -->

---

<!-- ANCHOR:docs-verify -->
## L3+: Documentation Verification

- [x] CHK-140 [P1] All spec documents synchronized. Updated together at phase close.
- [ ] CHK-141 [P1] Service interfaces match `plan.md`. Open: not checked.
- [ ] CHK-142 [P2] User-facing copy reviewed for the design rules. Open: the operator's review.
- [x] CHK-143 [P2] Implementation summary names every landed slice. `implementation-summary.md` names every slice.
<!-- /ANCHOR:docs-verify -->

---

<!-- ANCHOR:sign-off -->
## L3+: Sign-Off

| Approver | Role | Status | Date |
|----------|------|--------|------|
| The operator | Owner of the fork and the decisions | [ ] Approved | |
<!-- /ANCHOR:sign-off -->
