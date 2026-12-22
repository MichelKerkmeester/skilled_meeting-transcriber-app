---
title: "Implementation Plan: Phase 4: cli-speaker-assignment"
description: "Move the two speaker services to TranscriberCore so the app and the CLI share one rule, then add `transcriber-cli speakers` with read, write, review and decision commands, a cross-process notice for a running app and a diarizer wrapper for the review. Every suite is written first and every behavior test is checked with a mutant."
trigger_phrases:
  - "cli speaker assignment plan"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/016-speaker-identification/004-cli-speaker-assignment"
    last_updated_at: "2026-12-09T19:00:00Z"
    last_updated_by: "phase-4-close-docs"
    recent_action: "Corrected the plan text the build made false"
    next_safe_action: "Operator answers the boundary and rejection batch id questions, then the commit go-ahead"
    blockers: []
    key_files:
      - "scratch/state.md"
      - "scratch/cli-surface.md"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-004-cli-speaker-assignment"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 4: cli-speaker-assignment

<!-- SPECKIT_LEVEL: 3 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 package `transcriber-native`, targets `TranscriberCore`, `TranscriberApp` and `TranscriberCLI` |
| **Framework** | swift-argument-parser for the CLI, FluidAudio `DiarizerModels` for the review |
| **Storage** | The existing speaker tables in `transcriber.db`, WAL, one connection per store call, 5 s busy timeout. No schema change |
| **Testing** | Swift Testing in `TranscriberTests`, which already depends on `TranscriberCLI`, run through `/private/tmp/transcriber-cli/bin/gate.sh` |

### Overview
The two speaker services move from the app target to `TranscriberCore` with their bodies unchanged, and the app keeps compiling through two small initializers over `AppConfig`. A new `speakers` command group in `transcriber-cli` calls those services and the public store calls, prints the existing JSON envelope and posts a distributed notice after each write, which a relay in the app turns into the in-process notice the views already follow. The review runs in the CLI process through a public diarizer wrapper in the app target.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline gate recorded: `Test run with 1422 tests in 114 suites passed after 32.576 seconds`, `gate exit=0 seconds=74` in `/private/tmp/transcriber-cli/logs/gate-baseline.log`
- [x] `names.sh` on that log printed `baseline names: 1547 missing: 0 new: 151`
- [x] Premise checks against the code recorded in `scratch/state.md`
- [x] `validate.sh "$P4" --strict` prints `RESULT: PASSED`, before T003 and again after the closing docs

### Definition of Done
- [ ] All acceptance criteria met. Not met: the rows named in `acceptance-criteria.md` section 3 stay `Unmet`
- [x] The whole gate prints `gate exit=0`, `names.sh` prints `missing: 0` and `bash scripts/fork.sh build` ends with its `ok` line: `gate exit=0 seconds=79` with 1472 tests in 120 suites, `baseline names: 1547 missing: 0 new: 216`, build `ok` line ending in `Shortcuts metadata`
- [x] `scratch/p4.patch` rebuilds the tree in a scratch clone with 0 differing files, after the terminal phase's patch, as reported by the implementer session
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Shared core services. The CLI is a thin command layer over the same core types the app calls.

### Key Components
- **`SpeakerAssignmentService` (core)**: assign, accept, reject, clear and the matcher rerun. It takes `() -> SpeakerIdentitySettings`. Assign, accept, reject and clear never read the settings, so the CLI passes defaults for them
- **`SpeakerBackfillService` (core)**: candidates, the review run, cancel and undo by batch id. It takes a diarize closure, so the CLI and the tests inject theirs
- **`SpeakerIdentitySettings` (core)**: voice memory flag, auto naming flag and matcher thresholds, loaded from the named speaker keys of `config.json` only, with defaults for an absent file or key
- **`SpeakerRoster` (core)**: the read model of one meeting for `speakers show`, built from `speakerAssignments`, the rejection rows and the transcript labels
- **`speaker-core-bridge.swift` (app)**: two initializers over `() -> AppConfig` and `SpeakerIdentitySettings.init(config:)`, so every existing caller and test compiles unchanged. Without it, every call site and test in the app would change in the same step as the move
- **`SpeakerNameChangeRelay` (app)**: observes `com.skilled.transcriber.speakerNamesChanged` and posts `SpeakerNameChanges.didChange`. Without it, an open meeting view keeps a stale name after a CLI write, because `SpeakerNameChanges.post()` is in-process only
- **`NativeRecordingDiarizer` (app, public)**: wraps `TranscriptionCoordinator.diarizeRecordedAudioWithPrints` and returns `SpeakerBackfillDiarization`, and refuses to fetch the model unless the caller allowed it (ADR-011). Without it, the CLI cannot reach the internal coordinator
- **`speakers-command.swift` and `speakers-review-command.swift` (CLI)**: the 13 subcommands, split into the read and single-label write commands and the six review commands, with argument checks, the envelope, `--dry-run`, the undo line, stderr progress and the SIGINT handler

