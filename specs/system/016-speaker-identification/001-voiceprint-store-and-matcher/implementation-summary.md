---
title: "Implementation Summary"
description: "Phase 1 keeps one voice print per meeting speaker in local tables, matches it with a pure function and adds three settings switches. It is landed in the build worktree, the whole gate and the build pass, and one criterion still needs its own test."
trigger_phrases:
  - "voiceprint store and matcher implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/001-voiceprint-store-and-matcher"
    last_updated_at: "2026-12-08T20:00:00Z"
    last_updated_by: "round-3-docs"
    recent_action: "Round 3 built, whole gate passed"
    next_safe_action: "The operator confirms the re-transcription rule of parent ADR-007"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "../scratch/checkpoints/phase-1.files"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-001-voiceprint-store-and-matcher"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 3 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 001-voiceprint-store-and-matcher |
| **Completed** | Built and landed 2026-12-08. All 12 criteria Met. Not committed |
| **Level** | 3 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The fork now keeps one voice print per meeting speaker. The prints live in four local tables linked to the app's people. A pure matcher names or suggests a person, and the store gives phase 2 a label to display name map. Three switches in Settings control voice memory, automatic naming and live names. Nothing is committed, pushed or merged. The code sits in the build worktree only.

### Phase 1: voiceprint-store-and-matcher

Six slices landed in two waves.

- **1A matcher.** A pure matcher with a floor, a margin and one person per speaker per meeting.
- **1B store.** Four tables, the migration, the delete, clear, merge and undo calls, and `speakerDisplayNames(meetingID:)`.
- **1C accumulator.** One centroid per raw speaker id, fed from the diarization session.
- **1D settings.** Config fields with placeholder defaults and three toggles that refuse voice mutation.
- **1E capture.** The prints variants, the visible label map, the stop path and the calls after save and after import.
- **1F privacy.** Tests that no vector or voice field reaches sync, export, the CLI, the summary prompt or telemetry.

The orchestrator added 7 suites to `TEST_FILTERS`, the feature row `speaker-identification 0017`, its marker and its README row.

### Files Changed

The 25 files of the parent `scratch/checkpoints/phase-1.files`.

| File | Action | Purpose |
|------|--------|---------|
| `muesli-app/native/muesli-native/sources/muesli-core/speaker-voiceprint-matcher.swift` | Created | The matcher |
| `muesli-app/native/muesli-native/sources/muesli-core/speaker-identity-store.swift` | Created | The four tables and the store calls |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-print-accumulator.swift` | Created | One centroid per speaker |
| `muesli-app/native/muesli-native/sources/muesli-native-app/speaker-identity-capture.swift` | Created | Stores prints and assignments after a stop or an import |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-voiceprint-matcher-tests.swift` | Created | Matcher tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-identity-store-tests.swift` | Created | Store tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-print-accumulator-tests.swift` | Created | Accumulator tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-identity-settings-tests.swift` | Created | Settings tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-identity-capture-tests.swift` | Created | Capture tests |
| `muesli-app/native/muesli-native/tests/muesli-tests/speaker-identity-privacy-tests.swift` | Created | Privacy tests |
| `muesli-app/native/muesli-native/sources/muesli-core/dictation-store.swift` | Modified | Five store call sites |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-recording-transcriber.swift` | Modified | Feeds the accumulator |
| `muesli-app/native/muesli-native/sources/muesli-native-app/transcription-runtime.swift` | Modified | The prints variants |
| `muesli-app/native/muesli-native/sources/muesli-native-app/transcript-formatter.swift` | Modified | The label map is visible |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-session.swift` | Modified | Carries prints out of the stop path |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modified | Calls the capture after save |
| `muesli-app/native/muesli-native/sources/muesli-native-app/audio-file-import-controller.swift` | Modified | Calls the capture after import |
| `muesli-app/native/muesli-native/sources/muesli-native-app/models.swift` | Modified | Config fields |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Modified | Three toggles |
| `muesli-app/native/muesli-native/sources/muesli-native-app/settings-view.swift` | Modified | Toggle placement |
| `muesli-app/database-schema.md` | Modified | The four tables |
| `muesli-app/fork/README.md` | Modified | Feature row |
| `muesli-app/fork/features.tsv` | Modified | Feature `speaker-identification 0017` |
| `muesli-app/fork/markers.json` | Modified | Feature marker |
| `scripts/fork.sh` | Modified | 7 suites added to `TEST_FILTERS` |

