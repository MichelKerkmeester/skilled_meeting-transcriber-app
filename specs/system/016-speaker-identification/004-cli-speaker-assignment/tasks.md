---
title: "Tasks: Phase 4: cli-speaker-assignment"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "cli speaker assignment tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 4: cli-speaker-assignment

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

Shell variables: `S` is `transcriber-app/native/sources`, `T` is `transcriber-app/native/tests/transcriber-tests`, `P4` is `specs/system/016-speaker-identification/004-cli-speaker-assignment`, `G` is `/private/tmp/transcriber-cli/bin/gate.sh`, `N` is `/private/tmp/transcriber-cli/bin/names.sh` and `L` is `/private/tmp/transcriber-cli/logs`. Run every command from the repository root. `$G <log> [filter]` runs the whole gate list, or only the filter when one is given. Skilled Transcriber is running, so every Swift step runs through `$G` under `nice -n 19`. A behavior task writes its suite first, records the red run in `$P4/scratch/runs.txt`, then writes the code.

Evidence lines below quote `$P4/scratch/runs.txt` or a log under `$L`. A fix made after the independent review (T016 to T021) was written together with its test, so it has no failing run of its own: a mutant that undoes the fix, caught by the test, stands in for the red run.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Record the gate baseline before any phase 4 change (`$L/gate-baseline.log`, `$L/baseline-names-1422.txt`). Verify: `$G $L/gate-baseline.log` prints `gate exit=0` and `$N $L/gate-baseline.log` prints `missing: 0`. Done: `Test run with 1422 tests in 114 suites passed after 32.576 seconds` and `gate exit=0 seconds=74 load: 8.01 7.77 8.99`. `names.sh` printed `baseline names: 1547 missing: 0 new: 151`. The names of the run are in `$L/baseline-names-1422.txt`.
- [x] T002 Fill the scaffold from `scratch/state.md` and `scratch/cli-surface.md` and validate it (`$P4/spec.md`, `plan.md`, `tasks.md`, `acceptance-criteria.md`, `decision-record.md`, `implementation-summary.md`, `goal.md`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "$P4" --strict`, run from the Skilled checkout with the absolute path, prints `RESULT: PASSED`. Done: the docs session recorded `RESULT: PASSED` for P4 before T003 (`scratch/state.md`, handover), and the closing validation is in T015.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Move `SpeakerAssignmentService`, `SpeakerBackfillService`, `SpeakerPrint` and `transcriptLabels(in:)` to core, public, with `SpeakerIdentitySettings` in place of `AppConfig`, and add the bridge initializers in the app (`$S/transcriber-core/speaker-assignment-service.swift`, `speaker-backfill-service.swift`, `speaker-print.swift`, `speaker-identity-settings.swift`, `speaker-name-layer.swift`, `$S/native-app/speaker-core-bridge.swift`, `speaker-print-accumulator.swift`, `speaker-identity-capture.swift`). Verify: `$G $L/t003.log Speaker` prints `gate exit=0` with the same speaker test count as the baseline log, and `rg -l 'final class SpeakerAssignmentService' "$S"` prints one file under `transcriber-core/`. Done: the filter `Speaker|People|Dictionary` printed `Test run with 568 tests in 89 suites passed after 13.757 seconds` and `gate exit=0 seconds=113` (`$L/gate-t003.log`). `rg -l` prints `sources/transcriber-core/speaker-assignment-service.swift` and `sources/transcriber-core/speaker-backfill-service.swift` only. The two app files are deleted; the patch records them as renames at 85% similarity. `transcriptLabelCounts` moved with `transcriptLabels`.
- [x] T004 Write `SpeakerRosterTests` first, then `SpeakerRoster` and the store reads, with confidence rows at, above and below each floor (`$T/speaker-roster-tests.swift`, `$S/transcriber-core/speaker-roster.swift`, `speaker-identity-store.swift`). Settle first what `speakers people` prints for a person whose only name is an address or a phone number. Verify: the red run is in `$P4/scratch/runs.txt`, then `$G $L/t004.log SpeakerRosterTests` prints `gate exit=0`. Done: red `gate exit=1 seconds=25`, `cannot find 'SpeakerRoster' in scope`; then `Test run with 9 tests in 2 suites passed after 0.241 seconds`. The store reads became four, `speakerReviewBatches()`, `speakerBatchAssignments`, `speakerRejectionRecords(meetingID:)` and `personDisplayNames()`, and the reads got their own suite, `SpeakerReviewStoreReadTests`, in the same file. The shared fixture is `$T/speaker-cli-support.swift`. Settled: an identifier-only person prints `displayName: null` and `identifierOnly: true`. Mutants `batch-mixed`, `roster-conf` and `roster-reserved` caught.
- [x] T005 Write `SpeakerCLIReadTests` first, then `speakers people` and `speakers show`, the registration of `speakers` and the privacy test (`$T/speaker-cli-read-tests.swift`, `$S/transcriber-cli/speakers-command.swift`, `$S/transcriber-cli/cli.swift`). Verify: the red run is in `$P4/scratch/runs.txt`, then `$G $L/t005.log SpeakerCLIReadTests` prints `gate exit=0`, with a limit of 0 and of 101 exiting 4 and an unknown meeting exiting 3. Done: red `gate exit=1 seconds=35`, `cannot find 'SpeakerCLI' in scope`; then `Test run with 5 tests in 1 suite passed after 0.183 seconds`. The limits 0 and 101 and the unknown meeting throw `CLIError` in-process (`invalidInput` and `notFound`, whose `exitCode` is 4 and 3). The built binary does not turn that error into those exit codes: see the observed CLI issue in `implementation-summary.md`. Mutants `read-identifier`, `read-thresholds` and `read-limit` caught.
- [x] T006 Write `SpeakerCLIWriteTests` first, then `assign`, `rename`, `clear`, `accept` and `reject` with `--dry-run`, the `before` and `after` and the undo line. Settle first the route of `accept` and `reject` for a label on two routes and the undo of a single `reject` (`$T/speaker-cli-write-tests.swift`, `$S/transcriber-cli/speakers-command.swift`). Verify: the red run is in `$P4/scratch/runs.txt`, then `$G $L/t006.log SpeakerCLIWriteTests` prints `gate exit=0`, and the speaker rows are identical before and after each dry run. Done: red `gate exit=1 seconds=31`, `cannot find 'SpeakerWriteAction' in scope`; then `Test run with 17 tests in 2 suites passed after 0.760 seconds`. The dry-run twin test covers `assign`, `clear`, `accept` and `reject`, not `rename`. Settled: `accept` and `reject` take `--route`, defaulting to the route of the suggestion or of the label; `reject` has no undo command of its own. Whether `clear` fully undoes `assign` over a suggestion was not tested; on a label with no suggestion it does. Mutants `write-assign-lock`, `write-accept-batch`, `write-reject-record`, `write-clear` and `write-notify-count` caught. The `commandsParse` test was written after the five commands, so it has no red run and no mutant.
- [x] T007 Write `SpeakerCrossProcessTests` first, then the post of `com.skilled.transcriber.speakerNamesChanged` after every write, the relay and its start line beside `dataDidChangeObserver` (`$T/speaker-cross-process-tests.swift`, `$S/transcriber-core/speaker-identity-store.swift`, `$S/native-app/speaker-name-change-relay.swift`, `$S/native-app/controller.swift`). Verify: the red run is in `$P4/scratch/runs.txt`, then `$G $L/t007.log SpeakerCrossProcessTests` prints `gate exit=0`, and a mutant that drops the post fails the suite. Done: red `gate exit=1 seconds=36`, `cannot find 'SpeakerNameChangeRelay' in scope`; then `Test run with 4 tests in 1 suite passed after 4.781 seconds`. Mutants `relay-name`, `relay-stop`, `busy-timeout`, `notify-dropped` and `dry-run-notify` caught.
- [x] T008 Write `SpeakerCLIReviewTests` first, then `NativeRecordingDiarizer` and `review run`, `list`, `show`, `accept`, `reject` and `undo`, with the stderr progress line, the SIGINT cancel, `--limit`, `--dry-run` and `--allow-download` (`$T/speaker-cli-review-tests.swift`, `$S/native-app/native-recording-diarizer.swift`, `$S/transcriber-cli/speakers-review-command.swift`). Verify: the red run is in `$P4/scratch/runs.txt`, then `$G $L/t008.log SpeakerCLIReviewTests` prints `gate exit=0`, with a cancelled run exiting 130 and leaving no row of its batch. Done: the review commands went into their own file, `speakers-review-command.swift`. Red `gate exit=1 seconds=33`, `cannot find 'SpeakerReviewEnvironment' in scope`; then `Test run with 11 tests in 1 suite passed after 3.143 seconds`. The cancel test raises `kill(getpid(), SIGINT)` in-process and reads the batch back empty with `cancelled` and `interrupted` set. Exit 130 is `Foundation.exit(130)` after the envelope (`speakers-review-command.swift:482`), read in the code, not run as a process. A mutant that removes `task.cancel()` was not run: it would hang the run by design. Mutants `read-identifier` through `review-show-notfound`, 21 in all, caught (`$L/t008-mutants.out`).
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Add the 13 `speakers` entries to `specPayload` with usage and examples, and the `speakers` section of the CLI README (`$S/transcriber-cli/cli.swift`, `$S/transcriber-cli/README.md`). Verify: `rg -c 'name: "speakers ' "$S/transcriber-cli/cli.swift"` prints 13, and the spec count test passes. Done: `rg -c` prints 13 and `specPayload` holds 34 entries. The spec test is `TranscriberCLITests` in `$T/cli-tests.swift`, extended to name the 13 commands and the `--allow-download` and `--dry-run` usage of `review run`: `Test run with 53 tests in 1 suite passed after 0.358 seconds` (`$L/t009-pass.log`). The extension has no red run; mutant `spec-undo-entry` was caught (`$L/mutant-spec-undo-entry.log`).
- [x] T010 Run one-line mutants against the behavior tests of the new suites, then revert each (`$P4/scratch/runs.txt`). Verify: every mutant line in `runs.txt` reads `caught`, and `cmp` of each reverted file against its saved copy prints nothing. Done with a deviation: 44 mutants ran, 43 caught at once. `interrupt-undo` survived, because the branch it removed sits in a race window the service closes first; the decision moved into `settleInterruptedRun` and `interrupt-undo2` was caught. `mutate.sh` restores each file after its run, and the final gate, the build and the patch rebuild ran on the restored tree. Not every behavior test has a mutant of its own: 18 tests carry none, listed in `acceptance-criteria.md` AC-020.
- [x] T011 Read `.skilled/skills/cli-external-orchestration/cli-pi/SKILL.md` in the Skilled checkout, run a canary, then an independent review by DeepSeek V4.1 Flash at max through cli-pi in small slices and triage every finding against the code (`$P4/scratch/review-triage.md`). Verify: the canary answers and no slice ends in a quota error, and every finding row carries one verdict. Done on OpenScale, `pi --model openscale/deepseek/deepseek-v4.1-flash --thinking max`, the operator's change of the brief's `opencode-go` route, relayed by the orchestrating session (decision record Q005). Read-only tools, JSON mode, three slices. The canary answered `READY`. Slices B and C failed once with "The model is temporarily at capacity", provider load, and were rerun one at a time. Every finding in `scratch/review-triage.md` has a verdict and an action. The triage file replaces the planned `scratch/review.md`.
- [x] T012 Write the catalog entries, the playbook scenarios, the skill references with the dry-run-first rule, the six suites in `TEST_FILTERS`, the `features.tsv` row, the marker, the `fork-delta.txt` lines, the fork README row and one dated history line (`transcriber-app/feature-catalog/`, `transcriber-app/manual-testing-playbook/`, `references/cli-capabilities.md`, `references/improving-meetings.md`, `scripts/fork.sh`, `transcriber-app/fork/features.tsv`, `transcriber-app/fork/markers.json`, `transcriber-app/fork/conversion/fork-delta.txt`, `transcriber-app/fork/README.md`, `references/history-and-open-items.md`). Verify: `rg -c 'SpeakerRosterTests|SpeakerCLIReadTests|SpeakerCLIWriteTests|SpeakerCLIReviewTests|SpeakerCrossProcessTests' scripts/fork.sh` prints 5, `python3 -I -c "import json; json.load(open('transcriber-app/fork/markers.json')); print('ok')"` prints `ok` and `rg -c '2026-12-.*speakers' references/history-and-open-items.md` prints 1 or more. Done: 5, `ok` and 3, rerun by the closing session. `scripts/fork.sh` lines 187 to 192 also list `SpeakerReviewStoreReadTests`. 13 catalog entries and 13 playbook scenarios under `command-line/`, the marker `"cli-speaker-assignment": "speakers review: meeting "`, the row `cli-speaker-assignment - feature`, and open item 2 of the history, the boundary question. 61 existing catalog files changed: 55 in line anchor numbers only, five speaker entries also in the source paths of the two moved services, and the root index `feature-catalog.md`, which lists the new entries.
- [x] T013 Run the whole gate, `names.sh`, the build, the convention check, both catalog checkers, `bash -n` and shellcheck. Verify: `$G $L/gate-p4-final.log` prints `gate exit=0`, `$N $L/gate-p4-final.log` prints `missing: 0`, `bash scripts/fork.sh build` ends with its `ok` line, `convention_check.py`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` each print `violations=0`, `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` exit 0. Done: `$L/gate-p4-final.log:4226` `Test run with 1472 tests in 120 suites passed after 31.855 seconds.` and line 4227 `gate exit=0 seconds=79`. `names.sh` printed `baseline names: 1547 missing: 0 new: 216`, rerun by the closing session. `$L/build-p4.log:2418` holds the `ok` line ending in `fork markers, Shortcuts metadata` and line 2419 `build exit=0`; the app was staged in the build cache and not installed. The convention check printed `files=891 skipped=12 violations=0`, the playbook checker `scenarios=254 entries=254 violations=0`, and `bash -n` and shellcheck exited 0, all rerun by the closing session. The catalog checker printed `entries=254 anchors=660 violations=1`, the one finding `features.tsv: fork feature not named: agent-terminal`, left by the Agent terminal phase in the same tree, not by this phase. No em dash in an added line of `scratch/p4.patch`. The planned `scratch/gate.txt` was not written; the logs above stand in for it.
- [x] T014 Write the checkpoint patch, its file list and its commit message, then rebuild it in a scratch clone at 02883c7 with the terminal phase's `phase2.patch` applied first (`$P4/scratch/p4.patch`, `p4.files`, `p4.msg`). Verify: in the clone, `git apply` of `p4.patch` exits 0 and `cmp` over every path against the working tree reports 0 differing files. Done: `p4.files` lists 122 paths, 42 added, 78 modified and 2 deleted, the two services that moved to the core library. The implementer session applied the terminal phase's `phase2.patch`, then `p4.patch`, in a clone at 02883c7: 0 differing files, and the clone's modified set equalled the union of both file lists, 143 paths. The clone was removed. The closing session ran `git apply -R --check` of `p4.patch` in the working tree: exit 0.
- [x] T015 Write the report and update the phase docs, the parent phase map and `goal.md` section 4 (`$P4/implementation-summary.md`, `../spec.md`, `$P4/goal.md`). Verify: `validate.sh "$P4" --strict` prints `RESULT: PASSED`. Done by the closing docs session of 2026-12-09, with the validation in CHK-140. `implementation-summary.md` names every source, test, script and reference file of `p4.files` and groups the catalog files by folder; the exact list is `scratch/p4.files`.
<!-- /ANCHOR:phase-3 -->

---

## Phase 4: Fixes From the Independent Review

Each fix was written together with its test, then proved by a mutant that undoes it. The runs are under `--- review fixes` in `scratch/runs.txt`. After the write and review fixes the five speaker suites printed `Test run with 58 tests in 5 suites passed after 4.985 seconds` (`$L/t011-pass.log`), and after the cross-process fixes `Test run with 20 tests in 2 suites passed after 4.658 seconds` (`$L/t012-pass.log`).

- [x] T016 Compare and set: a write carries `SpeakerNameExpectation` and the store fails with `SpeakerAssignmentError.changedMeanwhile` inside the writing transaction (`$S/transcriber-core/speaker-identity-store.swift`, `speaker-assignment-service.swift`, `$S/transcriber-cli/speakers-command.swift`). Verify: test "a name another writer set after the read is never replaced, removed or brought back" passes and fails on each mutant. Done: mutants `cas-assign`, `cas-clear` and `cas-store` caught. `assign`, `rename`, `clear` and `accept` pass the expectation; `reject` and the review batch commands do not (ADR-008).
- [x] T017 `--dry-run` skips the schema upgrade through `SpeakerCLI.migrationPolicy` (`$S/transcriber-cli/speakers-command.swift`, `speakers-review-command.swift`). Verify: test "a dry run skips the schema upgrade and a real run makes it" passes and fails on the mutant. Done: mutant `migrate-dry-run` caught.
- [x] T018 Interrupted-run settlement: `settleInterruptedRun` removes the batch when the service did not see the interrupt, so exit 130 always means no row was kept, and the empty-review and dry-run note fixes of the model check (`$S/transcriber-cli/speakers-review-command.swift`). Verify: tests "an interrupt that the service did not see is settled by removing the rows, and a failed removal names the undo command", "an interrupt that arrives after the last meeting still removes every row" and "a review with nothing waiting succeeds without the speaker model, and a dry run names the download flag only when it is missing" pass. Done: `interrupt-undo` survived, the decision moved into `settleInterruptedRun`, `interrupt-undo2` caught (`$L/mutant-interrupt-undo2.log`: `Expectation failed: (removed.value → 0) == 1`). Mutants `model-order` and `dry-note` caught. After the fix the review suite printed `Test run with 14 tests in 1 suite passed after 3.224 seconds` (`$L/t011b-pass.log`).
- [x] T019 Diarizer consent: `NativeRecordingDiarizer.makeDiarize(allowDownload:)` refuses to fetch the model unless allowed (`$S/native-app/native-recording-diarizer.swift`). Verify: test "the speaker model is never fetched unless the caller allowed it" passes and fails on the mutant. Done: mutant `diarizer-consent` caught.
- [x] T020 Relay lifetime: the relay removes its observer on deinit and the controller stops an old relay before it makes a new one (`$S/native-app/speaker-name-change-relay.swift`, `controller.swift`). The stopped-relay test was rewritten with a running control relay instead of a sleep, and the lock test now reads the row through a fresh connection inside `notify`. Verify: tests "a relay that is dropped without a stop stops listening", "a stopped relay passes nothing on while a running one still does" and "a write waits for a store another connection holds and then lands" pass. Done: mutants `relay-deinit`, `relay-stop2` and `notice-order` caught.
- [x] T021 Undo hints: `reject` prints its undo only when the rejected person was on the label, and the undo of `clear` carries `--route` (`$S/transcriber-cli/speakers-command.swift`). Verify: tests "rejecting someone who is not on the label prints no undo, rejecting the shown name prints one" and "the undo of a clear names the route the name was on" pass. Done: mutants `reject-undo` and `clear-undo-route` caught. The dry-run twin test was also extended to compare the undo, `after.personID` and the prints.

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] `scratch/p4.patch` rebuilds the tree with 0 differing files and the operator has the commit question. The closure of the packet waits on the unmet rows of `acceptance-criteria.md`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Decision record**: See `decision-record.md`
- **Command contract**: See `scratch/cli-surface.md`
- **Runs and mutants**: See `scratch/runs.txt`
- **Review triage**: See `scratch/review-triage.md`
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