### Data Flow

**Read (people, show).** The command opens the store from `--db-path` or `--support-dir`. `people` calls `peopleWithVoices` and `searchMeetingPeople`. `show` builds a `SpeakerRoster` from `speakerAssignments(meetingID:)`, `speakerRejectionRecords(meetingID:)` and the meeting's transcript labels, scores each suggestion with the thresholds of `SpeakerIdentitySettings` and prints one envelope. Nothing is written.

**Write (assign, rename, clear, accept, reject).** The command resolves `--person` to one person id, reads the label's current row as `before` and computes `after`. With `--dry-run` it prints both and stops, and skips the schema upgrade (ADR-009). Otherwise it calls the core service in one store transaction with what it read about the label, so the write fails when another writer changed the name meanwhile (ADR-008), reads the row back, prints `before`, `after` and the undo command, then posts `com.skilled.transcriber.speakerNamesChanged`. The app's relay posts `SpeakerNameChanges.didChange`, and the meeting view and the People page reload.

**Review run.** The command lists the candidates, keeps the newest N with `--limit`, and with `--dry-run` prints the count and the stored durations. With nothing waiting it stops there and succeeds. Otherwise it checks the speaker model cache through the wrapper: a cache that is not `complete` stops with `not_found` unless `--allow-download` is set. It starts the service run in a task with `autoNamingEnabled: false`, writes one progress line per meeting to stderr and cancels the task on SIGINT. The service removes the batch rows when it sees the cancel, and `settleInterruptedRun` removes them when it did not (ADR-010). The command then prints `cancelled: true` and exits 130.

**Review decisions (list, show, accept, reject, undo).** The command reads batches with `speakerReviewBatches()`. `accept` and `reject` loop the undecided suggestions of the batch through the same service calls as the single-label commands. `undo` calls `deleteSpeakerRows(batchID:removing:)` with the rejections on the batch's labels made at or after the batch's first print time.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `SpeakerAssignmentService`, `SpeakerBackfillService` | Internal app types that own the naming rules | Update: move to core, public | Every existing speaker suite passes after T003 |
| Callers of the two services in the app | Build them with `() -> AppConfig` | Unchanged through the bridge initializers | `swift build` and the speaker suites |
| `SpeakerNameChanges.post()` | In-process notice the views reload on | Unchanged. The relay feeds it from the distributed notice | `SpeakerCrossProcessTests` |
| `TranscriberNotifications.postDataDidChange()` | The existing distributed notice | Not a consumer. The speaker views do not listen to it | `rg -n 'dataDidChange' "$S"` |
| `config.json` | Written whole by the app's `ConfigStore.save` | Not written. The CLI reads named speaker keys only | A test reads a fixture file and the file is byte-identical after |
| `meetings get`, `meetings update-notes` | Resolve applied names at read time | Unchanged | `SpeakerNameCLITests` |

Required inventories:
- Same-class producers: `rg -n 'SpeakerAssignmentService\(|SpeakerBackfillService\(' "$S" "$T"`.
- Consumers of changed symbols: `rg -n 'SpeakerPrint\b|transcriptLabels\(in:' "$S" "$T"`.
- Matrix axes: command (13), label state (none, suggested, applied by voice, applied by user), route (system, microphone, mixed), `--dry-run` (on, off), person argument (id, name, ambiguous name, unknown), app (closed, holding the write lock), model cache (absent, partial, complete).
- Algorithm invariant: no command output holds an embedding, a voice print, an e-mail address or an audio path, and a dry run leaves every speaker table unchanged.
<!-- /ANCHOR:affected-surfaces -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup records the baseline and validates these docs (T001, T002). Implementation moves the services to core, then adds the reads, the writes, the cross-process notice and the review, each with its tests first (T003 to T008). Verification adds the `spec` entries and the docs, runs the mutants, the independent review and the whole gate, and writes the patch (T009 to T015). Follow the ordered tasks in `tasks.md`.

### Steps in order

