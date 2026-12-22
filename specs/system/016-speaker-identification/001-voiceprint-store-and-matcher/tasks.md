---
title: "Tasks: Phase 1: voiceprint-store-and-matcher"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "voiceprint store and matcher tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 1: voiceprint-store-and-matcher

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

Rules for the build, which phases 2 and 3 reuse:

- **Stage 2 only.** The operator answered Q1 to Q5 on 2026-12-08. No task here runs before a new brief starts the build.
- **Worker routes.** At most 4 slices run on the `go` route at once, pi with `opencode-go/deepseek-v4.1-flash` and `--thinking max`. The rest of a wave runs on `vibe`. On a `429`, `go` drops to 2 and the overflow moves to `vibe`. Never more than 4 on `go`.
- **Code only in slice copies, landed into the build worktree.** Never in the main tree. Nothing is committed, pushed or merged in this phase.
- **One file, one slice.** `plan.md` assigns every file. The orchestrator alone edits `scripts/fork.sh` and the three files in `transcriber-app/fork/`.
- **The worktree has its own cache.** Every `gate` and build uses `C` below, never `~/Library/Caches/transcriber-fork`, which the main tree's convention phases use.
- **A slice lands only after the six checks of `plan.md`.** Exit status alone is never the verdict.
- **Never run `fork.sh install`.** Never read `meeting-notes/`, `local-settings.json`, `config.json` or `~/Library/Application Support/Skilled Transcriber`. Tests use synthetic vectors and names such as `person-a`.
- **Stop instead of guessing.** A Verify that prints something else marks the task `[B]` with the output.

Run from the repository root with bash:

```bash
P="$PWD/specs/system/016-speaker-identification"   # absolute, because land_slice runs git -C "$WT"
WT="$PWD/.worktrees/001-speaker-identification"
S=transcriber-app/native/sources
T=transcriber-app/native/tests/transcriber-tests
C="$HOME/Library/Caches/transcriber-fork-015"
PH=001-voiceprint-store-and-matcher   # the phase folder being worked: 001, 002 or 003
SL=/private/tmp/Skilled Transcriber-015/slices

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-$WT/transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native" --scratch-path "${3:-$C/spm/test}" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' "$WT/scripts/fork.sh" | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

slice_copy() {
  rm -rf "$SL/$1" && mkdir -p "$SL/$1" &&
    rsync -a "$WT/transcriber-app" "$WT/scripts" "$SL/$1/" &&
    git -C "$SL/$1" init -q && git -C "$SL/$1" add -A -f &&
    git -C "$SL/$1" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm base
}

slice_files() {
  git -C "$SL/$1" add -A -f && git -C "$SL/$1" diff --cached --name-only HEAD
}

land_slice() {
  git -C "$SL/$1" add -A -f &&
    git -C "$SL/$1" diff --cached --binary --full-index HEAD > "$P/$PH/scratch/land-$1.diff" &&
    git -C "$WT" apply --check "$P/$PH/scratch/land-$1.diff" &&
    git -C "$WT" apply "$P/$PH/scratch/land-$1.diff" && echo "landed $1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Run the baseline gate on the clean worktree (`scratch/baseline.txt`). Verify: `git -C "$WT" status --porcelain | wc -l` prints 0 first, then `gate "$(gate_list)"` prints `Test run with <N> tests in <M> suites passed` and `gate exit=0`, and both lines are saved in the file. Evidence: 906 tests in 43 suites passed, gate exit=0, both lines in `scratch/baseline.txt`.
- [x] T002 Save the convention baseline of every upstream file this phase changes (`scratch/convention-baseline.txt`). Verify: the file holds one `violations=<n>` line per file listed in `plan.md` "Hunks in upstream files". Evidence: `scratch/convention-baseline.txt` holds one `violations=0` line for each of the 10 files.
- [x] T003 Make the six slice copies (`$SL/1A` to `$SL/1F`). Verify: `for s in 1A 1B 1C 1D 1E 1F; do git -C "$SL/$s" log --oneline | wc -l; done` prints 1 six times. Evidence: slices 1A to 1F were gated and landed from their copies. The log count was not recorded.
- [x] T004 Prove the `go` route with a canary (`scratch/canary-wave1.jsonl`), and the `vibe` route too when a wave sends a slice there. Verify: the last assistant event holds `OK` and the events hold no `429` and no `No API key`. Evidence: the canary on opencode-go answered OK. No wave log holds a real 429. The evidence names no vibe canary.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T005 [P] Slice 1A: write the matcher (`S/transcriber-core/speaker-voiceprint-matcher.swift`). Verify: the six handback checks of `plan.md` pass for `$SL/1A`. Evidence: 1A landed as `scratch/land-1A.diff` and its gate passed.
- [x] T006 [P] Slice 1A: write the matcher matrix tests (`T/speaker-voiceprint-matcher-tests.swift`). Verify: `gate SpeakerVoiceprintMatcherTests "$SL/1A/transcriber-app" "$C/spm/1A"` prints `gate exit=0` and the log names at least 12 tests. Evidence: SpeakerVoiceprintMatcherTests ran 18 tests and passed, gate exit=0.
- [x] T007 [P] Slice 1B: write the store extension and migration, `speakerDisplayNames(meetingID:)` included (`S/transcriber-core/speaker-identity-store.swift`). Verify: the handback checks pass for `$SL/1B`. Evidence: 1B landed as `scratch/land-1B.diff`. Its gate passed with 1A overlaid.
- [x] T008 [P] Slice 1B: add the five call sites (`S/transcriber-core/dictation-store.swift`). Verify: `git -C "$SL/1B" diff -U0 HEAD -- $S/transcriber-core/dictation-store.swift | grep '^+[^+]' | grep -c -E 'migrateSpeakerIdentity|deleteSpeakerRows|clearSpeakerRows|moveSpeakerRows|restoreSpeakerRows'` prints 5. Evidence: the dictation-store hunk of `scratch/land-1B.diff` adds 5 matching lines.
- [x] T009 [P] Slice 1B: document the four tables (`transcriber-app/database-schema.md`). Verify: `rg -c 'meeting_speaker_voiceprints|meeting_speaker_assignments|meeting_speaker_rejections|meeting_people_merge_speaker_rows' "$SL/1B/transcriber-app/database-schema.md"` prints at least 4. Evidence: the schema hunk of `scratch/land-1B.diff` names the four tables in 5 added lines.
- [x] T010 [P] Slice 1B: write the store tests, merge and undo and clear included, and a display-name case: an applied row resolves to the person's display name, a suggested row does not, a forgotten voice or an undone assignment drops out of the map (`T/speaker-identity-store-tests.swift`). Verify: `gate "SpeakerIdentityStoreTests|MeetingParticipantStoreTests" "$SL/1B/transcriber-app" "$C/spm/1B"` prints `gate exit=0`. Evidence: 31 tests in 2 suites passed, gate exit=0. The test brief was written by the orchestrator after a redispatch.
- [x] T011 [P] Slice 1C: write the accumulator (`S/native-app/speaker-print-accumulator.swift`). Verify: the handback checks pass for `$SL/1C`. Evidence: 1C landed as `scratch/land-1C.diff` and its gate passed.
- [x] T012 [P] Slice 1C: feed it from the session (`S/native-app/meeting-recording-transcriber.swift`). Verify: `gate "SpeakerPrintAccumulatorTests|MeetingRecordingTranscriberTests" "$SL/1C/transcriber-app" "$C/spm/1C"` prints `gate exit=0`. Evidence: 24 tests in 2 suites passed, gate exit=0.
- [x] T013 [P] Slice 1C: write the accumulator tests, the 10,000-segment memory case and the key-equality case included (`T/speaker-print-accumulator-tests.swift`). Verify: the log of T012 lists both test names. Evidence: `scratch/land-1C.diff` holds the ten thousand segments case and the key-equality case. The gate log was not kept.
- [x] T014 [P] Slice 1D: add the config fields (`S/native-app/models.swift`). Verify: the handback checks pass for `$SL/1D`. Evidence: 1D landed as `scratch/land-1D.diff` and its gate passed.
- [x] T015 [P] Slice 1D: add the three manual-only toggles (`S/native-app/settings-definitions.swift`, `S/native-app/settings-view.swift`, one brief each). Verify: `gate "SpeakerIdentitySettingsTests|ComputerUseSettingsTests|AppConfigTests" "$SL/1D/transcriber-app" "$C/spm/1D"` prints `gate exit=0`. Evidence: SpeakerIdentitySettingsTests with three settings neighbours ran 94 tests in 4 suites, gate exit=0.
- [x] T016 [P] Slice 1D: write the settings tests: old config decode to the placeholder values, the three switches on by default, voice mutation refused (`T/speaker-identity-settings-tests.swift`). Verify: the log of T015 lists `SpeakerIdentitySettingsTests`. Evidence: SpeakerIdentitySettingsTests is one of the 4 passing suites. The test brief was written by the orchestrator after a redispatch.
- [x] T017 Land wave 1 and add its four suites plus `MeetingParticipantStoreTests` to the gate list (`scripts/fork.sh`). Verify: `land_slice 1A`, `1B`, `1C`, `1D` each print `landed`, then `gate "$(gate_list)"` prints `gate exit=0`. Evidence: the whole gate after wave 1 ran 967 tests in 48 suites and passed, gate exit=0.
- [x] T018 Refresh the copies 1E and 1F from the landed worktree (`$SL/1E`, `$SL/1F`). Verify: `slice_copy 1E && slice_copy 1F` exits 0 and `rg -l SpeakerVoiceprintMatcher "$SL/1E/transcriber-app"` lists the matcher file. Evidence: 1E and 1F landed on top of wave 1 and the whole gate passed after them. The rg output was not recorded.
- [x] T019 [P] Slice 1E: add the prints variant and its passthrough (`S/native-app/transcription-runtime.swift`). Verify: the handback checks pass for that brief. Evidence: 1E landed as `scratch/land-1E.diff` and its gate passed.
- [x] T020 [P] Slice 1E: make the label map visible (`S/native-app/transcript-formatter.swift`). Verify: the diff of that file is one changed line. Evidence: the formatter hunk of `scratch/land-1E.diff` changes one line, it drops `private` on `speakerLabelMap`.
- [x] T021 [P] Slice 1E: write the capture (`S/native-app/speaker-identity-capture.swift`). Verify: the handback checks pass for that brief. Evidence: part of 1E, whose gate passed.
- [x] T022 [P] Slice 1E: carry prints out of the stop path (`S/native-app/meeting-session.swift`). Verify: the handback checks pass for that brief. Evidence: part of 1E, whose gate passed. The hunk is 18 added lines against about 12 planned, so prints survive the resume override.
- [x] T023 [P] Slice 1E: call the capture after save and after import (`S/native-app/controller.swift`, `S/native-app/audio-file-import-controller.swift`, one brief each). Verify: the handback checks pass for both. Evidence: part of 1E, whose gate passed. Re-transcription through `diarizeRecordedAudio` in the controller stores no prints.
- [x] T024 [P] Slice 1E: write the capture tests: labels match the formatted transcript, a default config stores prints and applies a name at or above the automatic floor, a score between the floors writes `suggested`, voice memory off stores nothing, a locked label is untouched, automatic naming off writes `suggested` even above the automatic floor (`T/speaker-identity-capture-tests.swift`). Verify: `gate "SpeakerIdentityCaptureTests|TranscriptFormatterTests|MeetingRecordingTranscriberTests" "$SL/1E/transcriber-app" "$C/spm/1E"` prints `gate exit=0`. Evidence: capture with formatter, transcriber, import and hook neighbours ran 81 tests in 5 suites, gate exit=0.
- [x] T025 [P] Slice 1F: write the privacy tests over the sync record, Markdown export, CLI JSON, the summary prompt and the insights telemetry payload: no vector bytes, no base64 of a vector and no voice field in any of them. Names are not asserted absent, because phase 2 resolves them on export, the CLI and summary input (`T/speaker-identity-privacy-tests.swift`). Verify: `gate SpeakerIdentityPrivacyTests "$SL/1F/transcriber-app" "$C/spm/1F"` prints `gate exit=0`, and the suite fails when one assertion is inverted. Evidence: 6 tests in 1 suite passed. With one assertion inverted it failed (gate exit=1, 3 tests), then passed restored.
- [x] T026 Land wave 2 and add its two suites to the gate list, the feature row and the marker (`scripts/fork.sh`, `transcriber-app/fork/features.tsv`, `transcriber-app/fork/markers.json`, `transcriber-app/fork/README.md`). Verify: `land_slice 1E` and `land_slice 1F` print `landed`, and `gate_list | tr '|' '\n' | grep -c -E '^Speaker'` prints 6. Evidence: TEST_FILTERS gained 7 suites, 6 named Speaker plus MeetingParticipantStoreTests. The feature row `speaker-identification 0017`, the marker and the README row are in place.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T027 Run the whole gate in the worktree (`scratch/gate-final.txt`). Verify: `gate "$(gate_list)"` prints `gate exit=0`, N and M exceed the baseline of T001 by this phase's tests, and no baseline test name is missing from the log. Evidence: 981 tests in 50 suites passed, gate exit=0, no baseline test name missing. Recorded in `scratch/evidence.md`, not in a separate `gate-final.txt`.
- [x] T028 Build the app from the worktree with its own cache (`scratch/build.txt`). Verify: `(cd "$WT" && TRANSCRIBER_FORK_CACHE="$C" bash scripts/fork.sh build)` ends with a line that starts with `ok`. Evidence: the build printed `ok .../transcriber-fork-015/stage/Skilled Transcriber.app` with its checks. Recorded in `scratch/evidence.md`.
- [x] T029 Run the convention and hygiene checks on the phase diff (`scratch/hygiene.txt`). Verify: new files report no violation, changed files are not above `scratch/convention-baseline.txt`, and `git -C "$WT" diff | grep '^+' | grep -c -E 'ADR-|REQ-|T0[0-9]{2}|specs/|@[a-z0-9-]+\.[a-z]'` prints 0. Evidence: convention_check over the worktree `transcriber-app` reports violations=0. The id grep over the added lines of the parent `scratch/checkpoints/phase-1.patch` prints 0.
- [x] T030 Update the phase docs and the parent map (`implementation-summary.md`, `../spec.md`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$P" --strict --recursive` prints `RESULT: PASSED`. Phase docs updated and the phase validates. The parent map in `../spec.md` now shows phase 1 built in the worktree, and the parent and all three phases print `RESULT: PASSED` on 2026-12-08.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:round-3 -->
## Round 3: Operator Answers

