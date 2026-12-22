---
title: "Tasks: Phase 31: cli-dictionary"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "cli dictionary tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 31: cli-dictionary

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

Shell variables: `S` is `transcriber-app/native/sources`, `T` is `transcriber-app/native/tests/transcriber-tests` and `SK` is `specs/system/010-app-fork-improvements/031-cli-dictionary`. Run every command from the repository root. `swift test` and `swift build` run with `--package-path transcriber-app/native`. `gate` is the whole-filter-list test run the parent packet uses, and `names.sh` is the baseline name check P4 uses. Every Swift step runs under `nice -n 19` while Skilled Transcriber is open.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

<!-- agent: direct | deps: [] | touched-files: ["SK/scratch/baseline.txt", "SK/goal.md"] -->
- [x] T001 Record the baseline: the start commit and the end state of P4 with its gate count, suite count and test names (`SK/scratch/baseline.txt`). Verify: `rg -c 'tests in .* suites' "$SK/scratch/baseline.txt"` prints 1 and `names.sh` against the saved names prints `missing: 0`. Done 2026-12-09: start commit `02883c7`; P4's final whole gate `Test run with 1472 tests in 120 suites passed after 31.855 seconds.` with `gate exit=0`; `names.sh` on that log printed `baseline names: 1547 missing: 0 new: 216`; the `rg -c` printed `1`. The 1763 names of that run are saved outside the repo for later checks (path in `scratch/baseline.txt`). Not rerun at the start because the load average was 16.58, above 8; P4's final run stands, per the brief.
<!-- agent: direct | deps: [] | touched-files: ["SK/spec.md", "SK/plan.md", "SK/tasks.md", "SK/acceptance-criteria.md", "SK/decision-record.md", "SK/goal.md", "SK/implementation-summary.md"] -->
- [x] T002 Scaffold the packet and write its docs from `scratch/state.md` and `scratch/cli-surface.md` (`SK/spec.md` and the other packet docs). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "<absolute SK>" --strict`, run from the Skilled checkout, prints `RESULT: PASSED`. Not met at closure: `validate.sh --strict` printed `Summary: Errors: 2  Warnings: 0` and `RESULT: FAILED`, both errors in generated metadata (`graph-metadata.json` `SOURCE_FINGERPRINT_MISMATCH` and the `description.json` description drift). The fix is `repair-derived.cjs --folder <packet> --apply`, which writes those two files and was outside the closure pass's write scope. Evidence: `validate.sh --strict` on this packet printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED` on 2026-12-09, after `repair-derived.cjs --apply` re-derived `graph-metadata.json` and `description.json`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