| Step | Task | What changes | Verification |
|------|------|--------------|--------------|
| 1 | T003 | Move the services, `SpeakerPrint` and `transcriptLabels` to core. Add the settings value and the bridge | `gate.sh` with every existing speaker suite prints `gate exit=0` |
| 2 | T004 | `SpeakerRoster`, `speakerReviewBatches()`, `speakerBatchAssignments`, `speakerRejectionRecords(meetingID:)`, `personDisplayNames()` | `SpeakerRosterTests` fails first, then passes |
| 3 | T005 | `speakers people`, `speakers show` | `SpeakerCLIReadTests` fails first, then passes |
| 4 | T006 | `assign`, `rename`, `clear`, `accept`, `reject` with `--dry-run` and the undo line | `SpeakerCLIWriteTests` fails first, then passes |
| 5 | T007 | The distributed post, the relay and its start line | `SpeakerCrossProcessTests` fails first, then passes |
| 6 | T008 | `NativeRecordingDiarizer` and the six review commands | `SpeakerCLIReviewTests` fails first, then passes |
| 7 | T009 | 13 `spec` entries and the CLI README | The spec count test passes |
| 8 | T010 to T015 | Mutants, review, bookkeeping, whole gate, patch, report | See `tasks.md` |
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

**Test-first rule.** Each new suite is written before its code and fails first, by not building or by a failing expectation. The red run is kept in `scratch/runs.txt`. Then the code is written until the suite passes.

**One mutant per behavior test.** After a suite passes, each behavior test gets one one-line mutant in the code it covers. The test must fail on it. The mutant is reverted and `cmp` shows the file identical to the copy taken before. A test that stays green on its mutant is rewritten until it fails.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | `SpeakerRoster`, confidence words, the settings loader, the two store reads | Swift Testing through `gate.sh <log> <filter>` |
| Integration | Each `speakers` command run in-process against a fixture database, the envelope, exit codes, dry runs and the undo line | `SpeakerCLIReadTests`, `SpeakerCLIWriteTests`, `SpeakerCLIReviewTests` |
| Concurrency | A write under a lock held by a second connection, the distributed notice and its relay | `SpeakerCrossProcessTests` |
| Privacy | Every command's JSON searched for vector bytes, an address and an audio path | A privacy test in the read and review suites |
| Whole gate | Every suite in `TEST_FILTERS` and the 1547 baseline names | `gate.sh`, `names.sh` |

Skilled Transcriber is running, so `gate.sh` runs Swift under `nice -n 19`. A gate failure under load is read with `uptime` and the run time first, and the failing suite reruns alone before it counts.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phases 1 to 3 on `main` | Internal | Green, gate 1422 tests in 114 suites | Nothing to call |
| Public store calls in `TranscriberCore` | Internal | Green, read in `speaker-identity-store.swift` and `dictation-store.swift` | The services cannot move to core |
| `TranscriberTests` depends on `TranscriberCLI` | Internal | Green, `Package.swift` test target | The CLI suites cannot import the commands |
| FluidAudio `DiarizerModels` in the local cache | External | Not checked on this Mac | `review run` stops with `not_found` until the app downloads the model |
| cli-pi route for the review | External | Ran on OpenScale, `openscale/deepseek/deepseek-v4.1-flash`, by the operator's change of the brief's `opencode-go` route. Canary answered `READY`. Two slices hit "temporarily at capacity" once and were rerun | The independent review waits |
| No new package | None | Green | None |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a speaker suite fails after the move, the whole gate or the build fails after one fix round or a CLI write leaves a row the app does not read back
- **Procedure**: reverse the phase with `git apply -R specs/system/016-speaker-identification/004-cli-speaker-assignment/scratch/p4.patch`. No schema changed and the two new store calls only read, so the database needs no rollback

### Undo of each write command

| Command | Undo |
|---------|------|
| `speakers assign` | `speakers clear` on the same label, printed after the write |
| `speakers rename` | `speakers clear` on the same label. The printed `before` names the earlier person, so `speakers rename --person <earlier id>` restores them |
| `speakers clear` | `speakers assign` with the person of the printed `before` and the `--route` the name was on, printed after the write. A name the matcher had set comes back as a user name, locked, because `assign` locks the label |
| `speakers accept` | `speakers clear` on the label. A later `speakers review undo` of its batch also removes it |
| `speakers reject` | No command of its own. When the rejected person was on the label, `speakers assign` to that person is printed as the undo: it clears the rejection and names the label again. Otherwise no undo is printed (ADR-013). Inside a review, `speakers review undo` of the batch also removes it |
| `speakers review run`, `review accept`, `review reject` | `speakers review undo <batch>` |
| `speakers review undo` | None. A new `speakers review run` proposes again |
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:ai-execution -->
## AI EXECUTION PROTOCOL

### Pre-Task Checklist
- Read the task line in `tasks.md` and the files it names
- Check `pgrep -x Skilled Transcriber`. When it prints a pid, every Swift step runs under `nice -n 19` through `gate.sh`
- Copy each file a mutant will touch before the mutant, so `cmp` can prove the revert

### Task Execution Rules

| Rule | Meaning |
|------|---------|
| TASK-SEQ | Tasks run in id order. A task starts only after the one before it printed its expected verify output |
| TASK-SCOPE | A task edits only the files its line names. A finding outside them goes to `goal.md` section 4 |
| TASK-TEST-FIRST | A behavior task writes its suite first and records the red run before any code |
| TASK-NO-GIT | No commit, push, reset or checkout. The patch in T014 is the handover |

