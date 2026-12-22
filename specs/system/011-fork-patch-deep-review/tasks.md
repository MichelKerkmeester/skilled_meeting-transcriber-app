---
title: "Tasks: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "fork patch deep review tasks"
  - "fork patch review fix tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008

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

T001 to T008 are the review run and are done. T009 onward is the fix phase.

Run every command from the system folder. Paste the block below into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `transcriber-app/` changes only when `apply_fixes` applies the delta.

Rules for the fix phase:

- **One owner per file.** The Executor Split in `plan.md` names the owner of every file. A workstream never edits a file of another one.
- **Executors write, the main session runs.** A dispatched executor edits files in `$A` or the three files of WS-G and reports. It never runs `swift`, `gate`, `fork.sh`, `git commit` or `git add`. The main session runs every gate, one at a time, because all of them share one cache.
- **Dispatch.** Read the `SKILL.md` of `cli-pi` or `cli-mistral-vibe` under `.skilled/skills/cli-external-orchestration/` before the first prompt. `cli-pi` runs `llmgateway/deepseek-v4.1-flash-1017` at max and is read with `--mode json`, because an answer cut at the output cap comes back empty with exit 0. `cli-mistral-vibe` runs `deepseek-flash`. One workstream per dispatch. Each prompt carries the workstream's Design Contract block from `plan.md` word for word and ends with the line `END OF EDITS`.
- **Red before green.** Wave 1 writes the tests, and a stub with the old behavior where a test needs a new symbol. Wave 2 writes the fix. No fix line lands before T024 has recorded the red run.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints the failure lines, the result line and `gate exit=<code>`. Never print that log whole. A passing gate reads `Test run with <N> tests in <M> suites passed` and then `gate exit=0`, with the N the task names. A filter that selects nothing also exits 0, with `0 tests`. A third argument is a pattern of tests to skip. A test process that a signal ends gives `gate exit=1`, no result line and a line with `unexpected signal code`.
- **Warnings are compared as sets.** `new_warnings` prints every warning of the last gate that the baseline log of T013 does not hold, with line numbers left out. It is valid only when the baseline log compiled the files, which T013 checks.
- **A mutant is a scratch edit in `$A`.** Make the one change, run the named gate against the clone, expect a failure of the named test, then run `ag checkout -- .` and confirm that `ag status --porcelain` prints nothing. Write one line per mutant into `scratch/mutants.txt`.
- **Never do these.** Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`. Never run `transcriber-cli` against the real library. Never create, remove or replace the links `.skilled`, `.opencode`, `.pi` and `.vibe`. Never print a process environment. A test that needs a database or a support folder builds a throwaway one in a temp folder.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, or a helper prints an error, mark the task `[B]` with the output and stop.
- **The commit waits.** T048 runs only after the operator's go-ahead for this phase.

```bash
S=transcriber-app/native/TranscriberNative/Sources
T=transcriber-app/native/TranscriberNative/Tests/TranscriberTests
C="$HOME/Library/Caches/transcriber-fork"
A="$C/author/src"
K=specs/system/011-fork-patch-deep-review

ag() {
  git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost "$@"
}