A failing gate blocks every later task. A blocked task is marked `[B]` with its failing output, and P1 deferrals need the operator's recorded yes.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md. Verify: `rg -c '^\| REQ-' "$P4/spec.md"` prints 27. Met: 21 before the build and REQ-022 to REQ-027 added after the review.
- [x] CHK-002 [P0] Technical approach defined in plan.md. Verify: `rg -c '^\*\*(Read|Write|Review run|Review decisions)' "$P4/plan.md"` prints 4.
- [x] CHK-003 [P1] The baseline is recorded. Verify: `rg -c 'tests in 114 suites passed' $L/gate-baseline.log` prints 1. Met: `Test run with 1422 tests in 114 suites passed after 32.576 seconds`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The new files follow the conventions. Verify: `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app` prints `violations=0`. Met: `files=891 skipped=12 violations=0`, rerun by the closing session.
- [x] CHK-011 [P0] The two services exist once, in core (REQ-001). Verify: `rg -l 'final class SpeakerAssignmentService' "$S"` and `rg -l 'final class SpeakerBackfillService' "$S"` each print one file under `transcriber-core/`. Met: `sources/transcriber-core/speaker-assignment-service.swift` and `sources/transcriber-core/speaker-backfill-service.swift`.
- [ ] CHK-012 [P1] Every failure maps to an existing code and exit: `invalid_input` 4, `not_found` 3, `database_unavailable` 5, `database_error` 6. A cancelled review exits 130. Not met at the process level. In-process every failure throws the right `CLIError` case, whose `exitCode` is 4, 3, 5 or 6 (`cli.swift:103`). The staged binary printed `Error: databaseUnavailable(...)` and exited 1 for a missing database, an existing behavior of every subcommand except `captures` (see `implementation-summary.md`). Exit 130 is in the code (`speakers-review-command.swift:482`) and was not run as a process.
- [x] CHK-013 [P1] No task, packet or requirement id in a code comment. Verify: `rg -n 'T0[0-9]{2}|REQ-[0-9]|ADR-[0-9]|015-speaker'` over the new speaker sources and tests prints nothing. Met: 0 lines, `speakers-review-command.swift` and the cross-process and roster tests included.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met. Not met: `acceptance-criteria.md` section 3 lists the rows that stay `Unmet` and why.
- [x] CHK-021 [P0] Each of the five planned suites failed before its code. Met: `runs.txt` holds five `failing run` lines, t004 to t008, each a build failure naming the missing type. The review-fix tests have no red run of their own (T016 to T021).
- [ ] CHK-022 [P0] One mutant per behavior test was caught and reverted (T010). Not met as written: one line reads `SURVIVED interrupt-undo`, followed by the fix and `CAUGHT interrupt-undo2`, and 18 behavior tests carry no mutant of their own (AC-020).
- [ ] CHK-023 [P1] Each of the nine write commands leaves the speaker tables unchanged under `--dry-run`. Not met: seven are tested, `assign`, `clear`, `accept` and `reject` (the twin test), `review run`, `review accept` and `review undo`. `rename` and `review reject` have no dry-run test.
- [x] CHK-024 [P1] No baseline test name is missing. Verify: `$N $L/gate-p4-final.log` prints `missing: 0`. Met: `baseline names: 1547 missing: 0 new: 216`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [x] CHK-FIX-001 [P0] Each finding of the T011 review has a finding class. Met: every row of `scratch/review-triage.md` carries the reviewer's severity, a verdict (holds, rejected, not a CLI defect) and the action taken.
- [x] CHK-FIX-002 [P0] Every caller of the two services compiles through the bridge. Met: `rg -l 'SpeakerAssignmentService\(|SpeakerBackfillService\(' "$S" "$T"` lists 18 files, 5 in sources and 13 in tests, taken by the closing session rather than stored in `runs.txt`. All of them build and pass in the whole gate of T013.
- [x] CHK-FIX-003 [P0] Every consumer of `SpeakerPrint` and `transcriptLabels(in:)` builds after the move. Met: `rg -n 'SpeakerPrint\b|transcriptLabels\(in:' "$S" "$T"` finds 65 lines in 27 files, and the T003 run and the whole gate passed.
- [x] CHK-FIX-004 [P0] Adversarial rows for person and label input. Met in `SpeakerCLIWriteTests`: a channel label `Others` and an absent label `Speaker 9` refused, a name in another case (`ben synthetic`) found, two people with one name refused with both ids, an unknown name refused.
- [ ] CHK-FIX-005 [P1] The matrix axes of `plan.md` are listed in the header comment of `speaker-cli-write-tests.swift`. Not met: `rg -n 'axes'` in that file prints nothing.
- [x] CHK-FIX-006 [P1] Tests run with a second connection holding the write lock and with the config file absent. Met: "a write waits for a store another connection holds and then lands" in `SpeakerCrossProcessTests`, and the write and review suites run without a `config.json` in their support folder.
- [x] CHK-FIX-007 [P1] Evidence is pinned to `scratch/p4.patch`. Met: `implementation-summary.md` names `p4.patch` and its 122 paths.
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No embedding, voice print, e-mail address or audio path in any output (REQ-009). Not met as written: "show prints no vector, address or audio path" and the address check of "people lists the known people ... and never an address" pass, but the write and review payloads have no privacy test, and no mutant adds an audio path to `speakers show`.
- [ ] CHK-031 [P0] Input checks hold: a limit out of range, a reserved label and an ambiguous name exit 4 before any write. Partly met: each is refused in-process before any write (no notice, row unchanged), but the built binary does not exit 4 for a `CLIError` (CHK-012).
- [ ] CHK-032 [P1] The CLI never writes `config.json` and prints no key. Not confirmed by a test: the settings loader only reads (`SpeakerIdentitySettings.load(supportDirectory:)`), and no test compares the file before and after.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `scratch/cli-surface.md` agree on the 13 commands. Met: each lists people, show, assign, rename, clear, accept, reject and the six review commands.
- [ ] CHK-041 [P1] Code comments carry the durable why only. Not confirmed: the review triage records no comment finding, and no read dedicated to comments was made. The id check of CHK-013 passes.
- [x] CHK-042 [P1] The CLI README and `references/cli-capabilities.md` describe the four groups and the dry-run-first rule. Met: `rg -c 'dry-run'` prints 1 for the README and 10 for `cli-capabilities.md`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Temporary output lives under `/private/tmp/transcriber-cli/` or `$P4/scratch/` only. Met: `git status --porcelain --untracked-files=all` lists nothing outside the 143 paths of this phase and the terminal phase, apart from the untracked `specs/system/014-competitor-research/` of another session.
- [x] CHK-051 [P1] New files are kebab-case. Met: the base names of the 42 added paths in `scratch/p4.files` hold no upper-case letter, count 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 15 | 11/15 |
| P1 Items | 25 | 19/25 |
| P2 Items | 6 | 4/6 |

