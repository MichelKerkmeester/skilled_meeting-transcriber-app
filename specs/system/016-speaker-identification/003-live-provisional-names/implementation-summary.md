---
title: "Implementation Summary"
description: "Phase 3 shows a provisional name on remote live lines. Each system chunk is embedded once, chunks are grouped into voices of the meeting and matched against known people, and the name sits beside the line, never in the record. It is landed in the build worktree, the whole gate and the build pass, and the live checks are the operator's."
trigger_phrases:
  - "live provisional names implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/003-live-provisional-names"
    last_updated_at: "2026-12-08T20:00:00Z"
    last_updated_by: "round-3-docs"
    recent_action: "Round 3 built, whole gate passed"
    next_safe_action: "Whole-build review, then the operator's live checks and the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/evidence.md"
      - "../scratch/checkpoints/phase-3.files"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-live-provisional-names"
      parent_session_id: null
    completion_pct: 90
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
| **Spec Folder** | 003-live-provisional-names |
| **Completed** | Built and landed 2026-12-08. Closure waits on the operator's live checks |
| **Level** | 3 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

A remote line in the live transcript can now show a likely name while the meeting runs. Each system chunk is embedded once. A grouper joins chunks into voices of the meeting, and the phase 1 matcher names a voice when it clears the floor and margin. The name shows beside the line with a `(provisional)` mark. It lives in memory only. Checkpoints and the saved transcript keep `Others`, and the pass at stop names the meeting. A chunk purity count is logged at stop. Nothing is committed, pushed or merged. The code sits in the build worktree only.

### Phase 3: live-provisional-names

Five landed diffs in two waves.

- **3A grouper.** Pure in-meeting voice grouping with a candidate hold and a cap of 32 voices.
- **3B purity.** A pure count of chunks that span two diarized speakers.
- **3C embed call.** `embedSpeakerAudio(at:)` on the coordinator, run on `vibe`.
- **3D naming and session.** The naming actor, the embed step in the chunk task, the purity log and the reset at stop.
- **3E display.** The controller route and the provisional name in the live feed view.

`TEST_FILTERS` gained 3 suites. The speaker-identification row in the fork README now covers live names.

### Files Changed

The `land-3*.diff` files in `scratch/` plus the registry. The parent `scratch/checkpoints/phase-3.files` lists 64 files cumulative from `e5ec3d2`, phases 1 and 2 included.