<!-- agent: direct | deps: [T001] | touched-files: ["S/transcriber-core/dictionary-browser.swift", "S/native-app/dictionary-browser.swift", "S/native-app/dictionary-view.swift", "S/native-app/dictionary-browser-views.swift", "T/dictionary-browser-tests.swift"] -->
- [x] T003 [P] Move `dictionary-browser.swift` to core with public members (`DictionarySort`, the three filters, `DictionaryTagFilter`, `DictionaryTagCount`, `DictionaryQuery`, `DictionaryBrowser`, `DictionaryEdits`), delete the app copy and point the views and `dictionary-browser-tests.swift` at `TranscriberCore` (`$S/transcriber-core/dictionary-browser.swift`). Verify: `swift test --filter 'DictionaryBrowserTests|CustomWordMetadataTests|CustomWordDictionaryTests|DictionaryFileOperationsTests'` exits 0 with the baseline count of those suites, and `ls "$S/native-app/dictionary-browser.swift"` reports no such file. Done 2026-12-09: the filter of those four suites plus the five matcher and vocabulary suites printed `Test run with 85 tests in 9 suites passed` and `gate exit=0` both before the move and after it, with the same 85 test names; `ls` printed `No such file or directory`. The views and `dictionary-browser-tests.swift` already imported `TranscriberCore`, so they needed no edit. The moved code differs only by `public` and two public initializers.
<!-- agent: direct | deps: [T001] | touched-files: ["T/dictionary-apply-report-tests.swift", "S/transcriber-core/custom-word-matcher.swift", "S/transcriber-core/meeting-transcript-dictionary.swift", "S/native-app/meeting-vocabulary.swift"] -->
- [x] T004 [P] Write the report tests first. Then write `CustomWordMatcher.applyReporting(text:customWords:)` with `apply` calling it. Then write the core transcript line rule (`splitSpeakerPrefix`, `apply` and a reporting variant) with `MeetingVocabulary` calling it in one line each (`$S/transcriber-core/meeting-transcript-dictionary.swift`). Verify: `swift test --filter DictionaryApplyReportTests` fails before the code, logged in `scratch/runs.txt`. Then `swift test --filter 'DictionaryApplyReportTests|CustomWordCorpusTests|CustomWordMatcherApplyTests|JaroWinklerTests|MeetingVocabularyTests|MeetingVocabularyCorpusTests'` exits 0, with each corpus suite at its baseline count. Done 2026-12-09: the failing run printed `gate exit=1` with `type 'CustomWordMatcher' has no member 'applyReporting'` and `cannot find 'MeetingTranscriptDictionary' in scope`; the passing run of those six suites plus the five other dictionary suites printed `Test run with 103 tests in 11 suites passed` and `gate exit=0`, with all 85 earlier test names present and 6 new in `DictionaryApplyReportTests`. Six mutants caught, one per test, none survived.
<!-- agent: direct | deps: [T001] | touched-files: ["T/dictionary-config-file-tests.swift", "S/transcriber-core/dictionary-config-file.swift", "S/transcriber-core/paths.swift"] -->
- [x] T005 Write the config file tests first, then the reader and writer: only `custom_words` replaced, every other key decoding to its value before, the default list when the key is absent, a dated backup `config-backup-<stamp>.json` with mode 0600 that is never overwritten, compare and swap on the bytes read with `config_changed`, an atomic write with mode 0600 and a decode check of the result before the swap and of the file after it (`$S/transcriber-core/dictionary-config-file.swift`). Verify: `swift test --filter DictionaryConfigFileTests` fails before the code, then exits 0. Done 2026-12-09: the failing run printed `gate exit=1` with `cannot find 'DictionaryConfigFile' in scope` and `type 'CLIError' has no member 'configChanged'`; the passing run printed `Test run with 103 tests in 11 suites passed` and `gate exit=0`, 12 of them in `DictionaryConfigFileTests`. Thirteen mutants caught, at least one per test, none survived. Also built here by the brief: `CLIError.configChanged` (exit 7) and `CLIError.configOverwritten` (exit 8) in `$S/transcriber-cli/cli.swift`. Choices and deviations are in `scratch/state.md`, section Stage 1.
<!-- agent: direct | deps: [T005] | touched-files: ["T/dictionary-external-change-tests.swift", "S/native-app/dictionary-external-change-relay.swift", "S/native-app/controller.swift", "S/transcriber-core/paths.swift"] -->
- [x] T006 Write the relay tests first: an `AppConfig` in memory, a CLI write and then an app save, once with the relay and once without. Then the notice name in `paths.swift`, the relay and the one line in `controller.swift` that starts it (`$S/native-app/dictionary-external-change-relay.swift`). Verify: `swift test --filter DictionaryExternalChangeTests` fails before the code, then exits 0, and with the start line removed the test that the words stay after an app save fails. Both runs are in `scratch/runs.txt`. Done 2026-12-09: the failing run printed `gate exit=1` with `cannot find 'DictionaryExternalChangeRelay' in scope` and `cannot find 'DictionaryChanges' in scope`; the passing run printed `Test run with 175 tests in 14 suites passed` and `gate exit=0`, 5 of them in `DictionaryExternalChangeTests`. The central test proves both halves in one run: without a relay the app's save leaves `["Zentrabox"]` on disk, with it `["Zentrabox", "Varnholt"]`. Five mutants caught, one per test, none survived; the one for the central test disables the relay's apply. Deviation: the start line sits in `TranscriberController.start()`, which no test calls, so no mutant of that line can be caught; the controller starts the relay after stopping a previous one and stops it at shutdown, like the speaker relay, and that line is covered by the build only (`scratch/state.md`, stage 2a).
<!-- agent: direct | deps: [T003, T005] | touched-files: ["T/dictionary-cli-read-tests.swift", "S/transcriber-cli/dictionary-command.swift", "S/transcriber-cli/cli.swift"] -->
- [x] T007 Write the read tests first, then `dictionary list` and `dictionary show` with the envelope, the screen's filter rules, the counts, the tag counts, `not_found` with exit 3 and the default list for an absent key (`$S/transcriber-cli/dictionary-command.swift`). Verify: `swift test --filter DictionaryCLIReadTests` fails before the code, then exits 0. In progress 2026-12-09, stage 2a: `list` and `show` built and registered under `transcriber-cli dictionary`; the failing run printed `gate exit=1` with `cannot find type 'DictionaryListCommand' in scope`, the passing run `Test run with 175 tests in 14 suites passed` with 10 tests in `DictionaryCLIReadTests`, and ten mutants were caught, none survived. Left open by the stage brief: the spec test that stage 2b adds to this suite. Evidence: stage 2b added the spec test, red at run time with `entries.map(\.name) -> []` (`scratch/runs.txt:66`), then `Test run with 27 tests in 2 suites passed` with 11 tests in `DictionaryCLIReadTests` (`scratch/runs.txt:67`). The final whole gate printed `Test run with 1535 tests in 125 suites passed after 28.916 seconds.` (`scratch/gate.txt:15`). The `not_found` exit 3 holds in process. The built binary exits 1 for it (`scratch/closure-checks.txt:67`, see AC-011).
<!-- agent: direct | deps: [T006, T007] | touched-files: ["T/dictionary-cli-write-tests.swift", "S/transcriber-cli/dictionary-command.swift", "S/transcriber-cli/cli.swift"] -->
- [x] T008 Write the write tests first, then `add`, `edit` and `remove` for one or many words with `--dry-run`, the 70 to 95 threshold refusal, the duplicate refusal by normalized key, `--rename` with one target, the backup path, before and after, the notice, the 1.5 s check and one retry when Skilled Transcriber runs, `config_overwritten` on a second miss and `verified: true` (`$S/transcriber-cli/dictionary-command.swift`). Verify: `swift test --filter DictionaryCLIWriteTests` fails before the code, then exits 0, and a `--dry-run` test proves the config bytes unchanged and no backup made. Evidence: red `gate exit=1` with `cannot find type 'DictionaryAddCommand' in scope` (`scratch/runs.txt:64`). Green `Test run with 27 tests in 2 suites passed` with 16 tests in `DictionaryCLIWriteTests` (`scratch/runs.txt:67`). The test "a dry run of add, edit, remove and import prints the change and leaves the file and the folder as they were" failed on mutant `w-dry-run` (`scratch/runs.txt:74`). After the review fixes the suite holds 22 tests and passed in `Test run with 193 tests in 16 suites passed` (`scratch/runs.txt:92`) and in the final gate (`scratch/gate.txt:15`).
<!-- agent: direct | deps: [T004, T008] | touched-files: ["T/dictionary-cli-write-tests.swift", "T/dictionary-apply-report-tests.swift", "S/transcriber-cli/dictionary-command.swift"] -->
- [x] T009 Write the import, export and apply tests first. Then write `import` through `CustomWordDictionaryCodec.merge` with its counts and `--dry-run`. Then `export` with and without `--output`. Then `apply` with `--text`, `--stdin`, `--meeting` and `--only-changed` (`$S/transcriber-cli/dictionary-command.swift`). Verify: `swift test --filter 'DictionaryCLIWriteTests|DictionaryApplyReportTests'` fails before the code, then exits 0, and the apply tests prove the config bytes and the meeting row unchanged. In progress 2026-12-09, stage 2a: `apply` built with its four tests in `DictionaryApplyReportTests` (failing run `cannot find 'DictionaryApplyCommand' in scope`, passing run as in T007, four mutants caught); the tests compare the config bytes, the config files of the folder and the meeting row as JSON before and after. `import` and `export` are stage 2b's. Evidence: stage 2b red `cannot find type 'DictionaryImportCommand' in scope` and `cannot find type 'DictionaryExportCommand' in scope` (`scratch/runs.txt:64`), green `Test run with 27 tests in 2 suites passed` (`scratch/runs.txt:67`). Mutants `w-import-adjusted` and `w-export-exists` caught (`scratch/runs.txt:75`, `scratch/runs.txt:76`). The review fixes added `rv-import-once` and `rv-export-dry`, both caught (`scratch/runs.txt:94`, `scratch/runs.txt:99`). The apply test that compares the meeting row and the config failed on mutant `apply-meeting-transcript` (`scratch/runs.txt:51`).
<!-- agent: direct | deps: [T009] | touched-files: ["S/transcriber-cli/cli.swift", "S/transcriber-cli/README.md", "T/dictionary-cli-read-tests.swift"] -->
- [x] T010 Add the eight `transcriber-cli spec` entries with usage and examples. Add a dictionary section to the CLI README with the commands, the refusal codes and how to restore a backup (`$S/transcriber-cli/cli.swift`, `$S/transcriber-cli/README.md`). Verify: `swift test --filter 'TranscriberCLITests|DictionaryCLIReadTests'` exits 0 with the test that finds the eight `dictionary` names in `TranscriberCLI.specPayload()`, and `rg -c 'transcriber-cli dictionary' "$S/transcriber-cli/README.md"` prints 8 or more. Evidence: filter `Dictionary|TranscriberCLITests` printed `Test run with 193 tests in 16 suites passed after 1.870 seconds.` (`scratch/runs.txt:92`). The spec test failed on mutant `w-spec-entry` (`scratch/runs.txt:86`). `rg -c 'transcriber-cli dictionary' "$S/transcriber-cli/README.md"` printed `9` at closure. The built binary's `transcriber-cli spec` listed 8 dictionary entries, each with examples (`scratch/closure-checks.txt:66`).
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