**Verification Date**: 2026-12-09, after the build, the review fixes, the whole gate, the build and the patch rebuild. The open items are named on their rows.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:arch-verify -->
## L3+: Architecture Verification

- [x] CHK-100 [P0] Architecture decisions documented in `decision-record.md`. Verify: `rg -c '^## ADR-0(0[1-9]|1[0-3])' "$P4/decision-record.md"` prints 13.
- [x] CHK-101 [P1] All ADRs have status. Verify: `rg -c '^\| \*\*Status\*\* \| Accepted' "$P4/decision-record.md"` prints 13.
- [x] CHK-102 [P1] Alternatives documented with rejection rationale. Met: each ADR holds an Alternatives Considered table with at least two rows.
- [x] CHK-103 [P2] No migration in this phase. Verify: `rg -c 'CREATE TABLE|ALTER TABLE' "$P4/scratch/p4.patch"` prints nothing. Met: no match.
<!-- /ANCHOR:arch-verify -->

---

<!-- ANCHOR:perf-verify -->
## L3+: Performance Verification

- [ ] CHK-110 [P1] The speaker model loads once per review run (NFR-P01). Not confirmed by a test: `makeDiarize` builds one coordinator per run and asks it to preload before each recording, which loads once by the coordinator's own rule (`native-recording-diarizer.swift`). No test counts loader calls.
- [x] CHK-111 [P1] A review dry run loads no model and decodes no audio (NFR-P02). Met: "a dry run counts the meetings and the audio and never diarizes or writes" counts 0 diarize calls, and the model loads only inside the diarize function.
- [x] CHK-112 [P2] No benchmark is claimed (NFR-P03). Met: `implementation-summary.md` states the review cost is not measured.
<!-- /ANCHOR:perf-verify -->

