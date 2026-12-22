---
title: "Tasks: Phase 3: live-provisional-names"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "live provisional names tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 3: live-provisional-names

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

The rules and the bash block of `../001-voiceprint-store-and-matcher/tasks.md` apply unchanged, with `land_slice` writing its diff to this phase's `scratch/`. A task that starts with `Operator step` is the operator's.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Save the gate result of the landed phase 2 as this phase's baseline (`scratch/baseline.txt`). Verify: `gate "$(gate_list)"` prints `gate exit=0` and the result line is in the file. Done: the landed phase 2 gave 1076 tests in 62 suites, gate exit=0 (`scratch/evidence.md:3`). The result is kept in `evidence.md`, not in `baseline.txt`.
- [x] T002 Make the slice copies for wave 1 (`$SL/3A`, `$SL/3B`, `$SL/3C`). Verify: each `git -C "$SL/<slice>" log --oneline | wc -l` prints 1. Done: every wave 1 slice gate ran on its own copy (`scratch/evidence.md:5`). The one-commit log check is not recorded.
- [x] T003 Prove the pi route with a canary (`scratch/canary-wave1.jsonl`). Verify: the last assistant event holds `OK` and no `429`. Done: `go` and `vibe` both answered OK, no real 429, no retries (`scratch/evidence.md:4`). No `canary-wave1.jsonl` is kept.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 [P] Slice 3A: write the grouper and its tests, candidate hold and voice cap included (`S/transcriber-core/live-speaker-grouper.swift`, `T/live-speaker-grouper-tests.swift`). Verify: `gate LiveSpeakerGrouperTests "$SL/3A/transcriber-app" "$C/spm/3A"` prints `gate exit=0`. Done: 28 tests in 2 suites, gate exit=0. The runner fixed the dimension binding on a rejected chunk and a compile error in three require calls (`scratch/evidence.md:5`).
- [x] T005 [P] Slice 3B: write the purity counter and its tests (`S/transcriber-core/system-chunk-purity.swift`, `T/system-chunk-purity-tests.swift`). Verify: `gate SystemChunkPurityTests "$SL/3B/transcriber-app" "$C/spm/3B"` prints `gate exit=0`. Done: 22 tests in 2 suites, gate exit=0 (`scratch/evidence.md:5`).
- [x] T006 [P] Slice 3C: add `embedSpeakerAudio(at:)` to the coordinator (`S/native-app/transcription-runtime.swift`). Verify: the handback checks pass and `gate MeetingRecordingTranscriberTests "$SL/3C/transcriber-app" "$C/spm/3C"` prints `gate exit=0`. Done: ran on `vibe`, 24 tests in 2 suites, gate exit=0, transcription-runtime +14 (`scratch/evidence.md:5`).
- [x] T007 Land wave 1 and add its two suites (`scripts/fork.sh`). Verify: three `land_slice` runs print `landed`, `gate "$(gate_list)"` prints `gate exit=0`, then `slice_copy 3D` exits 0. Done: `land-3A.diff`, `land-3B.diff` and `land-3C.diff` are saved in `scratch/`. No separate whole gate after wave 1 is recorded. The whole gate after phase 3 passed (`scratch/evidence.md:7`).
- [x] T008 Slice 3D: write the naming actor and its tests, off, stop and saved-transcript cases included (`S/native-app/live-speaker-naming.swift`, `T/live-speaker-naming-tests.swift`). Verify: `gate LiveSpeakerNamingTests "$SL/3D/transcriber-app" "$C/spm/3D"` prints `gate exit=0`. Done: 3D gate 189 tests in 15 suites, gate exit=0 (`scratch/evidence.md:6`).
- [x] T009 Slice 3D: embed before the chunk file goes, emit names, log purity and reset at stop (`S/native-app/meeting-session.swift`). Verify: `gate "LiveSpeakerNamingTests|StreamingVadControllerTests|MeetingSessionDiagnosticsTests" "$SL/3D/transcriber-app" "$C/spm/3D"` prints `gate exit=0`. Done: meeting-session +33 -2 inside the same 3D gate (`scratch/evidence.md:6`).
- [x] T010 Land 3D and add its suite (`scripts/fork.sh`). Verify: `land_slice 3D` prints `landed`, `gate "$(gate_list)"` prints `gate exit=0`, then `slice_copy 3E` exits 0. Done: `land-3D.diff` is saved in `scratch/`. The whole gate after phase 3 passed (`scratch/evidence.md:7`).
- [x] T011 Slice 3E: route the callback to the live state (`S/native-app/controller.swift`). Verify: the handback checks pass. Done: transcriber-controller +23 (`scratch/evidence.md:6`).
- [x] T012 Slice 3E: render the provisional name in the three live views, one brief each (`S/native-app/live-transcript-view.swift`, `floating-meeting-transcript-panel.swift`, `meeting-detail-view.swift`). Verify: the handback checks pass for each, and `gate "$(gate_list)" "$SL/3E/transcriber-app" "$C/spm/3E"` prints `gate exit=0`. Done with a deviation: only live-transcript-view changed, +47 -1. The floating panel and the meeting view render through the shared live feed view, so they needed no change. The 3E gate ran 1266 tests in 70 suites in the slice copy, gate exit=0 (`scratch/evidence.md:6`).
- [x] T013 Land 3E, update the README feature row and the marker (`transcriber-app/fork/README.md`, `transcriber-app/fork/markers.json`). Verify: `land_slice 3E` prints `landed`. Done: `land-3E.diff` is saved in `scratch/` and the speaker-identification README row now covers live names (`scratch/evidence.md:11`). A `markers.json` change for this phase is not recorded.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T014 Run the whole gate in the worktree (`scratch/gate-final.txt`). Verify: `gate "$(gate_list)"` prints `gate exit=0` and no test name of T001's log is missing. Done: 1110 tests in 65 suites passed, gate exit=0, no baseline test name missing (`scratch/evidence.md:7`).
- [x] T015 Build the app from the worktree with its own cache (`scratch/build.txt`). Verify: `(cd "$WT" && TRANSCRIBER_FORK_CACHE="$C" bash scripts/fork.sh build)` ends with a line that starts with `ok`. Done: the build line starts with `ok` (`scratch/evidence.md:8`).
- [ ] T016 Run the convention and hygiene checks on this phase's diff (`scratch/hygiene.txt`). Verify: new files report no violation and the hygiene grep of phase 1's T029 prints 0. Partly proven: convention_check reports violations=0 (`scratch/evidence.md:10`). The hygiene grep result is not recorded.
- [ ] T017 Operator step: a test call in a lane app with live names on, then the saved transcript (`scratch/live-check.md`). Verify: the file says a provisional mark showed during the call, and that every speaker label in the saved transcript is `You`, `Others`, `Multiple speakers`, `Unknown speaker`, `Speaker N` or `Local speaker N`, recorded without names. Open, the operator's step (`scratch/evidence.md:14`).
- [ ] T018 Operator step: read the purity count line from the meeting log after that call (`scratch/purity.txt`). Verify: the file holds the line `chunks=<n> mixed=<m>`. Open, the operator's step (`scratch/evidence.md:14`).
- [x] T019 Update the phase docs and the parent map (`implementation-summary.md`, `../spec.md`). Verify: `validate.sh "$P" --strict --recursive` prints `RESULT: PASSED`. Done: the phase docs and the parent map are updated and the recursive validate passed.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:round-3 -->
## Round 3: Operator Answers