<!-- agent: direct | deps: [T010] | touched-files: ["SK/scratch/runs.txt"] -->
- [x] T011 Run one mutant per behavior test of the five new suites: a one-line change in the code under test, a run, the revert and a `cmp` against the copy made before (`SK/scratch/runs.txt`). Verify: `scratch/runs.txt` lists each mutant with the test that failed on it. `cmp` is silent after each revert. No mutant survived. Evidence: 68 caught and 0 survived, as `19 caught, 0 survived` (`scratch/runs.txt:29`), `19 caught, 0 survived` (`scratch/runs.txt:53`), `18 caught, 0 survived` (`scratch/runs.txt:88`) and `12 caught, 0 survived` (`scratch/runs.txt:117`), each chain ending with `cmp` silent. At closure each of the 63 new test names of the five suites was found on a `mutant-p31: CAUGHT` line of `scratch/runs.txt` (63 of 63), and `grep -c SURVIV` printed `0`.
<!-- agent: direct | deps: [T011] | touched-files: ["SK/scratch/review.md"] -->
- [x] T012 Get an independent review from DeepSeek V4.1 Flash at max effort through cli-pi on `opencode-go/deepseek-v4.1-flash`. Read `.skilled/skills/cli-external-orchestration/cli-pi/SKILL.md` in the Skilled checkout first. Send a canary first, then small slices. Triage every finding against the code (`SK/scratch/review.md`). Verify: `scratch/review.md` holds the canary answer and one row per finding marked fixed, rejected with a reason or deferred. Each fix has its suite rerun on record. Evidence: canaries `READY` on every route (`scratch/review.md:8`). 20 findings in four slices, each fixed, rejected with a reason or deferred. Red run of the review tests `gate exit=1` with 13 issues, green run `Test run with 193 tests in 16 suites passed` (`scratch/review.md:55`, `scratch/review.md:56`). Deviation: the review ran on three routes, the `opencode-go` route of this task plus OpenScale through cli-pi and `deepseek-flash` through cli-mistral-vibe, on the operator's relayed instruction (`scratch/review.md:3`).
<!-- agent: direct | deps: [T012] | touched-files: ["scripts/fork.sh", "transcriber-app/fork/features.tsv", "transcriber-app/fork/markers.json", "transcriber-app/fork/conversion/fork-delta.txt", "transcriber-app/fork/README.md", "transcriber-app/feature-catalog/", "transcriber-app/manual-testing-playbook/", "references/cli-capabilities.md", "references/templates-and-vocabulary.md", "references/history-and-open-items.md"] -->
- [x] T013 Update the bookkeeping and docs: catalog entries, playbook scenarios, the skill references with the dry-run-then-yes rule, the five suites in `TEST_FILTERS`, one `features.tsv` row, one `markers.json` key, the `fork-delta.txt` lines, the fork README row and one dated history line (`scripts/fork.sh` and the files named). Verify: `rg -c 'Dictionary(CLIRead|CLIWrite|ConfigFile|ApplyReport|ExternalChange)Tests' scripts/fork.sh` prints 5, `python3 -I -m json.tool transcriber-app/fork/markers.json` exits 0, `rg -c 'transcriber-cli dictionary' references/cli-capabilities.md` prints a count above 0 and `rg -c 'cli-dictionary' transcriber-app/fork/features.tsv transcriber-app/fork/README.md` prints a count above 0 for each. Evidence: run at closure, `rg -c 'Dictionary(CLIRead|CLIWrite|ConfigFile|ApplyReport|ExternalChange)Tests' scripts/fork.sh` printed `5`, `python3 -I -m json.tool transcriber-app/fork/markers.json` exited 0, `rg -c 'transcriber-cli dictionary' references/cli-capabilities.md` printed `3`, and `rg -c 'cli-dictionary'` printed `transcriber-app/fork/features.tsv:1` and `transcriber-app/fork/README.md:2`. The dated history line is line 154 of `references/history-and-open-items.md` (`scratch/closure-checks.txt:58`).
<!-- agent: direct | deps: [T013] | touched-files: ["SK/scratch/gate.txt"] -->
- [x] T014 Run the whole gate, `names.sh`, the build and the checks from the final tree (`SK/scratch/gate.txt`). Verify: the gate exits 0 with the baseline count plus the new tests, `names.sh` prints `missing: 0`, `bash scripts/fork.sh build` ends with its `ok` line, `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app` prints `violations=0`, `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0`. `bash -n scripts/fork.sh` and `shellcheck scripts/fork.sh` exit 0. Evidence: run 2 printed `Test run with 1535 tests in 125 suites passed after 28.916 seconds.` and `gate exit=0` (`scratch/gate.txt:15`, log `/private/tmp/transcriber-cli/logs/p31-final-gate2.log`), 63 tests and 5 suites over the baseline of 1472 in 120. Run 1 failed only on the known P4 flake at `speaker-cross-process-tests.swift:68` (`scratch/gate.txt:9`). `names.sh` printed `baseline names: 1547 missing: 0 new: 284` (`scratch/gate.txt:17`). The build printed `ok ... Shortcuts metadata` and `build exit=0` (`/private/tmp/transcriber-cli/logs/p31-build.log:2428`). Checks: `violations=0` from the convention check, `entries=262 anchors=709 violations=0` from the catalog check, `scenarios=262 entries=262 violations=0` from the playbook check, and exit 0 from `bash -n` and shellcheck (`scratch/gate.txt:24`, `scratch/gate.txt:27`, `scratch/gate.txt:32`). The catalog check with `--features` reports one finding, `fork feature not named: agent-terminal`, a phase 2 row that is not P31's (`scratch/gate.txt:29`).
<!-- agent: direct | deps: [T014] | touched-files: ["SK/scratch/p31.patch", "SK/scratch/p31.files", "SK/scratch/p31.msg"] -->
- [ ] T015 Write the checkpoint patch of the whole phase, its file list and its commit message, then rebuild it in a scratch clone at the start commit and remove the clone (`SK/scratch/p31.patch`). Verify: `scratch/p31.patch`, `scratch/p31.files` and `scratch/p31.msg` exist. The clone with the patch applied has 0 of the listed files differing from the tree. The clone is gone afterwards. Not met as written: the three files exist (`p31.files` lists 107 paths) and the clone was removed. The patch was built against P4's end state (`02883c7`, then the phase 2 patch, then the P4 patch), not the bare start commit, because P31 started from that state. The proof printed `files=107 identical=106 differ=1` (`scratch/runs.txt:121`). The one differing file is `transcriber-app/fork/markers.json`, at its `agent-terminal` marker line, which another phase changed and which is not P31's. `git apply -R --check` exited 0. Superseded in the fixA lane on 2026-12-18 by ADR-005 in `decision-record.md`: 014-fork-model-switch deleted the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`), so no checkpoint patch of this phase can be produced or applied anymore. Stays unticked
<!-- agent: direct | deps: [T015] | touched-files: ["SK/implementation-summary.md", "SK/acceptance-criteria.md", "SK/tasks.md", "SK/goal.md"] -->
- [x] T016 Report: fill the evidence of each acceptance criterion, the implementation summary and the log, then report the source changed, the checks with their output, the open items (the `AGENTS.md` boundary of ADR-004 and any open question left) and the git state (`SK/implementation-summary.md`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "<absolute SK>" --strict` prints `RESULT: PASSED` and every row of `acceptance-criteria.md` is `Met` or names its blocker. Evidence: `validate.sh --strict` on this packet printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED` on 2026-12-09, after `repair-derived.cjs --apply` re-derived `graph-metadata.json` and `description.json`. Every row of `acceptance-criteria.md` is `Met` (15) or `Unmet` with its blocker named (AC-005, AC-011, AC-018). The phase report is written outside the repository, in the orchestrator's scratchpad as `report-cli-speaker-dictionary.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is `[x]`, superseded by a decision record or parked with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met` or `Superseded`. Closed in the fixA lane on 2026-12-18. T015 and its patch proof are superseded by ADR-005 in `decision-record.md`: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`), so T015 stays unticked with that note. CHK-022 was verified in the fixA lane on 2026-12-18: the start-line mutant ran and failed exactly `startBuildsTheDictionaryRelay`. The install, the in-app scenarios and the commit and push go-ahead remain the operator's
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Decision record**: See `decision-record.md`
<!-- /ANCHOR:cross-refs -->