---

<!-- ANCHOR:deploy-ready -->
## L3+: Deployment Readiness

- [x] CHK-120 [P0] The checkpoint patch rebuilds the tree and reverses cleanly. Met: T014's clone reported 0 differing files, and `git apply -R --check scratch/p4.patch` exits 0 in the working tree.
- [x] CHK-121 [P1] The build passes. Met: `$L/build-p4.log:2418` holds the `ok` line and line 2419 `build exit=0`.
- [x] CHK-122 [P1] The commit waits for the operator's go-ahead. Met: `git log -1 --format=%h` prints `02883c7`.
- [ ] CHK-123 [P2] The fork README, `features.tsv` and `markers.json` name the speakers commands. Not met as written: `rg -c 'speakers'` prints 2 for the README and 1 for `markers.json`, and nothing for `features.tsv`, whose row names the feature `cli-speaker-assignment`.
<!-- /ANCHOR:deploy-ready -->

---

<!-- ANCHOR:compliance-verify -->
## L3+: Compliance Verification

- [x] CHK-130 [P1] The independent review ran and every finding is triaged (REQ-021). Met: `scratch/review-triage.md` holds the route, the canary answer `READY` and a verdict per finding.
- [x] CHK-131 [P1] No new dependency. Met: `rg -c 'Package' "$P4/scratch/p4.files"` prints nothing.
- [x] CHK-132 [P1] The skill reference tells agents to run `--dry-run` first and write only on the operator's yes, and the `AGENTS.md` boundary is left to the operator (ADR-007). Met: `references/cli-capabilities.md:132` holds the yes rule and line 137 says the boundary stands until the operator answers. `git diff --name-only -- AGENTS.md` prints nothing.
- [x] CHK-133 [P2] Phase 1's privacy suite still passes. Met: `Suite "Speaker identity privacy" passed` in `$L/gate-p4-final.log`.
<!-- /ANCHOR:compliance-verify -->

---

<!-- ANCHOR:docs-verify -->
## L3+: Documentation Verification

- [x] CHK-140 [P1] All spec documents synchronized. Met: `validate.sh "$P4" --strict` printed `RESULT: PASSED` after the closing docs, quoted in the closing report.
- [x] CHK-141 [P1] The `spec` entries match `scratch/cli-surface.md`. Met with two settled differences: `accept` and `reject` carry `[--route system|microphone|mixed]`, the T006 answer to the route question, and every usage adds `--db-path` and `--support-dir`.
- [ ] CHK-142 [P2] Catalog entries and playbook scenarios exist for the four groups. Partly met: the playbook checker prints `violations=0`, the catalog checker prints `violations=1` for `agent-terminal`, a feature of the terminal phase.
- [x] CHK-143 [P2] The implementation summary names the changed files. Met with the catalog anchor files grouped by folder; the exact list is `scratch/p4.files`.
<!-- /ANCHOR:docs-verify -->

---

<!-- ANCHOR:sign-off -->
## L3+: Sign-Off

| Approver | Role | Status | Date |
|----------|------|--------|------|
| The operator | Owner of the fork, the commit go-ahead and the `AGENTS.md` boundary | [ ] Approved | |
<!-- /ANCHOR:sign-off -->