author_clone() {
  rm -rf "$C/author"
  git clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$A"
  for p in transcriber-app/fork/patches/*.patch
  do
    git -C "$A" apply --3way "$PWD/$p" && ag add -A && ag commit -qm "$(basename "$p" .patch)"
  done
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/TranscriberNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/TranscriberNative" --scratch-path "$C/spm/test" --filter "$1" ${3:+"--skip=$3"} > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after|unexpected signal code' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

warn_set() {
  grep 'warning:' "$1" | sed -E 's/:[0-9]+:[0-9]+: /: /' | sort -u
}

new_warnings() {
  warn_set "$C/gate-baseline.log" > "$C/warn-baseline.txt"
  warn_set "$C/gate-last.log" | comm -13 "$C/warn-baseline.txt" -
}

fix_commit() {
  fix_target="$(ag log --format=%H --grep="^$1\$" -1)"
  if [ -z "$fix_target" ]
  then
    echo "fix_commit: the clone has no commit named $1" >&2
    return 1
  fi
  shift
  ag add -- "$@" && ag commit -q --fixup="$fix_target"
}

restack_patches() {
  if [ -n "$(ag status --porcelain)" ]
  then
    echo "restack_patches: the clone holds uncommitted work" >&2
    return 1
  fi
  ag tag -f pre-restack > /dev/null
  want_tree="$(ag rev-parse 'HEAD^{tree}')"
  root="$(ag rev-list HEAD | tail -n 1)"
  ag -c sequence.editor=true rebase -q -i --autosquash "$root" || return 1
  if [ "$(ag rev-parse 'HEAD^{tree}')" != "$want_tree" ]
  then
    echo "restack_patches: the tree changed during the restack" >&2
    return 1
  fi
  if [ "$(ag log --format=%s "$root..HEAD" | grep -c '^fixup!')" -ne 0 ]
  then
    echo "restack_patches: a fixup commit is left" >&2
    return 1
  fi
  for c in $(ag rev-list --reverse "$root..HEAD")
  do
    ag diff --full-index "$c^" "$c" > "transcriber-app/fork/patches/$(ag log -1 --format=%s "$c").patch" || return 1
  done
}

apply_fixes() {
  ag diff --full-index pre-fix HEAD > "$C/fix-delta.patch" &&
    git apply --directory=transcriber-app --check "$C/fix-delta.patch" &&
    git apply --directory=transcriber-app "$C/fix-delta.patch"
}

tree_ok() {
  diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok
}
```

`fix_commit <patch name without .patch> <paths in the clone>` commits those paths as a fixup of that patch. `restack_patches` folds every fixup into its patch, refuses when the final tree moved and writes all patch files again from the clone. `apply_fixes` brings the tree to the clone's state through one generated delta. The tag `pre-fix` is set in T012. `restack_patches` sets the tag `pre-restack` before it rebases. When the rebase stops, run `ag rebase --abort`. `ag reset --hard pre-restack` returns the clone to the fixups. No patch file is written before every check of the function has passed.

The final review rehearsed these functions on 2026-12-05 in a scratch clone of the pinned tag with all nine patch files and seven fixups shaped like the planned ones. The rebase ended clean with ten commits in the old order, `0001`, `0002` and `0009` came out byte for byte the same, `0003` to `0008` changed and a fresh clone built from the nine new files had the tree of the restacked tip.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

Review run, done:

- [x] T001 Snapshot `git status` of both repositories and confirm the links (`.skilled`, `.opencode`, `.pi`, `.vibe`). Verify: `ls -d .skilled .opencode .pi .vibe` lists all four.
- [x] T002 Scaffold this packet and write `goal.md` (`goal.md`). Verify: the goal checker prints `PASSED`.

Fix phase:

- [ ] T009 Confirm that phase 007 of packet 010 is committed and the tree is clean (`transcriber-app/`, `scripts/fork.sh`). Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0 and `git log --oneline -- transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch | wc -l` prints 1 or more. If not, mark `[B]` and stop, because the shared tree may hold only one uncommitted change set.
- [ ] T010 Put goal amendments A, B, C and D from `plan.md` to the operator in one question, then apply each approved one through `/create:goal` with the operation `amend`. For B, first add step 6 to the PATCH AUTHORING PROCEDURE of the parent `spec.md`, as `plan.md` words it (`goal.md`, `../010-app-fork-improvements/goal.md`, `../010-app-fork-improvements/spec.md`, `../010-app-fork-improvements/005-chime-detection-calendar-window/goal.md`, `../010-app-fork-improvements/006-summary-language-length-guard/goal.md`). Verify: `grep -c 'A review fix adds no patch' specs/system/010-app-fork-improvements/goal.md` prints 1, `grep -c 'To change a committed patch' specs/system/010-app-fork-improvements/spec.md` prints 1 and `grep -c 'fix the one P1' $K/goal.md` prints 1. With D, `grep -c 'counts inside the cap' specs/system/010-app-fork-improvements/006-summary-language-length-guard/goal.md` prints 1. Write the operator's answer on C and D into `scratch/baseline.txt`. Without A and B, mark `[B]` and stop. Without D, skip T022 and T030 and the 0008 row of T033.
- [ ] T011 Record the starting state (`scratch/status-before.txt`, `scratch/restack-ledger.txt`). Verify: `git status --short > $K/scratch/status-before.txt` runs, and `shasum -a 256 transcriber-app/fork/patches/*.patch > $K/scratch/restack-ledger.txt && wc -l < $K/scratch/restack-ledger.txt` prints 9.
- [ ] T012 Rebuild the authoring clone, tag its tip and confirm that it equals the tree (`$A`). Verify: the last line of `author_clone && test "$(ag rev-list --count HEAD)" -eq 10 && ag tag pre-fix && tree_ok` reads `tree-ok`. Before it git prints one `Applied patch to` line per changed file and one `Falling back to direct application...` line per file a patch creates. Any line with `error`, `conflict` or `does not apply` is a failure.
- [ ] T013 Record the whole-list baseline from the tree (`scratch/baseline.txt`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. Write the test count and the suite count into `scratch/baseline.txt`. Then take the warning baseline from the fresh clone, whose file times force a compile of every file: `gate "$(gate_list)" "$A" && cp "$C/gate-last.log" "$C/gate-baseline.log"` ends in `passed` with the same test count. `for f in MeetingHookRunner TranscriberController TranscriberCLI CustomWordDictionary MeetingSummaryClient MeetingTemplateFileOperations SettingsView; do grep -q "Compiling .*$f.swift" "$C/gate-baseline.log" || echo "$f"; done` prints nothing. If it prints a name, the baseline did not compile that file: mark `[B]`.
- [ ] T014 Measure what the filter `ModelsTests` selects, to decide G2 (`scratch/baseline.txt`). Verify: `gate 'ModelsTests' "$A"` prints a result line. The clone equals the tree and is the last build, so nothing compiles twice. Write its test count into `scratch/baseline.txt` with the decision: a count above 0 means G2 adds `ModelsTests`, a count of 0 means G2 adds the four suite names of the Design Contract. In that case run `gate '<name>' "$A"` for each name and keep it only when the run ends in `passed` with one test or more.
- [ ] T015 Confirm the anchors by their text and settle the three unknowns of `plan.md` (`$S`, `$T`). Verify: `grep -c 'readToEnd()' $S/TranscriberApp/MeetingHookRunner.swift` prints 1, `grep -c 'private var autoRecordedCalendarEventIDs' $S/TranscriberApp/TranscriberController.swift` prints 1, `grep -c 'configStore.save(config)' $S/TranscriberApp/TranscriberController.swift` prints 6, `grep -c 'func preservesExplicitEmptyReplacement' $T/CustomWordDictionaryTests.swift` prints 1 and `grep -n 'fileExists(atPath: context.databaseURL.path)' $S/TranscriberCLI/TranscriberCLI.swift | wc -l` prints 1. Write into `scratch/baseline.txt` whether a test can drive `summarize` with a stubbed backend and whether a testing seam can make `isMeetingRecording()` true, each with the file and line that shows it.
- [ ] T016 Seam, main session: make `updateConfig` return the save result and commit it as a fixup of patch 0004 (`$S/TranscriberApp/TranscriberController.swift`). Verify: `grep -c 'return configStore.save(config)\|let saved = configStore.save(config)' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1, `gate 'DictionaryFileOperationsTests|MeetingTemplateFileOperationsTests' "$A"` ends in `passed` with `gate exit=0`, `new_warnings | wc -l` prints 0, so none of the 192 call sites gained an unused result warning, and `fix_commit 0004-dictionary-threshold-and-import-diagnostics native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift && ag status --porcelain | wc -l` prints 0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

Review run, done:

- [x] T003 Run the fan-out review with four lineages (`review/`). Verify: `review/orchestration-summary.json` lists four lineages with five iterations each.
- [x] T004 Rerun any failed or empty lineage iteration on the other executor (`review/lineages/`). Verify: no lineage reports fewer than five iterations.
- [x] T005 Merge the lineages and compile the report (`review/review-report.md`). Verify: the report names a verdict and the merged counts.

Fix phase, wave 1: failing tests and stubs. Dispatch T017 to T023 together.

- [ ] T017 [P] WS-A on `cli-pi` gateway: write the five hook tests and the `details` assertion in one integration test, with a stub `groupKillTarget` that returns `pid`. The five upstream runner tests stay as they are (`$T/MeetingHookRunnerTests.swift`, `$T/MeetingHookIntegrationTests.swift`, `$S/TranscriberApp/MeetingHookRunner.swift`). Verify: `grep -c 'backgroundChildDoesNotBlockTheOutcomeLine\|timeoutKillsTheHookProcessGroup\|groupKillTargetsOnlyAGroupTheHookLeads\|hookThatNeverReadsStdinStillTimesOut\|hookThatClosesStdinStillLogsItsExitStatus' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingHookRunnerTests.swift"` prints 5.
- [ ] T018 [P] WS-B on `cli-mistral-vibe`: write `mergeKeepsTheExistingReplacement` and `importReportsAFailedSave`. No existing test changes (`$T/CustomWordDictionaryTests.swift`, `$T/DictionaryFileOperationsTests.swift`). Verify: the same grep for the two names over both files in `$A` prints 2 in total.
- [ ] T019 [P] WS-C on `cli-mistral-vibe`: write `meetingsSearchReportsAMissingDatabase` and add the source check to `folderListUsesChronologicalIndex` (`$T/TranscriberCLITests.swift`, `$T/ForkQueryPlanTests.swift`). Verify: `grep -c 'meetingsSearchReportsAMissingDatabase' "$A/native/TranscriberNative/Tests/TranscriberTests/TranscriberCLITests.swift"` prints 1 and `grep -c '#filePath' "$A/native/TranscriberNative/Tests/TranscriberTests/ForkQueryPlanTests.swift"` prints 1 or more.
- [ ] T020 [P] WS-D on `cli-pi` gateway: write the four template tests, with `updatedNames` added to `MergeResult` as a stub that stays empty and the return type of `importTemplates` made optional while it still always returns the task. The existing tests of the file unwrap that task. `importTemplatesReportsCounts` keeps its old message until T028 (`$T/CustomMeetingTemplateCodecTests.swift`, `$T/MeetingTemplateFileOperationsTests.swift`, `$S/TranscriberCore/CustomMeetingTemplateCodec.swift`, `$S/TranscriberApp/MeetingTemplateFileOperations.swift`). Verify: the grep for `mergeReportsTheNamesItReplaced`, `importNamesTheReplacedTemplates`, `secondImportWhileOneRunsIsRefused` and `templateImportReportsAFailedSave` over both test files in `$A` prints 4 in total.
- [ ] T021 [P] WS-E on `cli-pi` gateway: write `runningRecordingMarksLateEventsHandled`, with `markLateAutoRecordEventsHandled(now:)` as an empty stub beside the unchanged marking lines and the set made `private(set)` (`$T/MeetingNotificationControllerTests.swift`, `$S/TranscriberApp/TranscriberController.swift`). Verify: `grep -c 'runningRecordingMarksLateEventsHandled' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingNotificationControllerTests.swift"` prints 1.
- [ ] T022 [P] Only after goal amendment D. WS-F on `cli-mistral-vibe`: write `cappedTranscriptNeverExceedsTheCap`, `markerNamesTheCharactersNotSent` and `cappedSummaryEndsWithANotice`. When T015 found a way to drive `summarize`, also write `summarizeEndsCappedNotesWithTheNotice`. Write them with `transcriptCap` as a stub that wraps today's `cappedTranscript` and returns 0 as the omitted count and `notesWithCapNotice` as a stub that returns the notes (`$T/MeetingSummaryClientTests.swift`, `$S/TranscriberApp/MeetingSummaryClient.swift`). Verify: the grep for the three names in `$A` prints 3.
- [ ] T023 [P] WS-G on `cli-mistral-vibe`: write the harness with its checks for G1, G3 and G4, before any edit of `scripts/fork.sh` (`scratch/forksh-harness.sh`). Verify: `grep -c 'source <(' $K/scratch/forksh-harness.sh` prints 0, `bash -n $K/scratch/forksh-harness.sh && shellcheck $K/scratch/forksh-harness.sh` prints nothing and `bash $K/scratch/forksh-harness.sh 2>&1 | grep -c '^ok'` prints 0.
- [ ] T024 Main session: prove the red state in two runs (`scratch/red.txt`). Run 1 skips the two stdin tests, because a signal 13 would hide every other result: `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests|CustomWordDictionaryTests|DictionaryFileOperationsTests|TranscriberCLITests|ForkQueryPlanTests|CustomMeetingTemplateCodecTests|MeetingTemplateFileOperationsTests|MeetingNotificationControllerTests|MeetingSummaryClientTests' "$A" 'hookThatNeverReadsStdinStillTimesOut|hookThatClosesStdinStillLogsItsExitStatus'` prints a result line that ends in `failed` and `gate exit=1`. Run 2 is `gate 'hookThatNeverReadsStdinStillTimesOut|hookThatClosesStdinStillLogsItsExitStatus' "$A"`: it prints `gate exit=1`, with both tests failed or with `unexpected signal code 13` and no result line. Write the display string of every failing test of run 1 and the way run 2 ended into `scratch/red.txt`. Each planned test of T017 to T022 is red, except the source check of F-022 and the `details` assertion of F-008, which pass at once and are proven by mutants M14 and M8 in T034. No test of before this phase is in the list. A compile error is not a red state: send it back to its workstream and run the gate again.

Fix phase, wave 2: the fixes. Dispatch T025 to T031 together.

- [ ] T025 [P] WS-A on `cli-pi` gateway: build the Design Contract of WS-A (`$S/TranscriberApp/MeetingHookRunner.swift`). Verify: `grep -c 'readToEnd()' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 0 and `grep -c 'F_SETNOSIGPIPE\|func groupKillTarget\|stderrDrainSeconds' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingHookRunner.swift"` prints 3 or more.
- [ ] T026 [P] WS-B on `cli-mistral-vibe`: build the Design Contract of WS-B (`$S/TranscriberCore/CustomWordDictionary.swift`, `$S/TranscriberApp/DictionaryFileOperations.swift`). Verify: `grep -c 'Could not save the imported dictionary to config.json' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryFileOperations.swift"` prints 1.
- [ ] T027 [P] WS-C on `cli-mistral-vibe`: build the Design Contract of WS-C (`$S/TranscriberCLI/TranscriberCLI.swift`). Verify: `grep -c 'No Skilled Transcriber database exists at' "$A/native/TranscriberNative/Sources/TranscriberCLI/TranscriberCLI.swift"` prints 1.
- [ ] T028 [P] WS-D on `cli-pi` gateway: build the Design Contract of WS-D and move `importTemplatesReportsCounts` to the new message (`$S/TranscriberCore/CustomMeetingTemplateCodec.swift`, `$S/TranscriberApp/MeetingTemplateFileOperations.swift`, `$T/MeetingTemplateFileOperationsTests.swift`). Verify: `grep -c 'Replaced the prompt or icon of\|Could not save the imported templates to config.json' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingTemplateFileOperations.swift"` prints 2.
- [ ] T029 [P] WS-E on `cli-pi` gateway: move the marking lines into `markLateAutoRecordEventsHandled(now:)` (`$S/TranscriberApp/TranscriberController.swift`). Verify: `grep -c 'markLateAutoRecordEventsHandled' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 2 and `grep -c 'autoRecordedCalendarEventIDs.formUnion' "$A/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift"` prints 1.
- [ ] T030 [P] Only after goal amendment D. WS-F on `cli-mistral-vibe`: build the Design Contract of WS-F and move `transcriptCapKeepsHeadAndTail`, `transcriptAtCapIsUnchanged` and `transcriptCapBelowTwoHundredIsRaised` to the new counts (`$S/TranscriberApp/MeetingSummaryClient.swift`, `$T/MeetingSummaryClientTests.swift`). Verify: `grep -c 'minimumTranscriptCap\|func transcriptCap\|func notesWithCapNotice' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingSummaryClient.swift"` prints 3 or more.
- [ ] T031 [P] WS-G on `cli-mistral-vibe`: build G1 to G4 of the Design Contract (`scripts/fork.sh`, `transcriber-app/fork/markers.json`). Verify: `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing, `grep -c 'swap_tree\|verify_markers' scripts/fork.sh` prints 4 or more, `grep -c 'rm -rf "${APP_SRC}"' scripts/fork.sh` prints 0 and `grep -c 'usage: fork.sh status | repin \[latest|<tag>\] \[--no-test\] | build | install' scripts/fork.sh` prints 1, so no command was added. For each marker, `grep -lF '<marker>' transcriber-app/fork/patches/*.patch | wc -l` prints 1.
- [ ] T032 Main session: prove the green state on the clone and in the harness (`$A`, `scratch/forksh-harness.sh`). Verify: the gate of T024, run once with no skip argument, prints a result line that ends in `passed` and `gate exit=0`, with the count of those ten suites at T013 plus the new tests. `new_warnings | wc -l` prints 0. `bash $K/scratch/forksh-harness.sh | grep -vc '^ok'` prints 0. Write both counts into `scratch/baseline.txt`.
- [ ] T033 Main session: commit every fix as a fixup of the patch that owns the file (`$A`). Verify: `fix_commit` runs once per row of the fix commit table below, then `ag status --porcelain | wc -l` prints 0 and `ag log --format=%s pre-fix..HEAD | grep -c '^fixup!'` prints 7, the six rows and the seam of T016, or 6 without goal amendment D.
- [ ] T034 Main session: run the mutants of the table below, one at a time, on the clean clone (`scratch/mutants.txt`). Verify: `grep -c 'killed' $K/scratch/mutants.txt` prints the count of mutants that were run, which is 26, plus M27 when the wiring test of T022 exists and minus M20 to M22 without goal amendment D, each survivor has its reason on its line and `ag status --porcelain | wc -l` prints 0 at the end.
- [ ] T035 Main session: restack and write the patches (`transcriber-app/fork/patches/`). Verify: `restack_patches && test "$(ag rev-list --count HEAD)" -eq 10 && echo restacked` prints `restacked`. `git diff --quiet -- transcriber-app/fork/patches/0001-auto-record-detected-meetings.patch transcriber-app/fork/patches/0002-drop-link-to-removed-agent-skill.patch transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch && echo untouched` prints `untouched`. If one of the three differs, mark `[B]` and stop: run `git checkout -- transcriber-app/fork/patches` to take back the written files and leave the clone as it is for the report. If `restack_patches` itself fails, no patch file was written: follow the lines under the notation block. Append the new hashes and byte sizes to `scratch/restack-ledger.txt`.
- [ ] T036 Main session: bring the tree to the clone's state and prove the stack from the pin (`transcriber-app/native`). Verify: `apply_fixes && tree_ok` prints `tree-ok`. Then `author_clone && test "$(ag rev-list --count HEAD)" -eq 10 && tree_ok` prints `tree-ok` again, which proves that the nine patch files alone rebuild the tree.
- [ ] T037 Only after goal amendment C: rename the 0007 patch file and every live reference (`transcriber-app/fork/patches/`, `transcriber-app/fork/README.md`, `../010-app-fork-improvements/005-chime-detection-calendar-window/`, `../010-app-fork-improvements/spec.md`). Verify: `mv transcriber-app/fork/patches/0007-chime-detection-and-late-calendar-auto-record.patch transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` runs, then `grep -rl 'chime-detection-and-late' transcriber-app/fork scripts references specs/system/010-app-fork-improvements --include='*.md' --include='*.sh' --include='*.json' | wc -l` prints 0 and `ls transcriber-app/fork/patches | wc -l` prints 9. Do not edit `graph-metadata.json` of phase 005 by hand: run `repair-derived.cjs --folder` for that folder with `--apply`, as T046 runs the validator. The clone of T036 still names the old file in its commit subject, which only matters for a second fix round and is handled in T043. Without amendment C, leave this task unchecked and write `F-026 stays a note` into `implementation-summary.md`.
- [ ] T038 Update the patch rows and the script text of the fork README, and the search row of the CLI reference (`transcriber-app/fork/README.md`, `references/cli-capabilities.md`). The 0003 row states the group kill, the 1 second stderr bound, that a hook which leaves its group keeps running and that a child the hook leaves behind loses stderr 1 second after the hook ends. The 0004, 0005, 0006 and 0008 rows state the new messages. The 0007 row gains the relaunch sentence of WS-E. The key files table gains `markers.json`, and the `repin` and `build` paragraphs state G1, G3 and G4. Verify: `grep -c 'markers.json' transcriber-app/fork/README.md` prints 2 or more, `grep -c 'No Skilled Transcriber database' references/cli-capabilities.md` prints 1 and `grep -oE '000[3-9]-' transcriber-app/fork/README.md | sort -u | wc -l` prints 7.

Fix commits of T033, one `fix_commit` per row, paths relative to the clone:

| Patch | Files |
|-------|-------|
| `0003-harden-meeting-hook-runner` | `MeetingHookRunner.swift`, `MeetingHookRunnerTests.swift`, `MeetingHookIntegrationTests.swift` |
| `0004-dictionary-threshold-and-import-diagnostics` | `CustomWordDictionary.swift`, `DictionaryFileOperations.swift`, `CustomWordDictionaryTests.swift`, `DictionaryFileOperationsTests.swift`. The controller hunk went in at T016 |
| `0005-global-search-terms-and-cli-search` | `TranscriberCLI.swift`, `TranscriberCLITests.swift`, `ForkQueryPlanTests.swift` |
| `0006-template-transfer-and-snapshot-fallback` | `CustomMeetingTemplateCodec.swift`, `MeetingTemplateFileOperations.swift`, `CustomMeetingTemplateCodecTests.swift`, `MeetingTemplateFileOperationsTests.swift` |
| `0007-chime-detection-and-late-calendar-auto-record` | `TranscriberController.swift`, `MeetingNotificationControllerTests.swift` |
| `0008-summary-output-language-and-length-guard` | `MeetingSummaryClient.swift`, `MeetingSummaryClientTests.swift` |

Mutants of T034. Each must fail the named test:

| ID | Mutant | Test that must fail |
|----|--------|---------------------|
| M1 | `groupKillTarget` always returns `pid` | `timeoutKillsTheHookProcessGroup` |
| M2 | `groupKillTarget` always returns `-pid` | `groupKillTargetsOnlyAGroupTheHookLeads` |
| M3 | The drain waits for the end of stderr with no deadline | `backgroundChildDoesNotBlockTheOutcomeLine` |
| M4 | The payload is written inline before the wait | `hookThatNeverReadsStdinStillTimesOut` |
| M5 | The `F_SETNOSIGPIPE` line is removed | `hookThatClosesStdinStillLogsItsExitStatus`, or the run ends on signal 13 |
| M6 | A failed write returns early again | `hookThatClosesStdinStillLogsItsExitStatus` |
| M7 | The `terminate` call of the timeout path is removed | `timeoutKillsTheHookProcessGroup` |
| M8 | The controller passes `details: nil` to the dispatcher | The integration test that asserts `details` |
| M9 | The merge takes the imported replacement as it is | `mergeKeepsTheExistingReplacement` |
| M10 | The merge also keeps the existing replacement when the import holds an empty string | `mergeKeepsTheExistingReplacement` |
| M11 | `importDictionary` ignores the save result | `importReportsAFailedSave` |
| M12 | `updateConfig` always returns `true` | `importReportsAFailedSave` and `templateImportReportsAFailedSave` |
| M13 | A missing database returns an empty list again | `meetingsSearchReportsAMissingDatabase` |
| M14 | The inner `ORDER BY` of `recentMeetings` in `DictationStore.swift` is changed | `folderListUsesChronologicalIndex` |
| M15 | `updatedNames` is never filled | `mergeReportsTheNamesItReplaced` |
| M16 | The in-flight flag is never set | `secondImportWhileOneRunsIsRefused` |
| M17 | The in-flight flag is never cleared | `secondImportWhileOneRunsIsRefused` |
| M18 | `importTemplates` ignores the save result | `templateImportReportsAFailedSave` |
| M19 | The body of `markLateAutoRecordEventsHandled` is emptied | `runningRecordingMarksLateEventsHandled` |
| M20 | The marker is added outside the cap | `cappedTranscriptNeverExceedsTheCap` |
| M21 | The omitted count is the transcript length minus the cap | `markerNamesTheCharactersNotSent` |
| M22 | `notesWithCapNotice` returns the notes unchanged | `cappedSummaryEndsWithANotice` |
| M23 | The G1 check is removed from `cmd_repin`, in a scratch copy of `fork.sh` | Harness check G1 |
| M24 | `verify_markers` no longer dies | Harness check G3 |
| M25 | `swap_tree` deletes the old tree first | Harness check G4 |
| M26 | The `SIGKILL` goes to the group only while the leader still runs | `timeoutKillsTheHookProcessGroup` |
| M27 | Only when the wiring test exists: `summarize` returns the notes without `notesWithCapNotice` | `summarizeEndsCappedNotesWithTheNotice` |

Allowed survivors, each recorded with its reason: the call of `markLateAutoRecordEventsHandled` from the recording branch, the call of `notesWithCapNotice` in `summarize` and the order of the `timed out` line before the drain. T015 decides the first two. When it finds a way to drive `summarize`, the second is no survivor: it is mutant M27. A mutant run that a signal ends counts as killed when the log holds `unexpected signal code 13`, which is the expected end of M5. Mutants M23 to M25 pass the scratch copy of `fork.sh` to the harness as its first argument.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

Review run, done:

- [x] T006 Read each P0 and P1 finding against `git show 99562c2:<path>` (`review/review-report.md`). Verify: each finding is marked verified or refuted in the report notes.
- [x] T007 Validate the packet (`specs/system/011-fork-patch-deep-review`). Verify: `validate.sh --strict` prints `RESULT: PASSED`.
- [x] T008 Compare `git status` with the starting snapshot. Verify: only this packet folder differs.

Fix phase:

- [ ] T039 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The test count is the count of T013 plus the new tests of T032 plus the tests of the suites G2 added. A lower count is a failure. Write it into `scratch/baseline.txt`.
- [ ] T040 Confirm that the build gained no warning (`$C/gate-last.log`). Verify: `new_warnings | wc -l` prints 0 on the log of T039. If that log holds no `Compiling` line for a changed source file, the count says nothing for it: read the result of T032 for that file instead and write that into `scratch/baseline.txt`.
- [ ] T041 Check the script and run the harness against the final `fork.sh` (`scripts/fork.sh`). Verify: `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `bash $K/scratch/forksh-harness.sh | grep -vc '^ok'` prints 0.
- [ ] T042 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings` and `fork markers`. Never print that log whole.
- [ ] T043 Run the short deep review of the delta and the six patches: `/deep:review:auto` as a fan-out with one `cli-pi` lineage on `llmgateway/deepseek-v4.1-flash-1017` at max and one `cli-mistral-vibe` lineage on `deepseek-flash`, three iterations each (`review/`). Read the deep-review `SKILL.md` first and start in the lifecycle mode that archives the first run. If that mode would remove `review/review-report.md` without an archived copy, mark `[B]` and stop. Verify: the new report names both lineages with three iterations each and lists no P0 and no P1. The review reads the output of `git diff HEAD -- transcriber-app/native scripts/fork.sh`, the file `transcriber-app/fork/markers.json` and the six patch files. A P0 or P1 is fixed test first in a second round: run T012 again, so the clone carries the current patch names and the tag `pre-fix` and equals the tree, fix in the clone, then run T033 to T042 again for what it touched. `$C/fix-delta.patch` then holds only the second round, which is why the checks and the rollback read `git diff HEAD`. A P2 goes into `implementation-summary.md` as a note.
- [ ] T044 Add a dated line for the fix phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'review fix' references/history-and-open-items.md` prints 1 or more.
- [ ] T045 Fill the evidence of every row in `acceptance-criteria.md` and rewrite `implementation-summary.md` for both runs, with the survivors, the notes and the ledger (`acceptance-criteria.md`, `implementation-summary.md`). Without goal amendment D, create `decision-record.md` from the template with one record that waives AC-018 and AC-019 and name it in both Waiver cells. Verify: `grep -c '| Unmet |' $K/acceptance-criteria.md` prints 0.
- [ ] T046 Validate this folder (`specs/system/011-fork-patch-deep-review`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh $K --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing, mark `[B]` and report. Never create a link.
- [ ] T047 Compare `git status --short` with `scratch/status-before.txt` (`scratch/status-before.txt`). Verify: every new path lies under `transcriber-app/`, `scripts/fork.sh` or `references/`. Nothing is staged: `git diff --cached --name-only | wc -l` prints 0.
- [ ] T048 Commit and push this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). Report the gate, build and review results first and wait. After the go-ahead, stage only the six patch files, the tree files they changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `transcriber-app/fork/markers.json`, `scripts/fork.sh`, `references/cli-capabilities.md` and `references/history-and-open-items.md`. The packet docs under `specs/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0 and `git status -sb | head -n 1 | grep -c ahead` prints 0. Phase 008 of packet 010 starts after this commit.
- [ ] T049 Wait for the next install, which is install point C of packet 010 after its phase 010 and the operator's quit of Skilled Transcriber, unless the operator installs earlier (`/Applications/Skilled Transcriber.app`). The first install after the commit of T048 carries these fixes. This phase adds no install. Between T042 and T048 the staged build holds uncommitted fixes, so no install runs in that window. Verify: `bash scripts/fork.sh status` prints an `installed` line with `fork build` after install C, and the operator's hook log shows an outcome line for the first meeting after it.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing session stops with T048 and T049 open, and with T037 open when amendment C is not given
- [ ] No `[B]` blocked tasks remaining
- [x] `review/review-report.md` exists
- [ ] `ls transcriber-app/fork/patches | wc -l` prints 9, the count of before the fix phase, and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Findings**: See `review/review-report.md`
- **Build and install order**: See `../010-app-fork-improvements/spec.md`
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

A blocked task is marked `[B]` with the failing command and its output on the next line. The phase stays open until it is cleared.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [ ] CHK-001 [P0] Phase 007 of packet 010 is committed: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0
- [ ] CHK-002 [P0] Goal amendments A and B are applied and the operator's answer on C and D is recorded: the first three greps of T010 each print 1
- [ ] CHK-003 [P1] The clone equals the tree before the first edit: `tree_ok` prints `tree-ok`
- [ ] CHK-004 [P1] The baseline is recorded: `scratch/baseline.txt` holds the whole-list test count and `$C/gate-baseline.log` holds a `Compiling` line for each file T013 names
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] The build gained no warning, in a changed file or in a caller: `new_warnings | wc -l` prints 0 in T016, T032 and T040
- [ ] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [ ] CHK-012 [P0] The nine patch files alone rebuild the tree: `author_clone` and `tree_ok` print `tree-ok`
- [ ] CHK-013 [P1] No code comment names a spec path, a finding id or a requirement id: `git diff HEAD -- transcriber-app/native scripts/fork.sh | grep '^+' | grep -c 'F-0[0-9][0-9]\|REQ-\|specs/personal'` prints 0
- [ ] CHK-014 [P1] `fork.sh` gained no command: the usage line still reads `status | repin [latest|<tag>] [--no-test] | build | install`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence, or waived by a decision record
- [ ] CHK-021 [P0] `scratch/red.txt` names a failing test for every fix, written before the fix
- [ ] CHK-022 [P0] `gate "$(gate_list)"` from the tree ends in `passed` with `gate exit=0` and the predicted count
- [ ] CHK-023 [P0] `bash scripts/fork.sh build` ends with its `ok` line
- [ ] CHK-024 [P1] `scratch/mutants.txt` shows every mutant killed or an allowed survivor with its reason
- [ ] CHK-025 [P1] The short deep review lists no P0 and no P1
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] The group kill never targets a group the hook does not lead: mutant M2 is killed
- [ ] CHK-031 [P0] No new log line or notice carries meeting content: the capped summary notice and the stderr line print a count only
- [ ] CHK-032 [P1] No test reads the real library, the real support folder or `meeting-notes/`: `git diff HEAD -- transcriber-app/native | grep '^+' | grep -c 'Application Support/Skilled Transcriber'` prints 0
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] `transcriber-app/fork/README.md` states the new behavior of patches 0003 to 0008 and names `markers.json`
- [ ] CHK-041 [P1] `references/cli-capabilities.md` states the missing database error
- [ ] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
- [ ] CHK-043 [P2] `scratch/restack-ledger.txt` holds the old and the new hash and size of every patch
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Working notes live in `specs/system/011-fork-patch-deep-review/scratch/` only
- [ ] CHK-051 [P1] The clone, the delta and the build copy stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0
- [ ] CHK-052 [P1] The patch count did not change: `ls transcriber-app/fork/patches | wc -l` prints 9
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 11 | 0/11 |
| P1 Items | 12 | 0/12 |
| P2 Items | 2 | 0/2 |

**Verification Date**: Open. The fix phase has not started.
<!-- /ANCHOR:summary -->

---