The operator's answers of 2026-12-08 were built in round 3. The source of truth is `../scratch/round3/evidence.md`. Nothing is committed. Both tasks share this proof: The whole gate after the review fixes printed `Test run with 1203 tests in 75 suites passed`, gate exit=0 (`../scratch/round3/evidence.md`).

- [x] T020 One failed live embedding skips only its chunk, three in a row stop live names for the meeting, and a success resets the count (`LiveEmbeddingFailureGate` in `S/native-app/live-speaker-naming.swift`). Verify: "Live speaker naming" passes with the new rows. Evidence: four new tests in "Live speaker naming" passed. The old test "one failed embedding turns live names off for the meeting" is retired because the operator's answer "Skip that chunk only" reverses it. It is the one baseline name missing from the whole gate (1104 baseline names checked, 1 missing).
- [x] T021 Test the display map `LiveProvisionalSpeakerNames`. Verify: its suite passes in the whole gate. Evidence: a new suite of 6 tests for `LiveProvisionalSpeakerNames` passed. The operator's live check of the views stays open (T017).
<!-- /ANCHOR:round-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. Open: T016 hygiene grep, T017 and T018 operator steps
- [x] No `[B]` blocked tasks remaining
- [ ] The operator's live check recorded. Pending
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
- [x] CHK-003 [P1] Phase 2 landed and green. Baseline 1076 tests in 62 suites, gate exit=0 (`scratch/evidence.md:3`)
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] New files report no convention violation. convention_check violations=0 (`scratch/evidence.md:10`)
- [ ] CHK-011 [P0] The chunk task never waits on naming before it emits the transcript. Open: the routing test shows the transcript goes out before the name, but embedding holds the coordinator actor, so the next chunk may wait (`scratch/evidence.md:13`)
- [x] CHK-012 [P1] A failed embedding skips only its chunk. Three in a row stop live names for the meeting, and a success resets the count. Four new tests in "Live speaker naming" passed in the round 3 whole gate (T020). The old rule, one failure stops live names, is retired by the operator's answer of 2026-12-08
- [x] CHK-013 [P1] Code follows `transcriber-app/fork/code-conventions.md`. convention_check violations=0 (`scratch/evidence.md:10`)
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met. Open: AC-002 waits on the operator's live check
- [ ] CHK-021 [P0] Operator's live check recorded. Open, the operator's step (`scratch/evidence.md:14`)
- [x] CHK-022 [P1] Off switch and stop reset tested. The switch case passed (`scratch/evidence.md:9`). The finish case is in `LiveSpeakerNamingTests`, which passed (`scratch/evidence.md:6`)
- [ ] CHK-023 [P1] Saved transcript holds no provisional name. Partly proven: "The saved transcript never changes" passed (`scratch/evidence.md:9`), but it proves routing and a checkpoint round trip, not a full meeting save (`scratch/evidence.md:13`)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [ ] CHK-FIX-001 [P0] Each review finding on this phase has a finding class. Open: no review has run on this phase. The whole-build review comes next
- [ ] CHK-FIX-002 [P0] Every writer of checkpoints is checked against the provisional map. Open: the test covers a checkpoint round trip, not every writer (`scratch/evidence.md:13`)
- [ ] CHK-FIX-003 [P0] Every live view that shows `Others` shows the provisional name. Partly proven: the two other views share the live feed view (`scratch/evidence.md:6`), and round 3 adds a suite of 6 tests for the display map `LiveProvisionalSpeakerNames` (T021). Open: the operator's live check of the views (T017)
- [x] CHK-FIX-004 [P0] Grouper has adversarial rows: zero vector, one voice only, 33 voices. Zero, empty and non-finite vectors, one voice of ten chunks and 33 voices against a cap of 32 in `land-3A.diff`. The suite passed (`scratch/evidence.md:5`)
- [x] CHK-FIX-005 [P1] Matrix axes listed in the naming suite's header comment. The header comment of `live-speaker-naming-tests.swift` lists the axes (`land-3D.diff`)
- [x] CHK-FIX-006 [P1] Naming tested with an empty people snapshot. "an empty people snapshot names nobody" is in `LiveSpeakerNamingTests`, which passed (`scratch/evidence.md:6`)
- [x] CHK-FIX-007 [P1] Evidence names the saved land diffs. `land-3A.diff` to `land-3E.diff` are saved in `scratch/` and named in `implementation-summary.md`
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Live vectors never written to disk. "No voice data reaches any surface" passed (`scratch/evidence.md:9`). The 3C and 3D hunks hold no write of a vector, by a read of the land diffs
- [x] CHK-031 [P0] The purity log line holds counts only. The line is `chunks=N mixed=M` (`scratch/evidence.md:13`), and "summary holds only the two counts" is in the 3B suite, which passed (`scratch/evidence.md:5`)
- [ ] CHK-032 [P1] No name in a test, brief or log. Open: the hygiene grep result is not recorded
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized. Updated together on 2026-12-08
- [ ] CHK-041 [P1] Code comments carry the durable why only. Open: no separate comment review is recorded
- [ ] CHK-042 [P2] Operator guide notes live names after the merge. Open: after the merge
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Temp files in scratch/ or under `/private/tmp/Skilled Transcriber-015` only. Open: not checked in the evidence
- [ ] CHK-051 [P1] Slice copies removed before completion. Open: not checked in the evidence
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 8/14 |
| P1 Items | 23 | 14/23 |
| P2 Items | 9 | 5/9 |