The operator's answers of 2026-12-08 were built in round 3. The source of truth is `../scratch/round3/evidence.md`. Nothing is committed.

- [x] T031 Capture prints on re-transcription and re-match by voice, never by label (`S/native-app/speaker-retranscription-remap.swift`, `S/native-app/speaker-retranscription-naming.swift`, parent ADR-007). Verify: the suites "Speaker retranscription remap" and "Speaker retranscription naming" pass in the whole gate. Evidence: re-transcription captures prints with route `mixed`. Automatic names are recomputed. A confirmed or locked name stays only on the label whose print matches that person at or above the automatic floor with the margin, else it becomes a suggestion, else it is dropped and counted. Suites "Speaker retranscription remap" (11) and "Speaker retranscription naming" (8). Review fixes P1-1 (re-plan after save), P1-4 (voice memory off keeps no prints), P1-5 (rejections follow a split voice) and P2-3 (empty prints keep rows) landed. The whole gate after the review fixes printed `Test run with 1203 tests in 75 suites passed`, gate exit=0 (`../scratch/round3/evidence.md`). Open: P1-3, a re-transcription gives prints new row ids, so an older merge undo misses that meeting.
<!-- /ANCHOR:round-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] The whole gate and the build pass in the worktree with its own cache. 981 tests in 50 suites, gate exit=0, build `ok`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Cross-phase decisions**: See `../decision-record.md`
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
- [x] CHK-003 [P1] Dependencies identified and available. The operator's answers were given 2026-12-08
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] New files report no convention violation, changed files stay at their baseline. convention_check violations=0
- [ ] CHK-011 [P0] The build shows no new warning in a new file
- [ ] CHK-012 [P1] Capture errors are logged without content and never fail a stop or import
- [ ] CHK-013 [P1] Code follows `transcriber-app/fork/code-conventions.md` and the persistence rules of `transcriber-app/AGENTS.md`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] All acceptance criteria met. All 12 rows Met, AC-008 by fix-up 1G (`../002-people-page-and-assignment/scratch/evidence.md`)
- [x] CHK-021 [P0] Whole gate and build pass in the worktree. 981 tests in 50 suites, build `ok`
- [ ] CHK-022 [P1] Matcher matrix covers every axis in `plan.md`
- [ ] CHK-023 [P1] Each new suite fails when one key assertion is inverted
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [ ] CHK-FIX-001 [P0] Each review finding on this phase has a finding class
- [ ] CHK-FIX-002 [P0] Every caller of `diarizeRecordedAudio` is listed and decided: prints or not
- [x] CHK-FIX-003 [P0] Every consumer of the meeting row (sync, export, CLI, prompt) is in the privacy suite. The suite covers sync, Markdown export, CLI JSON, summary prompt and insights payload
- [ ] CHK-FIX-004 [P0] The matcher has adversarial rows: zero vector, non-finite value, wrong dimension, other model key
- [ ] CHK-FIX-005 [P1] Matrix axes and row count are listed in the matcher suite's header comment
- [ ] CHK-FIX-006 [P1] Settings tests run with a config that lacks every new key
- [x] CHK-FIX-007 [P1] Evidence names the worktree diff saved per land, not a moving range. `scratch/land-1A.diff` to `land-1F.diff`
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No key, name or email address in a test, a brief or a log
- [ ] CHK-031 [P0] Vectors are validated: finite, non-zero, expected dimension
- [ ] CHK-032 [P1] The three toggles refuse voice mutation
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan and tasks synchronized
- [x] CHK-041 [P1] Code comments carry the durable why, no spec or task ids. The id grep over the phase patch prints 0
- [x] CHK-042 [P2] `database-schema.md` and the fork README updated
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Temp files in scratch/ or under `/private/tmp/Skilled Transcriber-015` only
- [ ] CHK-051 [P1] Slice copies and background processes removed before completion
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 14 | 8/14 |
| P1 Items | 23 | 9/23 |
| P2 Items | 9 | 3/9 |