### Round 3

Re-transcription now captures prints with route `mixed` and re-matches by voice, never by label (parent ADR-007, the operator's answer "Capture prints, re-match"). A pure remap in `speaker-retranscription-remap.swift` plans the rows and `speaker-retranscription-naming.swift` writes them. Automatic names are recomputed. A confirmed or locked name stays only where its voice is found again at the automatic floor with the margin. Else it becomes a suggestion or is dropped and counted. Rejections follow the rejected print. With voice memory off the meeting keeps no prints. Rows are planned again after the save and replaced in one transaction, and an empty or failed diarization keeps them. The source is `../scratch/round3/evidence.md`. Nothing is committed.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Each slice ran in its own copy and landed into the build worktree as a saved diff, `scratch/land-1A.diff` to `land-1F.diff`. Every gate and the build used the worktree's own cache `muesli-fork-015`. The canary on opencode-go answered OK, and no wave log holds a real 429. The background wave runner was killed at a turn end, so 1A tests, 1B store, 1C tests and 1D view were redispatched once. The 1B and 1D test briefs were missing and the orchestrator wrote them. There were no other retries. The parent checkpoint `phase-1.patch` reverse-applies cleanly.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Option C, the fork's own design with upstream as inspiration only | The operator chose it on 2026-12-08. No upstream code is copied |
| Switches default on, vectors local only, names through the read-time layer | The operator's answers of 2026-12-08 |
| The meeting-session hunk is 18 added lines, not about 12 | Prints must survive the resume override |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

All result lines come from `scratch/evidence.md`.

| Check | Result |
|-------|--------|
| Baseline gate, clean worktree | `Test run with 906 tests in 43 suites passed`, `gate exit=0` |
| 1A matcher | 18 tests passed, `gate exit=0` |
| 1B store, 1A overlaid | 31 tests in 2 suites, `gate exit=0` |
| 1C accumulator | 24 tests in 2 suites, `gate exit=0` |
| 1D settings | 94 tests in 4 suites, `gate exit=0` |
| Whole gate after wave 1 | 967 tests in 48 suites passed, `gate exit=0` |
| 1E capture | 81 tests in 5 suites, `gate exit=0` |
| 1F privacy, one assertion inverted | Failed, `gate exit=1`, 3 tests. Passed once restored |
| Whole gate after phase 1 | `Test run with 981 tests in 50 suites passed`, `gate exit=0`. No baseline test name missing |
| Build | `ok .../muesli-fork-015/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers` |
| Privacy suite alone | 6 tests in 1 suite passed |
| convention_check over the worktree `muesli-app` | `violations=0` |
| Checkpoint | `phase-1.patch` and `phase-1.files` (25 files) reverse-apply cleanly |
| Round 3 re-transcription suites | "Speaker retranscription remap" (11) and "Speaker retranscription naming" (8), passed in the whole gate |
| Round 3 whole gate after review fixes | `Test run with 1203 tests in 75 suites passed`, `gate exit=0`. 1104 baseline names checked, 1 missing, the retired live naming test |
| Round 3 privacy run | `Test run with 246 tests in 30 suites passed`, `gate exit=0` |
| Round 3 convention_check over the worktree `muesli-app` | `violations=0` |
| Round 3 checkpoints | `round3-window-appearance.patch` (3 files) and `round3-main.patch` (34 files) each reverse cleanly. Both reversed give b229db1 with 0 differing files |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Thresholds are unmeasured.** The defaults are placeholders until the measurement task runs on the operator's own confirmed samples. That is an operator step.
2. **Re-transcription stored no prints before round 3.** Round 3 captures them and re-matches by voice (parent ADR-007). P1-3, an older merge undo missing a re-transcribed meeting, is fixed in round 4 in phase 2 (T044). A confirmed name whose voice is not found again is dropped, and since round 4 the meeting view lists it (phase 2 T041).
3. **Multi-speaker microphone mapping has no test.**
4. **AC-008 is closed by fix-up 1G.** The import capture with route `mixed` landed during the phase 2 run. Its gate ran 10 capture tests and passed (`../002-people-page-and-assignment/scratch/evidence.md`).
<!-- /ANCHOR:limitations -->

---