**Verification Date**: 2026-12-08
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:arch-verify -->
## L3+: Architecture Verification

- [x] CHK-100 [P0] Architecture decisions documented in `plan.md` and the parent `decision-record.md`
- [x] CHK-101 [P1] All ADRs have status (Proposed/Accepted)
- [x] CHK-102 [P1] Alternatives documented with rejection rationale
- [x] CHK-103 [P2] No migration in this phase. The land diffs touch no schema or migration
<!-- /ANCHOR:arch-verify -->

---

<!-- ANCHOR:perf-verify -->
## L3+: Performance Verification

- [ ] CHK-110 [P1] One embedding per chunk at most (NFR-P01). Open: the short-chunk and backlog skips are tested (`scratch/evidence.md:6`), but one embedding per chunk is not shown in the evidence
- [ ] CHK-111 [P1] Transcript chunks never delayed by naming (NFR-R01). Open: the next chunk may wait for one embedding, cost unmeasured (`scratch/evidence.md:13`)
- [ ] CHK-112 [P2] The operator measures battery and Neural Engine cost on a long call. Open, the operator's step (`scratch/evidence.md:14`)
- [x] CHK-113 [P2] No benchmark is claimed. The evidence says the cost is unmeasured (`scratch/evidence.md:13`)
<!-- /ANCHOR:perf-verify -->