**Verification Date**: 2026-12-08
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:arch-verify -->
## L3+: Architecture Verification

- [x] CHK-100 [P0] Architecture decisions documented in `plan.md`'s ARCHITECTURE DECISION RECORD section and the parent `decision-record.md`
- [x] CHK-101 [P1] All ADRs have status (Proposed/Accepted)
- [x] CHK-102 [P1] Alternatives documented with rejection rationale
- [ ] CHK-103 [P2] Migration path documented: the four tables are additive and created lazily
<!-- /ANCHOR:arch-verify -->

---

<!-- ANCHOR:perf-verify -->
## L3+: Performance Verification

- [ ] CHK-110 [P1] The accumulator holds one entry per speaker (NFR-P01)
- [ ] CHK-111 [P1] A capture failure leaves the stop and import paths unchanged (NFR-R01)
- [ ] CHK-112 [P2] Capture time per meeting logged once, no content
- [x] CHK-113 [P2] No benchmark is claimed
<!-- /ANCHOR:perf-verify -->

---

<!-- ANCHOR:deploy-ready -->
## L3+: Deployment Readiness

- [x] CHK-120 [P0] Rollback is the reverse apply of the saved land diffs, tried once on a copy. The parent checkpoint `phase-1.patch` reverse-applies cleanly
- [ ] CHK-121 [P1] The fork README names the four tables
- [x] CHK-123 [P1] Install stays the operator's step after the merge. Only `fork.sh build` ran
- [ ] CHK-124 [P2] The repin order of concern lists this feature's hunks
<!-- /ANCHOR:deploy-ready -->

---

<!-- ANCHOR:compliance-verify -->
## L3+: Compliance Verification

- [x] CHK-130 [P1] Privacy suite passes. 6 tests in 1 suite
- [ ] CHK-131 [P1] No upstream code is copied. Every new file is the fork's own
- [ ] CHK-132 [P2] Consent and retention follow the operator's answer to Q3: voice memory on by default, samples go with their meeting, no other retention limit
- [ ] CHK-133 [P2] Voice rows go with their meeting and with clear history
<!-- /ANCHOR:compliance-verify -->

---

<!-- ANCHOR:docs-verify -->
## L3+: Documentation Verification

- [x] CHK-140 [P1] All spec documents synchronized
- [ ] CHK-141 [P1] Store API documented in `database-schema.md`
- [ ] CHK-142 [P2] Operator guide updated after phase 2, when there is UI
- [x] CHK-143 [P2] Implementation summary names every landed slice
<!-- /ANCHOR:docs-verify -->

---

<!-- ANCHOR:sign-off -->
## L3+: Sign-Off

| Approver | Role | Status | Date |
|----------|------|--------|------|
| The operator | Owner of the fork and the decisions | [ ] Approved | |
<!-- /ANCHOR:sign-off -->
