---
title: "Tasks: Phase 34: recording-and-models"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "recording and models tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 34: recording-and-models

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[B]` | Blocked |

`C` is the clone `~/transcriber-recovery/034`, `W` the work folder `~/transcriber-recovery/034-work`, `S` is `transcriber-app/native/sources` and `T` is `transcriber-app/native/tests/transcriber-tests`. Every Swift run is `W/gate.sh [filter]`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Clone the repository to `C` and gate it in its own cache (`W/logs/gate-baseline.log`). Verify: `Test run with 1785 tests in 140 suites passed`, `gate exit=0`.
- [x] T002 Measure the AAC rates the encoder accepts at 16 kHz (`W/probe/aac2.swift`). Verify: mono tops out at 48000, stereo at 96000.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 S1 Channel-aware WAV header and repair (`S/native-app/wav-writer.swift`). Verify: the new suite fails before and passes after. Evidence: Done in `fc4985c`. Red: `error: extra argument 'channels' in call`. Green in the stage run and both gates. Mutants m1, m2, m4 caught.
- [x] T004 S2 Two-channel meeting writer (`S/native-app/meeting-recording-writer.swift`, `meeting-session.swift`). Verify: the interleave test fails before and passes after. Evidence: Done in `fc4985c`. Red as T003. Mutants m3, m6, m6b caught.
- [x] T005 S3 Explicit AAC bitrate (`meeting-recording-writer.swift`). Verify: the bitrate suite fails before and passes after. Evidence: Done in `fc4985c`. Mutants m12, m13, m14 caught.
- [x] T006 S4 WAV default and fork setting (`models.swift`, `meeting-recording-writer.swift`, `transcriber-app/fork/settings.json`). Verify: the absent-key test resolves to WAV and the stored-`m4a` test keeps M4A. Evidence: Done in `04b20ee`. Red: `Test run with 57 tests in 2 suites failed ... with 6 issues`. Mutants m5, m15 caught.
- [x] T007 S5 Mono replay chunks (`meeting-recording-transcriber.swift`). Verify: a two-channel source gives one-channel chunks with the selected channel's samples. Evidence: Done in `fc4985c`. Mutants m7, m8, m9, m10, m10b, m11 caught.
- [x] T008 S6 Per-channel full pass (`controller.swift` and a new helper). Verify: a fake two-channel run gives "You" and "Speaker" lines. Evidence: Done in `f2d295b`. Red: `error: extra argument 'routes' in call`. Mutants m16 to m21 caught; m18 survived once and a test for microphone diarization was added, after which it is caught.
- [x] T009 S7 Automatic pass and the edit guard (`controller.swift`, `models.swift`, settings definitions). Verify: the guard test keeps an edited transcript. Evidence: Done in `53e2907`. Red: `error: cannot find 'MeetingFullPassGuard' in scope`. Mutants m22 to m25 caught. The editor already greys its pencil during a pass, so the guard is a backstop (D15).
- [x] T010 S8 Models: smoke test on real weights, then backends or blockers. Verify: a printed transcript per model, or the recorded failure. Evidence: Granite Speech 4.1 and Voxtral Mini done in `18301d2`, `be0684f`, `29959bb`. Red: `type 'ManagedASRModelPlans' has no member 'graniteSpeech41'` and `type 'BackendOption' has no member 'graniteSpeech41'`. Mutants m26 to m31 caught. Canary-Qwen 2.5B blocked (D12).
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Docs and bookkeeping for every behavior change. Verify: `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`. Evidence: Done in `0beeab3`. `entries=267 anchors=810 violations=1` (the baseline `agent-terminal` finding only), `scenarios=267 entries=267 violations=0`, convention check `violations=0`.
- [x] T012 Gate twice and build. Verify: two `gate exit=0` runs with every baseline name present, and the build's `ok` line. Evidence: Gate 1: `Test run with 1853 tests in 151 suites passed after 44.169 seconds.` Gate 2: `... passed after 41.939 seconds.` Both `gate exit=0`, no baseline test name missing. Build: `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata`, exit 0.
- [x] T013 Write `scratch/034.files` and `scratch/034.patch`. Verify: `git apply --check` on the main tree exits 0. Evidence: `scratch/034.patch` (120 files, `git diff a46e415 HEAD`) and `scratch/034.files`. `git apply --check` on the main tree at `a46e415` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`, each with its evidence line
- [x] No `[B]` blocked tasks remaining. Canary-Qwen is recorded as blocked inside T010, which REQ-008 allows
- [x] Gate passes twice from the final state: `Test run with 1853 tests in 151 suites passed`, `gate exit=0`
- [x] `fork.sh build` prints its `ok` line and exits 0
- [x] Catalog, playbook and convention checkers pass
- [x] `scratch/034.patch` applies to the main tree with `git apply --check`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance**: See `acceptance-criteria.md`
- **Summary**: See `implementation-summary.md`
- **Decisions**: See `scratch/decisions.md`
- **Model evidence**: See `scratch/models-research.md`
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: REQ-001 to REQ-009 in `spec.md`.
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: stages S1 to S9 and the readers table in `plan.md`.
- [x] CHK-003 [P1] Dependencies identified and available. Evidence: `plan.md` section 7, with the shader library and Canary-Qwen marked red.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Code passes the repository convention check. Evidence: `convention_check.py transcriber-app` prints `violations=0`.
- [x] CHK-011 [P0] The package builds without errors. Evidence: both gates compile and pass, and `fork.sh build` exits 0.
- [x] CHK-012 [P1] Error handling implemented. Evidence: the AAC encode falls back to the preset export, the MLX backend throws `shaderLibraryMissing` before MLX loads, and the full pass throws `editedDuringPass` instead of overwriting.
- [x] CHK-013 [P1] Code follows project patterns. Evidence: the MLX backend is wired at every point the Qwen backend is, and new suites are registered in `fork.sh` `TEST_FILTERS` like every fork suite.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met. Evidence: every row of `acceptance-criteria.md` is `Met`.
- [x] CHK-021 [P0] Each stage's tests fail before the stage and pass after it. Evidence: `034-work/logs/red.txt` shows six red runs, and both final gates pass.
- [x] CHK-022 [P1] Edge cases tested. Evidence: mono files, odd byte counts in WAV repair, a stored `m4a`, an unknown format value, a failed system diarization and cancellation each have a test.
- [x] CHK-023 [P1] Tests catch real faults. Evidence: 32 mutants, all caught. m18 survived once and gained a test.
- [ ] CHK-024 [P2] In-app playbook runs MUE-057, MUE-089, MUE-265, MUE-266 and MUE-267. Deferred: they need an install, a real recording and, for the models, a shader library, and installing is the operator's call.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No hardcoded secrets. Evidence: the diff adds no key, token or credential.
- [x] CHK-031 [P0] Logs carry no transcript text. Evidence: the new MLX result log prints `.text.count`, and the log privacy test passes with the count raised to 8.
- [x] CHK-032 [P1] The real library was never read. Evidence: every test uses fixtures and temp folders, and no command opened `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized. Evidence: status, tasks and dependencies match the gated state.
- [x] CHK-041 [P1] Code comments state the durable why with no packet or task ids. Evidence: a scan of the added Swift comments found no id label, and the diff holds no em dash.
- [x] CHK-042 [P2] Catalog, playbook, history and fork bookkeeping updated. Evidence: commit `0beeab3`, `scenarios=267 entries=267 violations=0`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Packet temp files in scratch/ only. Evidence: the patch, file list, checkpoints, decisions and research sit in `scratch/`.
- [x] CHK-051 [P1] Task temp output removed. Evidence: the baseline worktree, the snapshot folders and the mutant cache `transcriber-fork-034m` were removed. The staged build cache and the model weights stay for the operator.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 2 | 1/2 |

**Verification Date**: 2026-12-11
<!-- /ANCHOR:summary -->