---

<!-- ANCHOR:deploy-ready -->
## L3+: Deployment Readiness

- [x] CHK-120 [P0] Rollback: switch off, then reverse the saved land diffs. The cumulative checkpoint `phase-3.patch` reverses cleanly (`scratch/evidence.md:12`)
- [x] CHK-121 [P1] The fork README feature row names live names and their default. The speaker-identification row covers live names (`scratch/evidence.md:11`) and says live names start on
- [ ] CHK-123 [P1] Merge into `main` waits for the convention phases and the operator's go-ahead. Open: waits for the whole-build review and the operator's go-ahead
- [ ] CHK-124 [P2] Repin notes list this phase's hunks. Open: no repin note is recorded
<!-- /ANCHOR:deploy-ready -->

---

<!-- ANCHOR:compliance-verify -->
## L3+: Compliance Verification

- [x] CHK-130 [P1] Phase 1 privacy suite still passes. SpeakerIdentityPrivacyTests passed in the privacy run (`scratch/evidence.md:9`)
- [x] CHK-131 [P1] No new dependency. No package manifest is in `phase-3.files`
- [ ] CHK-132 [P2] Live names follow the operator's answer to Q5: on by default, with the off switch in Settings and on the People page. Open: the switch logic is tested (`scratch/evidence.md:9`), the default is the operator's live check
- [x] CHK-133 [P2] Live state dropped at stop. "finish drops the meeting names and stops further embedding" is in `LiveSpeakerNamingTests`, which passed (`scratch/evidence.md:6`)
<!-- /ANCHOR:compliance-verify -->

---

<!-- ANCHOR:docs-verify -->
## L3+: Documentation Verification

- [x] CHK-140 [P1] All spec documents synchronized. Updated together on 2026-12-08
- [ ] CHK-141 [P1] Interfaces match `plan.md`. Not met: the callback takes segments and a name, keyed by timestamp and text, not segment ids (`scratch/evidence.md:13`)
- [x] CHK-142 [P2] User-facing copy marks names as provisional. The live row shows `(provisional)` and a help text (`land-3E.diff`). The look is the operator's check
- [x] CHK-143 [P2] Implementation summary names every landed slice. Slices 3A to 3E are named in `implementation-summary.md`
<!-- /ANCHOR:docs-verify -->

---

<!-- ANCHOR:sign-off -->
## L3+: Sign-Off

| Approver | Role | Status | Date |
|----------|------|--------|------|
| The operator | Owner of the fork and the decisions | [ ] Approved | |
<!-- /ANCHOR:sign-off -->