---

## AI Execution Protocol

### Pre-Task Checklist

- Read the task line, the files it names and the decision it depends on in `decision-record.md`
- Check that every task it depends on is `[x]` and that the baseline of T001 is on file
- Confirm no test or command will read the operator's `config.json` or the Skilled Transcriber support folder
- Copy any file a mutant will touch before the mutant runs

### Execution Rules

| Rule | What it means here |
|------|--------------------|
| TASK-SEQ | Run tasks in id order. Only tasks marked `[P]` run side by side |
| TASK-SCOPE | Change only the files the task names. A needed file outside them is a deviation, recorded in `goal.md` section 4 before the edit |
| TASK-TEST-FIRST | A new suite fails before its code, and the red run is logged in `scratch/runs.txt` |
| TASK-VERIFY | A task turns `[x]` only after its Verify command printed the expected output, quoted on the task line |

### Status Reporting Format

One line per task in `goal.md` section 4: the task id, its state (`Done`, `In Progress` or `Blocked`) and the command output that proves it.

### Blocked Task Protocol

Mark the task `[B]` and name the blocker on its line. Stop the tasks that depend on it. Report the blocker with its evidence and a proposed next step. After three failed fixes of the same symptom, stop and report instead of trying a fourth.

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A failing gate blocks every later task. A blocked task is marked `[B]` with the blocker named on its line, and the phase does not close while one remains. Nothing installs in this phase.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] P4 has finished and its end state is the recorded baseline. Verify: `rg -c 'tests in .* suites' "$SK/scratch/baseline.txt"` prints 1. Evidence: printed `1` (T001), and `scratch/baseline.txt:4` reads `Test run with 1472 tests in 120 suites passed after 31.855 seconds.`
- [x] CHK-002 [P0] Open questions 1 to 5 of `spec.md` are decided. Verify: each of them carries a `Decision:` line in `spec.md` section 12, and `rg -c 'Decision:' "$SK/spec.md"` prints 5 or more. Evidence: printed `5` (`scratch/closure-checks.txt:3`).
- [x] CHK-003 [P1] The start commit is recorded. Verify: `rg -n 'Start commit \| Done' "$SK/goal.md"` prints one line that names a commit hash. Evidence: printed the `Start commit | Done` row naming `02883c7` (`scratch/closure-checks.txt:5`).
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds. Verify: `swift build --package-path transcriber-app/native` exits 0. Evidence: the debug `swift build` was not run on its own. The release SwiftPM build of the same package inside `bash scripts/fork.sh build` compiled `TranscriberCore`, `TranscriberApp` and `TranscriberCLI` and ended `build exit=0` (`/private/tmp/transcriber-cli/logs/p31-build.log:2428`), and the gate's test build compiled the debug package before `Test run with 1535 tests in 125 suites passed` (`scratch/gate.txt:15`).
- [x] CHK-011 [P0] The new files follow the conventions. Verify: `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app` prints `violations=0`. Evidence: `files=900 skipped=12`, `violations=0`, `exit=0` (`scratch/gate.txt:24`).
- [x] CHK-012 [P1] No absolute home path in the new files. Verify: `rg -n '/Users/' "$S/transcriber-core/dictionary-config-file.swift" "$S/transcriber-cli/dictionary-command.swift" "$S/native-app/dictionary-external-change-relay.swift"` prints nothing. Done 2026-12-09 at stage 2a: printed nothing, exit 1. Stage 2b adds to `dictionary-command.swift`, so it reruns. Evidence: rerun at closure after stage 2b and the review fixes printed nothing, `rg` exit 1 (`scratch/closure-checks.txt:51`).
- [x] CHK-013 [P1] There is one matcher. Verify: `rg -c 'func applyReporting' "$S/transcriber-core/custom-word-matcher.swift"` prints 1 and the body of `apply` calls it. Evidence: printed `1`, and the body of `apply` is `applyReporting(text: text, customWords: customWords).text` (`scratch/closure-checks.txt:7`).
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The five new suites pass. Verify: `swift test --filter 'DictionaryCLIReadTests|DictionaryCLIWriteTests|DictionaryConfigFileTests|DictionaryApplyReportTests|DictionaryExternalChangeTests'` exits 0. Evidence: the five suites are in `TEST_FILTERS` (`rg -c` printed `5` at closure), and the whole gate over that list printed `Test run with 1535 tests in 125 suites passed` and `gate exit=0` (`scratch/gate.txt:15`). The filter `Dictionary|TranscriberCLITests` printed `Test run with 193 tests in 16 suites passed` (`scratch/runs.txt:92`).
- [x] CHK-021 [P0] The whole gate passes with the new count. Verify: the gate exits 0, `names.sh` prints `missing: 0` and `scratch/gate.txt` holds the count. Evidence: `Test run with 1535 tests in 125 suites passed after 28.916 seconds.`, `gate exit=0` and `baseline names: 1547 missing: 0 new: 284` (`scratch/gate.txt:15`, `scratch/gate.txt:17`).
- [x] CHK-022 [P0] The relay is proven. Verify: with the relay start line removed, a test of `DictionaryExternalChangeTests` fails, logged in `scratch/runs.txt`. Stage 2a, 2026-12-09: the start line sits in `TranscriberController.start()`, which no test calls, so this check cannot run as written. The relay's apply disabled fails the central test (`scratch/runs.txt`, mutant relay-apply). Left open for the orchestrator to amend or accept. Not met: no mutant on the start line was run, because no test calls `TranscriberController.start()` (`scratch/runs.txt:53`). The relay itself is proven by mutant `relay-apply` (`scratch/runs.txt:34`), and the start line is covered by the build only. Cleared in the fixA lane on 2026-12-18: the new guard test `startBuildsTheDictionaryRelay` (`app/native/tests/transcriber-tests/dictionary-external-change-tests.swift:341-349`) reads the `start()` body of the controller source the test bundle sees, and the start-line mutant ran with the construction line deleted from a cache copy of `controller.swift`. `swift test --filter DictionaryExternalChangeTests` ran 11 tests and failed exactly on `startBuildsTheDictionaryRelay` at `dictionary-external-change-tests.swift:347`, the other ten passed, and the cache copy was restored identical to the lane afterwards. Log recorded in the fixA lane summary
- [x] CHK-023 [P1] Every behavior mutant is caught. Verify: `scratch/runs.txt` lists no surviving mutant. Evidence: 68 `mutant-p31: CAUGHT` lines and `0 survived` in each chain (`scratch/runs.txt:29`, `scratch/runs.txt:53`, `scratch/runs.txt:88`, `scratch/runs.txt:117`). `grep -c SURVIV` printed `0` at closure.
- [x] CHK-024 [P1] Each edge case of `spec.md` section 8 has a test. Verify: `scratch/runs.txt` names the test for each edge case line. Not met at closure on 2026-12-09: `scratch/runs.txt` names a test for the blank word, the empty text, the absent key, the malformed result, the duplicate key, the threshold refusal, the import clamp and both failure codes (`scratch/runs.txt:21`, `scratch/runs.txt:22`, `scratch/runs.txt:52`, `scratch/runs.txt:70`, `scratch/runs.txt:73`, `scratch/runs.txt:76`, `scratch/runs.txt:83`). The 500-word add is tested by "add takes many words in one write ..." (`transcriber-app/native/tests/transcriber-tests/dictionary-cli-write-tests.swift:133`), which `scratch/runs.txt` names but does not tie to the edge case. Cleared in the fixA lane on 2026-12-18: the last gap, "an empty dictionary lists zero words with a total of 0", now has `listEmptyDictionary` in `app/native/tests/transcriber-tests/dictionary-cli-read-tests.swift:276`, which passed in the fixA gate run of 2026-12-18
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The config file and each backup keep mode 0600. Verify: the mode test of `DictionaryConfigFileTests` passes and fails on a mutant that drops the `setAttributes` call. Evidence: "the file keeps mode 0600 after a write, and so does its backup" passes and failed on mutant `file-mode` (`scratch/closure-checks.txt:60`, `scratch/runs.txt:17`). There is no `setAttributes` call. The mode comes from `open(..., O_CREAT | O_EXCL, 0600)`, so the mutant changed that `0o600` instead (`scratch/state.md:59`).
- [x] CHK-031 [P0] No output holds another config key or a credential. Verify: the sentinel test of `DictionaryCLIReadTests` passes with sentinel values in other keys of the fixture config. Done 2026-12-09 for the read commands: "no read command prints another config key or its value" passed in the 175-test run and failed on a mutant that put the file's bytes in `countLabel`. The write commands of stage 2b need the same check. Evidence: "no write command prints another config key or its value" passes and failed on mutant `w-sentinel` with 30 issues (`scratch/runs.txt:84`).
- [x] CHK-032 [P0] No test reads the operator's settings. Verify: `rg -n 'Application Support' "$T"/dictionary-*-tests.swift` prints nothing. Done 2026-12-09: printed nothing, exit 1, over every `dictionary-*-tests.swift`, which holds the four new test files of stages 1 and 2a. Stage 2b's write tests rerun it. Evidence: rerun at closure over all five new test files printed nothing, `rg` exit 1 (`scratch/closure-checks.txt:49`).
- [x] CHK-033 [P1] A refused write leaves the file as it was. Verify: the refusal tests compare the config bytes before and after for `config_changed`, a decode failure and a bad threshold. Evidence: the decode refusal and the threshold refusal compare the config bytes with the original (`transcriber-app/native/tests/transcriber-tests/dictionary-config-file-tests.swift:198`, `transcriber-app/native/tests/transcriber-tests/dictionary-config-file-tests.swift:274`). The `config_changed` test expects the other writer's bytes untouched and only `config.json` in the folder, so no backup stays (`transcriber-app/native/tests/transcriber-tests/dictionary-config-file-tests.swift:179`). Mutants `compare-swap`, `decode-check` and `threshold-percent` were caught (`scratch/runs.txt:20`, `scratch/runs.txt:21`, `scratch/runs.txt:25`).
- [x] CHK-034 [P0] No added line holds meeting content, a colleague name or an email address, because this repository is public. Verify: `git diff <start> | rg '^\+' | rg -c '[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]'` prints 0, and the added lines are read for names. Evidence: the email count against P4's end state printed `0` (`scratch/closure-checks.txt:13`). At closure the capitalized words of the 5726 added lines of `scratch/p31.patch` that are not in `/usr/share/dict/words` were listed and read: invented test words (`Zentrabox`, `Quellmark`, `Varnholt`, `Quorvantis` and the like), code words and `Kubernetes`. The string literals hold one speaker label, `Ada Synthetic`, a made-up fixture. No meeting content or colleague name was found. This is a read of word lists, not of every line.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] The CLI README and the skill reference name the commands. Verify: `rg -c 'dictionary apply' "$S/transcriber-cli/README.md" references/cli-capabilities.md` prints a count above 0 for each. Evidence: `references/cli-capabilities.md:2` and `README.md:1` (`scratch/closure-checks.txt:25`).
- [x] CHK-041 [P1] The skill reference states the rule of ADR-004. Verify: `rg -n -- '--dry-run' references/cli-capabilities.md` prints a line in the dictionary section that also names the operator's yes. Evidence: line 155, under `## 6. DICTIONARY` at line 149, reads `A write only on the operator's yes for that change. Run --dry-run first` (`references/cli-capabilities.md:155`, `scratch/closure-checks.txt:30`).
- [x] CHK-042 [P1] The fork README and `features.tsv` hold the phase. Verify: `rg -c 'cli-dictionary' transcriber-app/fork/README.md transcriber-app/fork/features.tsv` prints a count above 0 for each. Evidence: rerun at closure printed `transcriber-app/fork/features.tsv:1` and `transcriber-app/fork/README.md:2` (`scratch/closure-checks.txt:32` holds the earlier `1` and `1`).
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] New files sit in `transcriber-core/`, `native-app/`, `transcriber-cli/` and `transcriber-tests/` with kebab-case names. Verify: `git status --short | rg 'dictionary-' | rg -c '[A-Z]'` prints 0. Evidence: the command as written printed `6`, because it counts the status letters `M` and `D` as capitals. Over the paths alone it prints nothing, so 0 paths hold a capital (`scratch/closure-checks.txt:56`). Rerun at closure over the paths alone: `rg` exit 1.
- [x] CHK-051 [P1] Task-created output is gone: no scratch clone and no mutant copy remain. Verify: `git status --short` lists only the files of `scratch/p31.files` and this packet. Evidence: at closure `git status --short` listed 186 paths. All 107 paths of `scratch/p31.files` are among them. The other 79 are not P31's: uncommitted work of other phases in the same tree (the speaker files of P4, the Agent terminal files of phase 2, `Package.swift` and `Package.resolved`, which equal P4's end state per CHK-131, and `specs/system/014-competitor-research/`). This packet is gitignored (`.gitignore:28`), so it does not show. `git status --short --ignored` shows no `.bak`, `.orig`, `mutant` or `clone` path, and `/private/tmp/transcriber-cli` holds no `.git` folder, so no clone remains. Copies made before the mutant chains stay outside the repo under `/private/tmp/transcriber-cli/logs/`. The last of them, `mutant-orig.bak`, is byte-identical to the tree's `dictionary-config-file.swift`, so no mutated copy is left.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 13 | 13/13 |
| P1 Items | 21 | 21/21 |
| P2 Items | 5 | 5/5 |

**Verification Date**: 2026-12-18. CHK-022 was verified in the fixA lane on 2026-12-18 with the start-line mutant, which failed exactly `startBuildsTheDictionaryRelay` while the other ten relay tests passed, and CHK-024 with `listEmptyDictionary`
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:arch-verify -->
## L3+: Architecture Verification

- [x] CHK-100 [P0] The four decisions are recorded. Verify: `rg -c '^## ADR-' "$SK/decision-record.md"` prints 4. Evidence: printed `4` (`scratch/closure-checks.txt:17`).
- [x] CHK-101 [P1] Every ADR has a status. Verify: `rg -c '\*\*Status\*\* \| Accepted' "$SK/decision-record.md"` prints 4. Evidence: printed `4` (`scratch/closure-checks.txt:19`).
- [x] CHK-102 [P1] Alternatives carry their reasons. Verify: each ADR of `decision-record.md` has an Alternatives Considered table with a Cons cell per row. Evidence: read at closure, each of the four tables fills its Cons cell in every row (`decision-record.md:79`, `decision-record.md:193`, `decision-record.md:299`, `decision-record.md:399`).
- [x] CHK-103 [P2] No dictionary format changes, so no migration is needed. Verify: `git diff <start> -- "$S/transcriber-core/custom-word-matcher.swift" | rg -c 'CodingKeys|case .* = "'` prints 0. Evidence: printed `0` against P4's end state, this phase's start (`scratch/closure-checks.txt:21`).
<!-- /ANCHOR:arch-verify -->

---

<!-- ANCHOR:perf-verify -->
## L3+: Performance Verification

- [x] CHK-110 [P1] NFR-P01 holds. Verify: `/usr/bin/time -p` around `transcriber-cli dictionary list` on a 500-word fixture support folder prints `real` below 1.0. Evidence: the staged `transcriber-cli` printed `real 0.02` in three runs out of three on 500 invented words, with `total: 500` in the payload (`scratch/closure-checks.txt:61`).
- [x] CHK-111 [P1] NFR-P02 holds. Verify: the write test with no Skilled Transcriber process injected returns without the 1.5 s wait. Evidence: the test at `dictionary-cli-write-tests.swift:98` expects `probe.waits.isEmpty` at line 112, and the running case expects `[1.5]` at line 393 (`scratch/closure-checks.txt:59`). Mutant `w-settle-closed` was caught (`scratch/runs.txt:85`).
<!-- /ANCHOR:perf-verify -->

---

<!-- ANCHOR:deploy-ready -->
## L3+: Deployment Readiness

- [x] CHK-120 [P0] The restore of plan section 7 works. Verify: a test copies a backup over a fixture config and `dictionary list` then shows the words from before the write. Evidence: "a backup copied over config.json brings back the words from before the write" copies the backup and runs `DictionaryListCommand` (`transcriber-app/native/tests/transcriber-tests/dictionary-cli-write-tests.swift:489`), passes in the final gate and failed on mutant `w-backup-path` (`scratch/runs.txt:71`).
- [x] CHK-121 [P1] The staged build carries the phase. Verify: `bash scripts/fork.sh build` ends with its `ok` line and finds the new marker. Evidence: `ok ... fork markers, Shortcuts metadata` and `build exit=0` (`/private/tmp/transcriber-cli/logs/p31-build.log:2428`). The marker string "Skilled Transcriber saved its own copy of the dictionary over this change" is in `Contents/MacOS/transcriber-cli` of the staged app (`scratch/closure-checks.txt:62`).
- [x] CHK-123 [P1] The restore steps are written for the operator. Verify: `rg -n 'config-backup' "$S/transcriber-cli/README.md"` prints a line in the dictionary section. Evidence: lines 107, 122 and 125 of the CLI README, the last a `cp` of a `config-backup-*.json` over `config.json` (`scratch/closure-checks.txt:35`).
- [x] CHK-124 [P2] Nothing installs in this phase. Verify: the report and `scratch/runs.txt` name no `fork.sh install` run. Evidence: `rg -n 'install' scratch/runs.txt` printed nothing at closure (`rg` exit 1), and the build note says "Nothing was installed" (`scratch/closure-checks.txt:62`). The build's own `Installed .../stage/Skilled Transcriber.app` line is the staging copy of `fork.sh build`.
<!-- /ANCHOR:deploy-ready -->

---

<!-- ANCHOR:compliance-verify -->
## L3+: Compliance Verification

- [x] CHK-130 [P1] The external review is done and triaged. Verify: `scratch/review.md` has no finding without a decision. Evidence: every row of the four slice tables carries a verdict and an action, fixed, rejected with a reason or deferred (`scratch/review.md:14`, `scratch/review.md:25`, `scratch/review.md:35`, `scratch/review.md:44`).
- [x] CHK-131 [P1] No new dependency. Verify: `git diff <start> -- transcriber-app/native/Package.swift transcriber-app/native/Package.resolved` prints nothing. Evidence: both files compared with P4's end state, this phase's start: `identical (cmp silent)` (`scratch/closure-checks.txt:23`).
- [x] CHK-133 [P2] Backups stay in the support folder. Verify: the backup test of `DictionaryConfigFileTests` finds the backup beside `config.json` and nowhere else in the temporary root. Evidence: the test expects the backup's folder to be the temporary root and the root to hold only `config.json` and the backup (`transcriber-app/native/tests/transcriber-tests/dictionary-config-file-tests.swift:144`, `transcriber-app/native/tests/transcriber-tests/dictionary-config-file-tests.swift:147`). Mutant `backup-bytes` was caught (`scratch/runs.txt:18`).
<!-- /ANCHOR:compliance-verify -->

---

<!-- ANCHOR:docs-verify -->
## L3+: Documentation Verification

- [x] CHK-140 [P1] The packet docs agree on the suites. Verify: `rg -c 'DictionaryExternalChangeTests' "$SK/spec.md" "$SK/plan.md" "$SK/tasks.md" "$SK/acceptance-criteria.md"` prints a count above 0 for each. Evidence: `spec.md:2`, `acceptance-criteria.md:1`, `plan.md:4` and `tasks.md:4` (`scratch/closure-checks.txt:39`).
- [x] CHK-141 [P1] `transcriber-cli spec` documents every new command. Verify: each of the eight entries has a usage and at least one example, checked by the spec test of `DictionaryCLIReadTests`. Evidence: "transcriber-cli spec lists the eight dictionary commands, each with its usage and an example, and every write names --dry-run" passes and failed on mutant `w-spec-entry` (`scratch/runs.txt:86`). The built binary listed the 8 entries with examples (`scratch/closure-checks.txt:66`).
- [x] CHK-142 [P2] The catalog and the playbook cover the commands. Verify: `check_catalog_anchors.py` and `check_playbook_scenarios.py` print `violations=0` and `rg -l 'transcriber-cli dictionary' transcriber-app/feature-catalog transcriber-app/manual-testing-playbook` lists a file in each. Evidence: `entries=262 anchors=709 violations=0` and `scenarios=262 entries=262 violations=0` (`scratch/gate.txt:27`, `scratch/gate.txt:32`). Rerun at closure, `rg -l` listed the 8 `dictionary-*.md` files of `feature-catalog/command-line/` and the 8 of `manual-testing-playbook/command-line/`.
- [x] CHK-143 [P2] The history holds the phase. Verify: `rg -n 'cli-dictionary|transcriber-cli dictionary' references/history-and-open-items.md` prints one dated line. Evidence: the dated line 154, beside open items 3 and 4 at lines 38 and 39, which are not history lines (`scratch/closure-checks.txt:58`, `references/history-and-open-items.md:154`).
<!-- /ANCHOR:docs-verify -->

---

<!-- ANCHOR:sign-off -->
## L3+: Sign-Off

| Approver | Role | Status | Date |
|----------|------|--------|------|
| Operator | Approves the commit and push of this phase | [ ] Approved | |
<!-- /ANCHOR:sign-off -->