| File | Action | Purpose |
|------|--------|---------|
| `muesli-app/native/muesli-native/sources/muesli-core/live-speaker-grouper.swift` | Created | 3A grouper |
| `muesli-app/native/muesli-native/tests/muesli-tests/live-speaker-grouper-tests.swift` | Created | 3A tests |
| `muesli-app/native/muesli-native/sources/muesli-core/system-chunk-purity.swift` | Created | 3B purity count |
| `muesli-app/native/muesli-native/tests/muesli-tests/system-chunk-purity-tests.swift` | Created | 3B tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/transcription-runtime.swift` | Modified | 3C embed call, +14 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/live-speaker-naming.swift` | Created | 3D naming actor |
| `muesli-app/native/muesli-native/sources/muesli-native-app/meeting-session.swift` | Modified | 3D embed, callback, purity log and reset, +33 -2 |
| `muesli-app/native/muesli-native/tests/muesli-tests/live-speaker-naming-tests.swift` | Created | 3D tests |
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift` | Modified | 3E route to the live state, +23 |
| `muesli-app/native/muesli-native/sources/muesli-native-app/live-transcript-view.swift` | Modified | 3E provisional name and display map, +47 -1 |
| `scripts/fork.sh` | Modified | 3 suites added to `TEST_FILTERS` |
| `muesli-app/fork/README.md` | Modified | Live names in the speaker-identification row |

### Round 3

Round 3 built the operator's answer "Skip that chunk only" of 2026-12-08. `LiveEmbeddingFailureGate` in `live-speaker-naming.swift` skips the chunk of one failed embedding, stops live names for the meeting after three failures in a row, and resets the count on a success. The display map `LiveProvisionalSpeakerNames` now has its own suite. The source is `../scratch/round3/evidence.md`. Nothing is committed.

### Round 9

The round 9 review and fix loop of 2026-12-09 also read live names. It changed one comment and no behavior: the type comment of `LiveSpeakerGrouper` now says a full table gives a late voice no slot when every slot already holds a confirmed voice, which is what the code does. Live candidate chunks that are never named afterwards wait as D5 in `../scratch/round9/convergence.md`, because naming them later is a design change. Nothing is committed.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Each slice ran in its own copy and landed into the build worktree as a saved diff, `scratch/land-3A.diff` to `land-3E.diff`. Wave 1 ran 3A, 3B and 3C. Wave 2 ran 3D, then 3E. Both canaries answered OK. No real 429 was seen. Peak load was 4 `go` and 1 `vibe`, with no retries. The parent checkpoint `phase-3.patch` reverses cleanly.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Option C, the fork's own design with upstream as inspiration only | The operator chose it on 2026-12-08 |
| Live names on by default | The operator's answer "Auto and live on" of 2026-12-08 |
| Provisional names sit in a side map, never in the row | A row becomes a checkpoint and then the saved transcript |
| Only the live feed view changed | The floating panel and the meeting view render through it |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

All result lines come from `scratch/evidence.md`.

| Check | Result |
|-------|--------|
| Baseline gate, phase 2 landed | `Test run with 1076 tests in 62 suites passed`, `gate exit=0` |
| Canaries | `go` and `vibe` both answered OK, no real 429 |
| 3A grouper | 28 tests in 2 suites, `gate exit=0` |
| 3B purity | 22 tests in 2 suites, `gate exit=0` |
| 3C embed call | Transcriber and accumulator suites, 24 tests in 2 suites, `gate exit=0` |
| 3D naming and session | 189 tests in 15 suites, `gate exit=0` |
| 3E display, in the slice copy | 1266 tests in 70 suites, `gate exit=0` |
| Whole gate after phase 3 | `Test run with 1110 tests in 65 suites passed`, `gate exit=0`. No baseline test name missing |
| Build | `ok .../muesli-fork-015/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers` |
| Privacy run | 24 tests in 3 suites passed, `gate exit=0` |
| convention_check over the worktree `muesli-app` | `violations=0` |
| Checkpoint | `phase-3.patch` and `phase-3.files` (64 files) reverse cleanly |
| Round 3 live naming | Four new tests in "Live speaker naming" for `LiveEmbeddingFailureGate`, passed in the whole gate |
| Round 3 display map | A new suite of 6 tests for `LiveProvisionalSpeakerNames`, passed in the whole gate |
| Round 3 whole gate after review fixes | `Test run with 1203 tests in 75 suites passed`, `gate exit=0`. 1104 baseline names checked, 1 missing, the retired live naming test |
| Round 3 privacy run | `Test run with 246 tests in 30 suites passed`, `gate exit=0` |
| Round 3 convention_check over the worktree `muesli-app` | `violations=0` |
| Round 3 checkpoints | `round3-window-appearance.patch` (3 files) and `round3-main.patch` (34 files) each reverse cleanly. Both reversed give b229db1 with 0 differing files |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **The callback differs from the plan.** It takes segments and a name, keyed for display by timestamp and text, not segment ids.
2. **A failed embedding skips only its chunk since round 3.** Three in a row stop live names for the meeting, and a success resets the count. The old test that one failure stops live names is retired.
3. **The display map has tests since round 3.** A suite of 6 tests covers `LiveProvisionalSpeakerNames`. How the views look is still the operator's live check.
4. **The saved-transcript test is narrow.** It proves routing and a checkpoint round trip, not a full meeting save.
5. **The next chunk may wait.** Embedding holds the coordinator actor, so the next chunk may wait for one embedding. The cost is unmeasured.
6. **Purity counts embedded chunks only.** The log line is `[meeting] live speaker chunk purity: chunks=N mixed=M`.
7. **3A needed runner fixes.** The runner fixed the dimension binding on a rejected chunk and a compile error in three require calls.
8. **T016 is partly proven.** convention_check reports 0 violations. The hygiene grep result is not recorded.
9. **Thresholds are unmeasured.** The defaults are placeholders until calibration runs on the operator's own confirmed samples.

What is left: the whole-build review, then the operator's live checks on a real call: the provisional name in the meeting view and the floating panel, copy gives `Others`, the saved transcript and checkpoints hold `Others` or `Speaker N`, the purity line in the log, lag and battery on a long call, and no names with live names off. Then the commit go-ahead.
<!-- /ANCHOR:limitations -->

---