### Status Reporting Format
One line per task in `goal.md` section 4: the task id, its state (`Done`, `Open` or `Blocked`) and the verify output it printed.

### Blocked Task Protocol
Mark the task `[B]` with the reason and the failing output. After three failed fixes for the same symptom, stop and report what was tried with its evidence.
<!-- /ANCHOR:ai-execution -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup: baseline, docs validate | Phases 1 to 3 on `main` | Implementation |
| Implementation: move, reads, writes, notice, review | Setup | Verification |
| Verification: spec entries, mutants, review, bookkeeping, gate, patch | Implementation | The operator's commit go-ahead |
<!-- /ANCHOR:phase-deps -->

---

<!-- ANCHOR:dependency-graph -->
## L3: DEPENDENCY GRAPH

```
T003 move to core ──► T004 roster and reads ──► T005 read commands ──► T006 write commands ──► T007 notice
                                                                                                   │
                                                                         T008 review ◄─────────────┘
                                                                              │
                                                                              ▼
                                                         T009 spec ──► T010 mutants ──► T011 review ──► T012 to T015
```

### Dependency Matrix

| Component | Depends On | Produces | Blocks |
|-----------|------------|----------|--------|
| Core services | Phases 1 to 3 | One rule for app and CLI | Every command |
| Roster and store reads | Core services | Labels, suggestions, batches, rejections | Read and review commands |
| Write commands | Core services, roster | Named labels, undo lines | Notice, review decisions |
| Notice and relay | Write commands | Fresh views in a running app | Verification |
| Review commands | Diarizer wrapper, roster, writes | Suggested rows by batch | Verification |
<!-- /ANCHOR:dependency-graph -->

---

<!-- ANCHOR:critical-path -->
## L3: CRITICAL PATH

1. **T003 move to core** - duration not estimated, one gate run of the speaker suites - CRITICAL
2. **T006 write commands** - duration not estimated - CRITICAL
3. **T008 review commands** - duration not estimated - CRITICAL
4. **T013 whole gate** - about 74 s per run under load, from the baseline - CRITICAL

**Total Critical Path**: T003, then T004 to T008 in order, then T013. No duration is estimated beyond the gate run time

**Parallel Opportunities**:
- T011, the independent review, runs on a separate route while T012 writes the bookkeeping
- The catalog entries and the playbook scenarios of T012 can be written in any order
<!-- /ANCHOR:critical-path -->

---

<!-- ANCHOR:milestones -->
## L3: MILESTONES

| Milestone | Description | Success Criteria | Target |
|-----------|-------------|------------------|--------|
| M1 | One rule | `rg -l 'final class SpeakerAssignmentService' "$S"` prints one file under `transcriber-core/` and the speaker suites pass | After T003 |
| M2 | Reads and writes | `SpeakerCLIReadTests`, `SpeakerCLIWriteTests` and `SpeakerCrossProcessTests` pass | After T007 |
| M3 | Ready for the commit go-ahead | The whole gate, `names.sh`, the build and the patch rebuild pass | After T014 |
<!-- /ANCHOR:milestones -->

---

## L3: ARCHITECTURE DECISION RECORD

The design records live in `decision-record.md`. Each is the implementer's choice for this plan, with what would change it.

| ADR | Decision |
|-----|----------|
| ADR-001 | Move the two services and their value types to `TranscriberCore`, with a settings value in place of `AppConfig` |
| ADR-002 | No lock and no refusal while the app runs. A distributed notice and an app relay keep open views fresh |
| ADR-003 | The review runs in the CLI process through a public diarizer wrapper, names nothing and downloads only with `--allow-download` |
| ADR-004 | Review batches are read back from the store. Undo uses a time rule for rejections |
| ADR-005 | Output may carry names and scores, never vectors, addresses or audio paths |
| ADR-006 | The CLI writes through the app's own service calls, with `--dry-run` and an undo line |
| ADR-007 | Agents run `--dry-run` first and write only on the operator's yes. Until the operator answers, the `AGENTS.md` boundary stands as written. Its text is the operator's to amend |
| ADR-008 | A write carries what it read and fails when the name changed meanwhile (after the review) |
| ADR-009 | A dry run skips the schema upgrade (after the review) |
| ADR-010 | Exit 130 always means no row of the run was kept (after the review) |
| ADR-011 | The diarizer wrapper refuses a download it was not allowed (after the review) |
| ADR-012 | The relay removes its observer on deinit and the controller stops an old one first (after the review) |
| ADR-013 | An undo line is printed only when it undoes, and the undo of `clear` carries the route (after the review) |

---
