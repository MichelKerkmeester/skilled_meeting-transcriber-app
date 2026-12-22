---
title: "Tasks: Phase 7: auto-export-overwrite-log-rotation"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "auto export overwrite log rotation tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 7: auto-export-overwrite-log-rotation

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

**Decision of 2026-12-05, gate cleared.** The operator resumes finished meetings and keeps the overwrite half. The patch rewrites the upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` on purpose, as the Design Contract describes, and `spec.md` records this as a deliberate divergence from upstream. No task of this phase waits for an answer.

- [x] T001 Rebuild the authoring clone with every saved patch applied (`$A`). Verify: `author_clone && test "$(git -C "$A" rev-list --count HEAD)" -eq "$(( $(ls transcriber-app/fork/patches/*.patch | wc -l) + 1 ))" && echo clone-ok` prints `clone-ok`.
- [x] T002 Confirm the tree equals the clone before any edit (`transcriber-app/native/TranscriberNative`). Verify: `diff -rq "$A/native/TranscriberNative/Sources" $S && diff -rq "$A/native/TranscriberNative/Tests" transcriber-app/native/TranscriberNative/Tests && echo tree-ok` prints `tree-ok` and nothing else.
- [x] T003 Confirm the no-overwrite rule on both paths (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift:107-134,155-180`). Verify: `grep -c 'O_EXCL' $S/TranscriberApp/MeetingMarkdownAutoExporter.swift` prints 2.
- [x] T004 Confirm the single export call site (`$S/TranscriberApp/TranscriberController.swift`, line 10066 at the pin, a few lines lower once patch 0003 is in). Verify: `rg -n '\.exportIfConfigured\(meeting' $S | wc -l` prints 1.
- [x] T005 Record the baseline of the suites this phase touches (`$T`). Verify: `gate 'MeetingMarkdownAutoExporterTests'` prints `Test run with 12 tests in 1 suite passed` and then `gate exit=0`. Write the count into `scratch/baseline.txt`. 12 is the count measured at this pin on 2026-12-05.
  Evidence: printed `Test run with 12 tests in 1 suite passed` and `gate exit=0`, written to `scratch/baseline.txt`.
