---
title: "Tasks: Phase 2: dictionary-threshold-import-diagnostics"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "dictionary threshold import diagnostics tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 2: dictionary-threshold-import-diagnostics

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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in the authoring clone `$A` at the same relative path as the `$S` or `$T` path a task names. The tree under `transcriber-app/` changes only when `save_patch` applies the saved patch. Run one fork command at a time, because they share one cache.

Rules for the implementing agent, added by the final review of 2026-12-05:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **Line numbers were read at the pin with patches 0001 and 0002.** An earlier phase of this packet can shift them by a few lines in a file it also changes. The Setup tasks confirm each anchor by its text, so trust the text.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole, because one build writes about 5,000 warning lines. The first gate on this Mac builds for about 150 seconds, and a switch between the clone and the tree builds again.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N is the count the task names. A filter that selects nothing also exits 0, with `0 tests`, so a lower N is a failure. When you add another number of tests than planned, N moves by that number and you write the reason into `scratch/baseline.txt`.
- **A failing test is named by its display string**, the text inside `@Test("...")`, not by its function name. Find it by its `recorded an issue at <file>` line.
- **`save_patch` runs once per patch.** It refuses an empty change and an existing patch file. To change a patch that is already saved, edit the clone, run the clone gate and then run `resave_patch <file>`. If `save_patch` or `resave_patch` prints an error, mark the task `[B]` with the output and stop.
- **Operator steps are not yours.** A task that starts with `Operator step` or `Wait for install point` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`. Never run `transcriber-cli` or `scripts/file_new_meeting.py` against the real library. A test that needs a database builds a throwaway one in a temp folder. Do every other task, the timeline task and the validate task included, then stop and report which tasks are left for the operator.
- **The commit task waits for a go-ahead.** The last task of this phase commits and pushes it. Do every other task that is yours first, then report and stop. Run the commit task only after the operator gives the go-ahead for this phase. A go-ahead for another phase does not count. The next phase starts after this commit, so the shared tree never holds more than one uncommitted patch.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=transcriber-app/native/TranscriberNative/Sources
T=transcriber-app/native/TranscriberNative/Tests/TranscriberTests
C="$HOME/Library/Caches/transcriber-fork"
A="$C/author/src"

author_clone() {
  rm -rf "$C/author"
  git clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$A"
  for p in transcriber-app/fork/patches/*.patch
  do
    git -C "$A" apply --3way "$PWD/$p" && git -C "$A" add -A && git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "$(basename "$p" .patch)"
  done
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/TranscriberNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/TranscriberNative" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

warn_count() {
  grep 'warning:' "$C/gate-last.log" | grep "/$1:" | sort -u | wc -l | tr -d ' '
}

save_patch() {
  if [ -e "transcriber-app/fork/patches/$1" ]
  then
    echo "save_patch: $1 exists, use resave_patch" >&2
    return 1
  fi
  git -C "$A" add -A || return 1
  if git -C "$A" diff --cached --quiet HEAD
  then
    echo "save_patch: the clone holds no change" >&2
    return 1
  fi
  git -C "$A" diff --cached --full-index HEAD > "transcriber-app/fork/patches/$1" &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "${1%.patch}" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}

resave_patch() {
  if [ "$(git -C "$A" log -1 --format=%s)" != "${1%.patch}" ]
  then
    echo "resave_patch: the last commit of the clone is not $1" >&2
    return 1
  fi
  git apply --directory=transcriber-app --reverse "transcriber-app/fork/patches/$1" &&
    git -C "$A" add -A &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -q --amend --no-edit &&
    git -C "$A" diff --full-index HEAD~1 HEAD > "transcriber-app/fork/patches/$1" &&
    git apply --directory=transcriber-app "transcriber-app/fork/patches/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`. Evidence: printed `clone-ok` (clone holds 4 commits, 3 patches applied).
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else. Evidence: printed `tree-ok`.
- [x] T003 Confirm the slider bounds (`$S/TranscriberApp/DictionaryView.swift:518`). Verify: `sed -n 518p $S/TranscriberApp/DictionaryView.swift` prints `    private static let bounds = 0.70...0.99`. Evidence: line 518 read `    private static let bounds = 0.70...0.99`.
- [x] T004 Confirm the model clamp (`$S/TranscriberCore/CustomWordMatcher.swift:44-46`). Verify: `sed -n 45p $S/TranscriberCore/CustomWordMatcher.swift` prints `        min(max(value, 0.70), 0.95)`. Evidence: line 45 read `        min(max(value, 0.70), 0.95)`.
- [x] T005 Confirm the end label (`$S/TranscriberApp/DictionaryView.swift:589-593`). Verify: `grep -n 'Text("99%")' $S/TranscriberApp/DictionaryView.swift` prints one line. Evidence: grep printed one line, 592.
- [x] T006 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints `Test run with 33 tests in 4 suites passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 33 is the count measured at this pin on 2026-12-05. Evidence: `Test run with 33 tests in 4 suites passed`, `gate exit=0`. Written to `scratch/baseline.txt`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add `public static let thresholdRange: ClosedRange<Double> = 0.70...0.95` to `CustomWord` and make `clampedThreshold` return `min(max(value, thresholdRange.lowerBound), thresholdRange.upperBound)` (`$S/TranscriberCore/CustomWordMatcher.swift:44-46`). Verify: `grep -c 'thresholdRange' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift"` prints 2 or more and `grep -c '0.95' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordMatcher.swift"` prints 1. Evidence: `thresholdRange` count 2, `0.95` count 1.
- [x] T008 Point `ThresholdEditor.bounds` at `CustomWord.thresholdRange` and derive the end label from its upper bound (`$S/TranscriberApp/DictionaryView.swift:518,589-593`). Verify: `grep -c '0.99\|99%' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift"` prints 0. Evidence: `grep -c '0.99\|99%'` printed 0.
- [x] T009 Add `DecodeResult`, `decodeReportingAdjustments` and the error cases `notJSON` and `invalidEntry(index:field:)` as the Design Contract states, and make `decode` return the words of `decodeReportingAdjustments` so its signature stays (`$S/TranscriberCore/CustomWordDictionary.swift:25-45`). Verify: `grep -c 'invalidEntry' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 2 or more and `grep -c 'func decodeReportingAdjustments' "$A/native/TranscriberNative/Sources/TranscriberCore/CustomWordDictionary.swift"` prints 1. Evidence: `invalidEntry` and `func decodeReportingAdjustments` counts met in the clone, `decode` signature kept.
- [x] T010 Make the `read` closure return `CustomWordDictionaryCodec.DecodeResult` and append the adjusted sentence of the Design Contract to the import message when the count is above 0 (`$S/TranscriberApp/DictionaryFileOperations.swift:11-37`). Verify: `grep -c 'adjusted' "$A/native/TranscriberNative/Sources/TranscriberApp/DictionaryFileOperations.swift"` prints 1 or more. Evidence: `adjusted` count 1 or more, the message is built once and the sentence appended when the count is above 0.
- [x] T011 Add the tests `thresholdRangeIsSeventyToNinetyFive`, `decodeReportsNotJSON`, `decodeReportsWrongShape`, `decodeReportsEntryIndex`, `decodeCountsOnlyThresholdsOutsideRange`, `importReportsAdjustedThresholds`, `decodeTreatsNullThresholdAsAbsent` and `importReportsAdjustedThresholdsInThePlural` as the Design Contract describes them (the last two were added after the review of 2026-12-05), and update the injected `read` closure at `DictionaryFileOperationsTests.swift:30` to return a `DecodeResult` (`$T/CustomWordMatcherTests.swift`, `$T/CustomWordDictionaryTests.swift`, `$T/DictionaryFileOperationsTests.swift`). Verify: `rg -c 'thresholdRangeIsSeventyToNinetyFive|decodeReportsNotJSON|decodeReportsWrongShape|decodeReportsEntryIndex|decodeCountsOnlyThresholdsOutsideRange|importReportsAdjustedThresholds' "$A/native/TranscriberNative/Tests/TranscriberTests" | wc -l` prints 3. Evidence: `rg -c` over the tests folder printed 3 files, six planned tests, two added after review and one changed `read` closure. Before the source fix the clone gate failed on exactly two tests, `a null threshold is read as absent` and `importReportsAdjustedThresholds`.
- [x] T012 Run the phase suites against the clone until green (`$A`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests' "$A"` prints `Test run with 41 tests in 4 suites passed` and then `gate exit=0`. 41 is the baseline plus the 8 tests this phase adds, the six the Design Contract names and two added after review of 2026-12-05 (`decodeTreatsNullThresholdAsAbsent` and `importReportsAdjustedThresholdsInThePlural`). Evidence: `Test run with 41 tests in 4 suites passed`, `gate exit=0`, `warn_count` 0 for all seven changed files. First run on 2026-12-05 gave 39 tests, rerun after the review fixes gave 41.
- [x] T013 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch`). Verify: `save_patch 0004-dictionary-threshold-and-import-diagnostics.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch && echo applied` prints `applied`. Evidence: printed `applied`. Patch was saved at 14,210 bytes and resaved with `resave_patch` at 15,592 bytes after the review fixes, `grep -c 'TranscribeCommand.swift'` prints 0.
- [x] T014 Add `CustomWordDictionaryTests`, `CustomWordMatcherTests` and `DictionaryFileOperationsTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'CustomWordDictionaryTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing. Evidence: `grep -c 'CustomWordDictionaryTests' scripts/fork.sh` printed 1, `bash -n` and `shellcheck` printed nothing, exit 0.
- [x] T015 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). Verify: `grep -c '0004-dictionary-threshold-and-import-diagnostics.patch' transcriber-app/fork/README.md` prints 1. Evidence: `grep -c` printed 1 and the status example reads `4 patch(es)`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the phase suites from the tree (`$T`). Verify: `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints `Test run with 41 tests in 4 suites passed` and then `gate exit=0`. Evidence: from the tree, `Test run with 41 tests in 4 suites passed`, `gate exit=0`.
- [x] T017 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 109 tests in 7 suites. A lower count means a suite is missing from `TEST_FILTERS`. Evidence: `gate_list` read the six suites, `Test run with 109 tests in 7 suites passed`, `gate exit=0`.
- [x] T018 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole. Evidence: `build exit=0` and the last line `ok .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`.
- [ ] T019 Operator step: install at install point A (`/Applications/Skilled Transcriber.app`). The operator quits Skilled Transcriber and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-A.txt`.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: Open Dictionary, open a word's threshold popover and drag the slider to the end: it stops at 95%. Import a JSON file with one threshold of 0.99: the message says one threshold was adjusted. Import a broken file: the message names the cause. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0004' references/history-and-open-items.md` prints 1 or more. Evidence: `grep -c '0004' references/history-and-open-items.md` printed 1.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Evidence: `repair-derived.cjs --folder ... --apply` ran first, then the strict validation printed `RESULT: PASSED` with Errors 0 and Warnings 0, and the `--quiet | grep -c '^RESULT: PASSED'` form printed 1.
- [ ] T023 Commit and push this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0004-dictionary-threshold-and-import-diagnostics.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

Every task above is `[x]` or parked with `Deferred to the operator`, and every row of `acceptance-criteria.md` is `Met`. Closed in the fixA lane on 2026-12-18. T019 (install point A), T020 and CHK-023 (the user-visible check in the running app) and T023 (the commit and push go-ahead) are deferred to the operator and stay unticked. The patch-existence check this section used to list is superseded: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`, `app/fork/README.md:18-20`). The manual verification in the running app remains the operator's
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Acceptance criteria**: See `acceptance-criteria.md`
- **Build and install order**: See `../spec.md`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/spec.md` prints 5 Observed: printed 5.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/plan.md` prints 9 or more Observed: printed 9.
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 3 before this phase starts Observed: printed 3 before the phase started.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes Observed: `warn_count` printed 0 for all seven changed files, again after the resave.
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Observed: printed nothing, exit 0.
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch` exits 0 Observed: exit 0.
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch` prints 0 Observed: printed 0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence Observed: AC-001 to AC-005 are Met, see `acceptance-criteria.md`.
- [x] CHK-021 [P0] `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` prints a result line that ends in `passed` and then `gate exit=0` Observed: `Test run with 41 tests in 4 suites passed`, `gate exit=0`.
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt` Observed 2026-12-18 in the fixA lane: the empty-input edge case has the new test `importReportsAnEmptyDictionary` (`app/native/tests/transcriber-tests/dictionary-file-operations-tests.swift:104`), which asserts the message `The selected dictionary did not contain any entries.` and an unchanged word list, the maximum-input edge case has `importReportsAdjustedThresholdsInThePlural` (`dictionary-file-operations-tests.swift:90`), which asserts one count line for ten adjustments and no per-entry line, and the failure-path edge case has `decodeCountsOnlyThresholdsOutsideRange` (`custom-word-dictionary-tests.swift:166`), which asserts thresholds of exactly 0.70 and 0.95 are not counted as adjusted. The new test passed in the fixA gate run of 2026-12-18
- [ ] CHK-023 [P1] The user-visible check after install point A is recorded in `scratch/user-check.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] Import error messages quote no word text from the file: test `decodeReportsEntryIndex` asserts the message holds the index and the field name only Observed: test `decodeReportsEntryIndex` passes and asserts the exact text `Entry 2 has a missing or invalid word.`
- [x] CHK-031 [P0] N/A for secrets: the dictionary holds no credential N/A: no credential.
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential N/A: no network call.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0004-dictionary-threshold-and-import-diagnostics.patch' specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/spec.md specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/plan.md specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/tasks.md | wc -l` prints 3 Observed: printed 3.
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0004-dictionary-threshold-and-import-diagnostics.patch' transcriber-app/fork/README.md` prints 1 Observed: printed 1.
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line Observed: the 2026-12-05 row names patch 0004.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics/scratch/` only Observed: working notes are in `scratch/baseline.txt` only.
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0 Observed: printed 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18. Open: CHK-023 (P1, the user-visible check after install point A) is the operator's. CHK-022 was verified in the fixA lane on 2026-12-18 with the new empty-import test `importReportsAnEmptyDictionary`
<!-- /ANCHOR:summary -->

---