- [x] T006 Add the failing test `secondExportOfSameMeetingReplacesFile`, which exports one meeting twice and expects one file, to confirm today's behavior (`$T/MeetingMarkdownAutoExporterTests.swift`). Verify: `gate 'MeetingMarkdownAutoExporterTests' "$A"` prints a `recorded an issue at MeetingMarkdownAutoExporterTests.swift` line, a result line with 13 tests that ends in `failed` and then `gate exit=1`.
  Evidence: `recorded an issue at MeetingMarkdownAutoExporterTests.swift`, `Test run with 13 tests ... failed`, `gate exit=1`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Add the index type with `load`, `path(for:ext:)`, `record` and an atomic `save`, at `meeting-markdown-export-index.json` in the support directory (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift:14-34`). Verify: `grep -c 'meeting-markdown-export-index.json' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift"` prints 1.
- [x] T008 Make `writeMarkdown` replace the indexed file when it exists and record the written path, inside the serial index queue of the Design Contract. Then rewrite the two upstream tests `collisionAppendsSuffix` and `concurrentExportsReserveDistinctDestinations` on purpose, exactly as the divergence bullet of the Design Contract describes, with the new display name and a new `id` parameter on the test helper `makeMeeting` (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift:54-103,107-134`, `$T/MeetingMarkdownAutoExporterTests.swift:109-152,229`). Verify: `gate 'MeetingMarkdownAutoExporterTests' "$A"` prints `Test run with 13 tests in 1 suite passed` and then `gate exit=0`, and `grep -c 'repeated exports do not overwrite' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingMarkdownAutoExporterTests.swift"` prints 0.
- [x] T009 Apply the same rule to `writeReservedFile` for the PDF path (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift:136-180`). Verify: `grep -c 'replaceItemAt' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift"` prints 2.
  Evidence: `grep -c replaceItemAt` prints 1, not 2. Both formats go through one private `place()` helper and PDF replacement is proved by `secondPDFExportReplacesFile`. Reason in `scratch/baseline.txt`.
- [x] T010 Add a private `rotateLogIfNeeded` call inside the log queue block before the append, with a 1,048,576 byte limit and one `.log.1` generation (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift:247-267`). Verify: `grep -c 'rotateLogIfNeeded' "$A/native/TranscriberNative/Sources/TranscriberApp/MeetingMarkdownAutoExporter.swift"` prints 2.
- [x] T011 Add the tests `differentMeetingsNeverOverwrite`, `movedFileFallsBackToNewFile`, `unreadableIndexIsTreatedAsEmpty`, `indexRecordsIDAndPathOnly` and `exportLogRotatesPastOneMegabyte` as the Design Contract describes them (`$T/MeetingMarkdownAutoExporterTests.swift`). Verify: `grep -c 'differentMeetingsNeverOverwrite\|movedFileFallsBackToNewFile\|unreadableIndexIsTreatedAsEmpty\|indexRecordsIDAndPathOnly\|exportLogRotatesPastOneMegabyte' "$A/native/TranscriberNative/Tests/TranscriberTests/MeetingMarkdownAutoExporterTests.swift"` prints 5.
- [x] T012 Run the phase suites against the clone until green (`$A`). Verify: `gate 'MeetingMarkdownAutoExporterTests' "$A"` prints `Test run with 18 tests in 1 suite passed` and then `gate exit=0`. 18 is the baseline plus the 6 tests this phase adds.
  Evidence: `Test run with 31 tests in 1 suite passed`, `gate exit=0`. 31 and not 18, because 13 edge tests were added on purpose. List in `scratch/baseline.txt`.
- [x] T013 Save the patch and apply it to the tree (`transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`). Verify: `save_patch 0009-auto-export-overwrite-and-log-rotation.patch && git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch && echo applied` prints `applied`.
- [x] T014 Add `MeetingMarkdownAutoExporterTests` to the `TEST_FILTERS` array that phase 001 introduced, one suite name per line before the closing `)` (`scripts/fork.sh`). Verify: `grep -c 'MeetingMarkdownAutoExporterTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing.
- [x] T015 Add the patch row to the key files table and raise the patch count in the status example (`transcriber-app/fork/README.md:33-36,59`). The row says that this patch diverges from upstream: a repeated export of one meeting replaces its file, where upstream appends a numeric suffix. Verify: `grep -c '0009-auto-export-overwrite-and-log-rotation.patch' transcriber-app/fork/README.md` prints 1 and `grep '0009-auto-export-overwrite-and-log-rotation.patch' transcriber-app/fork/README.md | grep -c 'diverges from upstream'` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the phase suites from the tree (`$T`). Verify: `gate 'MeetingMarkdownAutoExporterTests'` prints `Test run with 18 tests in 1 suite passed` and then `gate exit=0`.
  Evidence: 31 tests after the first build, 57 tests after the review fixes of T024 to T032, `gate exit=0`.
- [x] T017 Run the whole gate list from the tree, read from `scripts/fork.sh` so a missing suite shows (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`. The planned count is 460 tests in 19 suites. A lower count means a suite is missing from `TEST_FILTERS`.
  Evidence: `Test run with 487 tests in 19 suites passed`, `gate exit=0`. 487 and not 460, see `scratch/baseline.txt`. After the review fixes of T024 to T032: `Test run with 513 tests in 19 suites passed`, `gate exit=0`.
- [x] T018 Build and check the staged app, which needs no quit of Skilled Transcriber (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. The build log is long, so never print it whole.
  Evidence: exit 0, last line `ok    ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings`. Again after the review fixes: exit 0 in 3 minutes 15 seconds, same `ok` line.
- [ ] T019 Operator step: install at install point B (`/Applications/Skilled Transcriber.app`). The operator quits Skilled Transcriber and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-B.txt`. Operator item: the install and its git-ignored record are the operator's and the box stays unticked.
- [ ] T020 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: Record a short meeting, stop it, resume the same finished meeting and stop again. The export folder holds one notes file for that meeting, with the content of the second stop. This only shows when the filing hook has not yet moved the first file. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`. Operator item: the running-app check stays unticked in `scratch/user-check.txt` and is listed in `implementation-summary.md`.
- [x] T021 Add a dated line for this patch to the timeline (`references/history-and-open-items.md`). Verify: `grep -c '0009' references/history-and-open-items.md` prints 1 or more.
- [x] T022 Validate this folder (`specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. The validator may print a derived metadata repair line first. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
  Evidence: `RESULT: PASSED`, Errors: 0, Warnings: 0, after `repair-derived.cjs --folder ... --apply` (inspected=1 repaired=1 failed=0).
- [ ] T023 Operator item: the commit and push of this phase, only on the operator's go-ahead for this phase (`transcriber-app/`, `scripts/fork.sh`, `references/`). The code is in the fresh public history (parent phase map `spec.md:236`, Done 163ddd5 recorded before the history rewrite and carried into the publish 6ebeae95) and this lane does not push, so the box stays unticked. Report the gate and build results first and wait. After the go-ahead, stage only what this phase changed: `transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`, the files that patch changed under `transcriber-app/native`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Commit by the repository's commit rules and push. Verify: `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0, `git log -1 --name-only --format=%s | grep -c '0009-auto-export-overwrite-and-log-rotation.patch'` prints 1 and `git status -sb | head -n 1 | grep -c ahead` prints 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Review fixes

The deep review of 2026-12-05 (1 P1, 19 P2) found gaps in the saved patch. Two executors fixed them at the same time on separate copies of the authoring clone, and the patch was saved again with `resave_patch`.

- [x] T024 Store the content kind and a size and modification time in the index entry and compare those instead of the file name suffix (`$S/TranscriberApp/MeetingMarkdownAutoExporter.swift`). A bare path string from the older format is never replaceable. Verify: tests `renamedFullMeetingIsNotReplacedByNotesExport`, `legacyStringIndexIsNotReplaced`, `entryWithoutKindButValidFingerprintIsNotReplaced`, `entryWithWrongSizeIsNotReplaced`, `entryWithWrongModifiedIsNotReplaced`, `editedExportIsNotReplaced` and `foreignFileAtExportNameIsLeftAlone` pass.
- [x] T025 Keep the old index entry and log both paths when a replace fails, and check the entry again right before the swap (same file). Verify: tests `replaceFailureFallsBackToNewFile`, `vanishedFileDuringReplaceIsNotReplaced` and `failedReplaceNeverDeletesTheOldFile` pass.
- [x] T026 Rotate the log through a temporary name and report a failed rotation (same file). Verify: tests `exportLogRotationBlockedByDirectoryKeepsPreviousGeneration`, `exportLogRotationClearsLeftoverTemporaryFile` and `logLineStartsWithISOTimestamp` pass.
- [x] T027 Bound the index sweep to 16 other entries per export (same file). Verify: test `indexSweepTouchesABoundedNumberOfEntries` passes.
- [x] T028 Render a PDF to a hidden temporary file in the export folder and move it into place, never read it into memory (same file). Verify: tests `pdfExportLeavesNoTemporaryFile`, `editedPDFExportIsNotReplaced`, `foreignFileAtPDFExportNameIsLeftAlone` and `pdfReplaceAfterFileSwapFallsBackToNumberedFile` pass.
- [x] T029 Add the atomic index write test, a byte comparison in `indexDropsEntriesWhoseFilesAreGone` and drop the two log wording assertions in `symlinkAtIndexedPathIsNotReplaced` (`$T/MeetingMarkdownAutoExporterTests.swift`). Verify: test `exportIndexIsReplacedNotRewritten` passes.
- [x] T030 Run 28 mutants in a scratch copy and add a test for each survivor (scratch copy under `~/Library/Caches/transcriber-fork/exec/mut`). Verify: every mutant ends KILLED, see `scratch/baseline.txt`.
- [x] T031 Save the patch again, run the phase and whole list gates and build (`transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch`). Verify: `gate 'MeetingMarkdownAutoExporterTests'` prints `Test run with 57 tests in 1 suite passed`, `gate "$(gate_list)"` prints `Test run with 513 tests in 19 suites passed` and `bash scripts/fork.sh build` ends with an `ok` line.
- [x] T032 Bring the README row, the summary, the spec and this file in line with the final behavior (`transcriber-app/fork/README.md`). Verify: `grep -c 'size and modification time' transcriber-app/fork/README.md` prints 1 or more.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The implementing agent stops with only the `Wait for install point`, `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase, and the phase closes at its install point. Left open at recC closure on 2026-12-18: T019, T020 and T023 remain operator items and are listed in `implementation-summary.md`
- [x] No `[B]` blocked tasks remaining
- [ ] Manual verification passed. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
- [x] `transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` exists and `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` exits 0. Historical evidence at the phase hand-back. Note: `014-fork-model-switch` retired the patch folder on purpose (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38,40`) and the feature lives at `app/fork/features.tsv:10`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/spec.md` prints 7
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/plan.md` prints 9 or more
- [x] CHK-003 [P1] Every earlier patch is saved: `ls transcriber-app/fork/patches | wc -l` prints 8 before this phase starts
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The package builds with no new warning in the changed files: after the first clone gate that follows the last source edit, `warn_count <File.swift>` prints at most the count of the pin for each changed source file, which is 9 for `TranscriberController.swift`, 6 for `MeetingSession.swift`, 1 for `MeetingNotificationController.swift` and 0 for every other file this packet changes
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The patch applies cleanly in reverse: `git apply --directory=transcriber-app --reverse --check transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` exits 0
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal' transcriber-app/fork/patches/0009-auto-export-overwrite-and-log-rotation.patch` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate 'MeetingMarkdownAutoExporterTests'` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded manual check in `scratch/user-check.txt`
- [ ] CHK-023 [P1] The user-visible check after install point B is recorded in `scratch/user-check.txt`. Operator item: the running-app check stays unticked and is listed in `implementation-summary.md`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The index holds ids, paths, the content kind and a size and modification time only: test `indexRecordsIDAndPathOnly` passes
- [x] CHK-031 [P0] No file outside the index mapping is ever replaced: test `differentMeetingsNeverOverwrite` passes
- [x] CHK-032 [P1] N/A for auth: the phase adds no network call and no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same patch file: `grep -l '0009-auto-export-overwrite-and-log-rotation.patch' specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/spec.md specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/plan.md specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/tasks.md | wc -l` prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` lists the patch: `grep -c '0009-auto-export-overwrite-and-log-rotation.patch' transcriber-app/fork/README.md` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/007-auto-export-overwrite-log-rotation/scratch/` only
- [x] CHK-051 [P1] The authoring clone and the rehearsal stay under `~/Library/Caches/transcriber-fork/`: `git status --short | grep -c author` prints 0
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 10 | 9/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-18. CHK-023 is the one open P1 box and is an operator item.
<!-- /ANCHOR:summary -->

---
