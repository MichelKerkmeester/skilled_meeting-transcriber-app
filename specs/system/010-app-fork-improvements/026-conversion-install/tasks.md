---
title: "Tasks: Phase 26: conversion-install"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "conversion install tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 26: conversion-install

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:gate-stability -->
## Gate stability fix

The operator chose on 2026-12-08: "Fix the test, own commit". This section is a small change of its own and runs before T001. It changes one test, `permitWaitDoesNotConsumeActiveBudget`, and the delta file. No app source changes. Its commit waits for the operator's go-ahead. T001 asks for a clean tree, so T001 runs after that commit.

**What failed.** In the full gate the test timed out in `captureWaitUntil(timeout: .seconds(15))`, while it passes alone in about 1.6 s. **Why.** Before the job queues for the permit it asks the main actor for foreground activity (`transcription-runtime.swift`, `await foregroundActivity()`). In a full run the main thread runs the `@MainActor` test bodies of other suites one after another, so that one hop took 5.4 to 14.2 s in six logged runs. The 15 s deadline measured that queue, not the budget. **The fix.** The test waits for the waiter with no deadline. The wait ends when the waiter queues, or fails at once when the job ends before it queued. The permit is still held for 1.5 s against a budget of 0.5 s, so the property is the same.

Every run line, the timing logs and the main thread sample are in `specs/system/010-app-fork-improvements/026-conversion-install/scratch/gate-stability-evidence.txt`. The load is 18 `yes > /dev/null` processes. Timing logs and proof variants were written into the cache copy `$C/src` only, never into the tree.

- [x] T101 Reproduce the failure under extra load and run the test alone under the same load (`scripts/fork.sh`). Verify: one full gate run prints `failed` for `permitWaitDoesNotConsumeActiveBudget()` at `feedback-capture-transcript-tests.swift:801` and the test alone prints `passed`. Done: the baseline gate printed `Test run with 906 tests in 43 suites passed after 28.237 seconds` with this test at 14.611 s. Under load the three full runs printed `passed after 30.274 seconds`, `passed after 31.107 seconds` and `failed after 55.571 seconds with 1 issue`, with this test at 15.456 s, 16.217 s and `failed after 15.072 seconds` at line 801. Alone under the same load it passed three times, in 1.584 s, 1.654 s and 1.633 s (sections 1 to 3 of the evidence file).
- [x] T102 Find where the time goes before the waiter queues, with timing logs in the cache copy (`$C/src`). Verify: the logs name one step that holds the seconds, and a second measurement agrees. Done: the worker reaches `before-foreground-hop` 3 to 54 ms after it starts and `after-foreground-hop` 5.4 to 14.2 s later, in six full runs. In the run that failed the hop took 14,195 ms and the test gave up before it ended. A probe task at medium priority measured the same main actor hop at 5.4 to 14.2 s in the same runs, so the worker's background priority is not the cause. A 1 s sample of the main thread shows the test bodies of `MeetingTemplateFileOperationsTests`, `ComputerUseSettingsTests` and `DictionaryFileOperationsTests` in SQLite and file work. The budgeted section itself, from `active-begin` to `active-end`, took 0 ms in three runs (sections 4 and 5).
- [x] T103 Fix the test in test code only (`transcriber-app/native/tests/transcriber-tests/feedback-capture-transcript-tests.swift`). Verify: `git diff --stat -- transcriber-app/native` names that one file and the test alone prints `passed`. Done: 11 lines added and 2 removed in that file. Alone it printed `Test run with 1 test in 1 suite passed after 1.625 seconds` (section 6).
- [x] T104 Prove the fix (`transcriber-app/native/tests/transcriber-tests/feedback-capture-transcript-tests.swift`). Verify: the full gate passes 5 times in a row under the load of T101 with the test names of the baseline, the old body fails and the new body passes when the main actor is held, and the new test still fails when the budget runs during the permit wait. Done: five runs in a row printed `Test run with 906 tests in 43 suites passed`, after 27.077, 27.113, 25.816, 25.489 and 27.008 seconds, each with the same 1,061 `started` lines as the baseline. In those five runs the test took 11.4 to 13.8 s, so they alone do not separate old from new. With the main actor blocked for 20 s in the cache copy, the old body printed `failed after 15.224 seconds with 1 issue` and the new body `passed after 26.373 seconds`. With the cache copy changed so that the budget runs during the permit wait, the new test printed `failed after 1.622 seconds with 2 issues` and named `transcription timed out after ten minutes`. A last gate from the tree with no load printed `passed after 22.993 seconds` with the same names (sections 7 to 10).
- [x] T105 Run the conversion checks and write the delta file again (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app | tail -n 1` prints `violations=0`, `delta_check` prints `delta=changed` before the write and `delta=same files=71` after it, `git diff --stat -- transcriber-app/fork/conversion/fork-delta.txt` shows 1 insertion, `bash scripts/fork.sh build` ends with its `ok` line and the tool tests end with `OK`. Done: the convention check printed `violations=0`. The delta check printed `actual-only native/TranscriberNative/Tests/TranscriberTests/FeedbackCaptureTranscriptTests.swift` and `delta=changed`. The run with `--write` exited 1, the normal case for a list that holds lines, and `git diff` shows one added line, that path, so the file holds 71 lines. The run with `--expect` then printed `delta=same files=71` and exited 0. The build printed `build exit=0` and its line `ok ... signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers`. The tool tests printed `Ran 266 tests` and `OK`. `check_catalog_anchors.py` printed `entries=229 anchors=510 violations=0`. Not changed here, because it is outside this change: `transcriber-app/fork/README.md` section 5 still says `delta=same files=70`.
- [x] T106 Record the change and validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: the command exited 0 and printed `RESULT: PASSED` 29 times and no other result line, with `Summary: Errors: 0  Warnings: 0` for this folder. The steps are in `scratch/state.md`.
- [x] T107 Commit this change alone, only on the operator's go-ahead (`main`). Stage only `transcriber-app/native/tests/transcriber-tests/feedback-capture-transcript-tests.swift` and `transcriber-app/fork/conversion/fork-delta.txt`. Suggested subject: `test(transcriber-app): wait for the queued permit waiter without a deadline`. Verify: `git show --stat HEAD` names those two files and no other. Done: cf5d8a6, pushed on the operator's go-ahead. It holds three files, the two named here and `transcriber-app/fork/README.md` (`files=71`), by the operator's answer "Yes, same commit". The test also gained a two-minute time limit by the answer "Add a 2-min time limit, then commit".
<!-- /ANCHOR:gate-stability -->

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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in a slice worktree under `$W`, never in `$A` by hand and never straight in `transcriber-app/`. The tree under `transcriber-app/` changes only when `land` applies a proven change from the work copy. Run one fork command at a time, because they share one cache.

Rules for the orchestrating session:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **The tree is the source from phase 014 on.** After that phase nothing rebuilds `transcriber-app/` from upstream and patches. The work copy `$A` is a throwaway git folder seeded from the tree by `work_copy`. It holds no history that matters.
- **The swarm edits, the orchestrator proves.** A worker reads and edits the files of its slice and runs no shell command. The orchestrator alone runs `slice_check`, `slice_merge`, `gate`, `land`, `delta_check` and `bash scripts/fork.sh build`.
- **One file, one worker.** `scratch/slices.tsv` assigns every file of this phase to exactly one slice and every slice to one executor. Two workers never hold the same file. A file that needs several runs gets them one after another from the same slice.
- **A slice counts only when four marks hold**: the executor's outcome record says finished, `git -C "$W/<slice>" status --porcelain` lists only files of the slice, `slice_check` prints `logic_changes=0` and it prints `violations=0`.
- **Counts are read at run time.** A count of patch files or of Swift files in a Verify line means the value in `specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`, which phase 013 writes after the dictionary corpora are committed. The printed numbers were measured on 2026-12-06 before that commit.
- **A failed slice is retried once on another route**, with the checker's output in the brief. A second failure leaves the files of that slice with the mechanical layer only, and `scratch/slices.tsv` records it.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N and M equal the baseline that phase 013 recorded in its `scratch/baseline.txt`. This phase adds no test, so a different N is a failure.
- **`land` refuses an empty change and a tree that moved.** It commits in the work copy, applies that one diff to `transcriber-app/` with `git apply` and compares the two folders. A later fix goes through a slice and one more `land`. If it prints an error, mark the task `[B]` with the output and stop.
- **Nothing is committed in this repository before the commit task.** `land` changes the working tree only. The carried artifact of the phase is the commit that the last task makes on `main`.
- **Dispatch prompts hold no private data.** A brief names source paths of the app and the convention rules. It never holds meeting content, a personal name, an email address or a key.
- **Operator steps are not yours.** A task that starts with `Operator step` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/` or `local-settings.json`.
- **The commit task waits for a go-ahead.** Do every other task that is yours first, then report and stop. The next phase starts after this commit, so the tree never holds the uncommitted work of two phases.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=transcriber-app/native/sources
T=transcriber-app/native/tests/transcriber-tests
C="$HOME/Library/Caches/transcriber-fork"
A="$C/work/src"
W="$C/work/wt"
U="$C/upstream/base"
K="$PWD/transcriber-app/fork/conversion"

work_copy() {
  rm -rf "$C/work"
  mkdir -p "$A"
  rsync -a --exclude=/fork/ transcriber-app/ "$A/" &&
    git -C "$A" init -q &&
    git -C "$A" add -A -f &&
    git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm base
}

upstream_base() {
  rm -rf "$U"
  git -c advice.detachedHead=false clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' transcriber-app/fork/UPSTREAM.json)" https://github.com/the upstream project.git "$U"
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

same_tree() {
  diff -rq -x .git -x fork "$A" transcriber-app && echo tree-ok
}

land() {
  git -C "$A" add -A -f || return 1
  if git -C "$A" diff --cached --quiet HEAD
  then
    echo "land: the work copy holds no change" >&2
    return 1
  fi
  git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm "$1" &&
    git -C "$A" diff --binary --full-index HEAD~1 HEAD > "$C/work/land.diff" &&
    git apply --directory=transcriber-app "$C/work/land.diff" &&
    same_tree
}

delta_check() {
  python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir "${1:-transcriber-app}" --renames "$K/renames.json" --expect "$K/fork-delta.txt"
}

slice_open() {
  git -C "$A" worktree add -q --detach "$W/$1" HEAD
}

slice_check() {
  python3 -I "$K/logic_diff.py" --repo "$W/$1" --base HEAD --worktree &&
    python3 -I "$K/convention_check.py" "$W/$1" --scope "$2"
}

slice_merge() {
  if git -C "$W/$1" status --porcelain -uall | cut -c4- | grep -qvxFf "$2"
  then
    echo "slice_merge: $1 changed a file outside its list" >&2
    return 1
  fi
  # Stage first, so a new file is part of the patch.
  git -C "$W/$1" add -A &&
    git -C "$W/$1" diff --cached --binary HEAD > "$C/work/$1.diff" || return 1
  # An empty patch means the worker changed nothing, and git apply refuses it.
  if [ -s "$C/work/$1.diff" ]; then
    git -C "$A" apply --index "$C/work/$1.diff" || return 1
  else
    echo "slice_merge: $1 has no change" >&2
  fi
  git -C "$A" worktree remove --force "$W/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

**No decision gate.** The operator answered question Q5 on 2026-12-06: one install, at point E after the last phase.

- [x] T001 Confirm phases 025 and 029 are committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`, and `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/029-app-intents-build/scratch/commit.txt)" HEAD && echo prev29-ok` prints `prev29-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Done 2026-12-09: `prev-ok`, `prev29-ok`, 0 status lines.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1` and `opencode --version` prints a line that starts with `opencode v2`. Done 2026-12-09: `devin` listed the model (1), `codex-cli 0.174.0`, `vibe 3.2.1`, `opencode v2.4.6`, `pi 1.8.0`. `devin` is out by the operator: weekly quota spent. Its work went to `go` and `vibe`.
- [x] T003 Fetch the upstream base and read the last generated commit (`$U`, `transcriber-app/fork/UPSTREAM.json`). Verify: `upstream_base && python3 -c "import json; print(len(json.load(open('transcriber-app/fork/UPSTREAM.json'))['last_generated_commit']))"` prints 40 and `git cat-file -t "$(python3 -c "import json; print(json.load(open('transcriber-app/fork/UPSTREAM.json'))['last_generated_commit'])")"` prints `commit`. Done 2026-12-09: Base clone at `ecc2af2`, `last_generated_commit` is a commit of 40 characters.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Run the whole-app comparison (`scratch/whole-app.txt`). Verify: `python3 -I "$K/logic_diff.py" --repo "$PWD" --base "$(python3 -c "import json; print(json.load(open('transcriber-app/fork/UPSTREAM.json'))['last_generated_commit'])")" --head HEAD --path transcriber-app/native --path transcriber-app/scripts --renames "$K/renames.json"` names only the two `Package.swift` files. Write its output into `scratch/whole-app.txt`. Done 2026-12-09: The command as written maps no rename, because the map is written from the app folder, so it ran on a scratch bare clone of the two `transcriber-app` trees. 43 lines over 908 files, each traced in `scratch/whole-app.txt`. The two manifests plus later approved changes, see ADR-001.
- [x] T005 Run the delta check, the convention check and the name checks over the whole tree (`scratch/whole-app.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`, `python3 -I "$K/convention_check.py" transcriber-app | tail -n 1` prints `violations=0` and `git ls-files 'transcriber-app/*.swift' | sed 's#.*/##' | grep -vxE 'main\.swift|Package\.swift' | grep -c '[A-Z_]'` prints 0. Append the three lines to the file. Done 2026-12-09: `delta=same files=56`, `violations=0`, 0 Swift names with a capital. `refs` prints 1,583 lines, all old names kept by design, not the 0 the design contract states.
- [x] T006 Run the catalog and the playbook checkers over the whole tree (`scratch/whole-app.txt`). Verify: `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app | tail -1` and `python3 -I transcriber-app/fork/conversion/check_playbook_scenarios.py --playbook transcriber-app/manual-testing-playbook --catalog transcriber-app/feature-catalog | tail -1` both end with `violations=0`, and both lines are in the file. Done 2026-12-09: `entries=229 anchors=510 violations=0` and `scenarios=229 entries=229 violations=0`.
- [x] T007 List every file that kept the mechanical layer only (`scratch/whole-app.txt`). Verify: the list equals the rows marked so in `scratch/slices.tsv` of phases 016 to 020. Done 2026-12-09: None. No row of the five `slices.tsv` files is marked so, and all 104 slices passed their check.
- [x] T008 Run the full unfiltered suite and compare it with the baseline (`scratch/whole-app.txt`). Verify: the list of tests that fail here and passed in `specs/system/010-app-fork-improvements/013-code-conventions/scratch/full-baseline.txt` is empty. Done 2026-12-09: The unfiltered run ends at the MLX load, as at the baseline, which holds no passed test. With the suites that end the process skipped, `HEAD` and `b3cfd6e` give identical per-test results: 4,312 tests, 4,295 passed results, the same 2 failing tests. The list is empty.
- [x] T009 Run the drill in a scratch folder (`scratch/repin-drill.txt`). Verify: the file holds the upstream commit, the tool's last line of the form `merged=<n> conflicts=<n> added=<n> deleted=<n> renamed=<n> skipped=<n>` and the report. Done 2026-12-09: `merged=223 conflicts=49 added=120 deleted=1 renamed=9 skipped=7` against upstream `main` `3fa9f12`.
- [x] T010 Sort the conflicted files by kind (`scratch/repin-drill.txt`). Verify: the file holds a count for `comment`, `feature` and `other` that adds up to the tool's `conflicts` number. Done 2026-12-09: comment 33, feature 14, other 2, total 49.
- [x] T011 Time three fixes, one worker per file (`scratch/repin-drill.txt`). Verify: for each of the three files `grep -c` for the conflict marker prefixes prints 0 after the fix, the `comment` file shows `logic_changes=0` against upstream's version and the file holds the minutes. Done 2026-12-09: 0 marker lines in all three, `logic_changes=0 files_checked=1` for the comment file. Worker times 38 s, 45 s and 55 s. The first feature fix (162 s) was rejected and sent again.
- [x] T012 Discard the drill and confirm this repository is untouched (`transcriber-app`). Verify: the scratch folder is gone, `git status --short -- transcriber-app scripts/fork.sh | wc -l` prints 0 and `git diff --quiet HEAD -- transcriber-app/fork/UPSTREAM.json transcriber-app/fork/conversion/renames.json transcriber-app/fork/conversion/fork-delta.txt` exits 0. Done 2026-12-09: Folder removed, 0 status lines, `git diff --quiet` of the three files exits 0.
- [x] T013 Write the measured cost into section 4 and add the line to the change table (`transcriber-app/fork/README.md`). Verify: `grep -c 'measured' transcriber-app/fork/README.md` prints 1 or more and `grep -c 'conversion-install' transcriber-app/fork/README.md` prints 1. Done 2026-12-09: `grep -c measured` prints 2, `grep -c conversion-install` prints 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T014 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Done 2026-12-09: `Test run with 906 tests in 43 suites passed`, `gate exit=0`, 904 names equal to the phase 029 list.
- [x] T015 Build and check the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Done 2026-12-09: `build exit=0`, last line `ok ... fork settings, fork markers, Shortcuts metadata`.
- [x] T016 Run the short deep review with two lineages of three iterations on the whole conversion, the commits of phases 015 to 021 by sample (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Done 2026-12-09: Part `013-phase-reviews-pt-21`, two lineages of three iterations, every iteration PASS, merged FAIL on the coverage gate only, 0 P0, 0 P1, 4 P2. `scratch/review-triage.txt`.
- [ ] T017 Operator step: install at install point E (`/Applications/Skilled Transcriber.app`). The operator quits Skilled Transcriber and runs `bash scripts/fork.sh install`. No agent runs it. Verify: the command prints `Installed. Backups:` and a `To undo:` line. The operator hands over the undo line and the session that closes the phase writes it into `scratch/install-E.txt`. Deferred to the operator on 2026-12-18 in the recB lane. Listed in implementation-summary.md and never ticked.
- [ ] T018 Operator step: run the user-visible check in the installed app (`/Applications/Skilled Transcriber.app`). Verify: the app starts, one dictation types its text and one recorded meeting saves its transcript and notes, as before the install. The operator reports what was seen and the session that closes the phase writes it into `scratch/user-check.txt`. Deferred to the operator on 2026-12-18 in the recB lane. Listed in implementation-summary.md and never ticked.
- [ ] T019 Operator step: run the sample by hand, the 40 app scenarios of `specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` in the installed app and the 6 conversations of `specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/sample.txt` with the meeting agent (`benchmark/reports/<dated-run-label>/`). Verify: `scratch/sample-run.txt` holds 46 lines, each a scenario id, then `PASS`, `FAIL` or `SKIP`, then one line of reason, `grep -c ' FAIL ' scratch/sample-run.txt` prints 0 and every `SKIP` names its blocker. A `FAIL` stops the phase. The orchestrator finds out whether the scenario or the app is wrong. A wrong scenario is fixed through a slice and run again. A wrong app is a finding against the conversion and blocks the commit. No record holds a transcript, note text or a name. Deferred to the operator on 2026-12-18 in the recB lane. Listed in implementation-summary.md and never ticked.
- [x] T020 Add a dated line with the measured cost to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'install point E\|install E' references/history-and-open-items.md` prints 1 or more. Done 2026-12-09: `grep -c` prints 1. The line says the app is ready for install point E and that nothing was installed. It does not claim the install.
- [x] T021 Validate the whole packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. Done 2026-12-09: See `scratch/validate.txt`.
- [x] T022 Result: bd92744 pushed to `origin/main` on 2026-12-09 before install point E, the go-ahead taken as recommended under the operator's overnight instruction, so the speaker merge could start from a clean tree. The history line says the app is ready for install E and nothing was installed. The install result gets its own line and commit after T017 to T019. The staged diff held no name, email address or meeting content, `git status --short -- transcriber-app scripts/fork.sh` printed nothing and two remote branches contain the commit. Task text: Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only `transcriber-app/fork/README.md` and `references/history-and-open-items.md`. Suggested subject: `docs(transcriber-app): record the measured cost of an upstream update`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open at the recB head: T017 to T019 are the operator's steps and stay unticked by design, and T022 landed as bd92744 on 2026-12-09. Every other task carries `[x]` with evidence
- [x] No `[B]` blocked tasks remaining. Evidence: no task line carries `[B]` at the recB head, the matches in this file are the notation table and the protocol rules
- [ ] Manual verification passed. Operator item: the user check (T018) and the 46-scenario sample (T019) never ran
- [ ] `specs/system/010-app-fork-improvements/026-conversion-install/scratch/whole-app.txt` holds a line that starts with `delta=same` and `specs/system/010-app-fork-improvements/026-conversion-install/scratch/install-E.txt` holds a `To undo:` line. Open at the recB head: the whole-app half was observed on 2026-12-09 (AC-002, AC-010) and the install-E half is the operator's (T017). `scratch/` is gitignored (`.gitignore:41`), so neither file is in a fresh clone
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/026-conversion-install/spec.md` prints 9 Observed 2026-12-09: prints 9.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/026-conversion-install/plan.md` prints 9 or more Observed 2026-12-09: prints 9 or more.
- [x] CHK-003 [P1] Phases 025 and 029 are committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`, and `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/029-app-intents-build/scratch/commit.txt)" HEAD && echo prev29-ok` prints `prev29-ok` Observed 2026-12-09: `prev-ok` and `prev29-ok`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No logic changed across the whole conversion: the whole-app comparison names only the two manifests Observed 2026-12-09: As superseded by ADR-001: the two manifests and only traced, approved differences.
- [x] CHK-011 [P0] `delta_check` prints `delta=same` and `convention_check.py` prints `violations=0` Observed 2026-12-09: `delta=same files=56`, `violations=0`.
- [x] CHK-012 [P1] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Observed 2026-12-09: Both print nothing.
- [x] CHK-013 [P1] No comment in the converted tree names a spec path or a requirement id: `git grep -c 'REQ-[0-9]\|specs/personal' -- transcriber-app/native transcriber-app/scripts | wc -l` prints 0 Observed 2026-12-09: prints 0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Open: AC-007 and AC-009 are Deferred to the operator, every other row is Met with observed evidence or Superseded by ADR-001
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0` Observed 2026-12-09: 906 tests in 43 suites passed, `gate exit=0`.
- [ ] CHK-022 [P1] The user-visible check after install point E is recorded in `scratch/user-check.txt`. Operator item: T018 never ran, so the file does not exist
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The drill ran outside this repository and outside the shared cache Observed 2026-12-09: A `mktemp` folder outside every checkout and cache.
- [x] CHK-031 [P0] No agent ran `bash scripts/fork.sh install` and none read the Skilled Transcriber support folder Observed 2026-12-09: No `fork.sh install` ran. No agent read the support folder.
- [x] CHK-032 [P1] No brief of the drill holds private data Observed 2026-12-09: The briefs held upstream and fork source files and the conventions only.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `transcriber-app/fork/README.md` section 4 holds the measured cost Observed 2026-12-09: Section 4, Measured cost.
- [x] CHK-041 [P1] `spec.md`, `plan.md` and `tasks.md` name the same drill record: `grep -l 'repin-drill.txt' specs/system/010-app-fork-improvements/026-conversion-install/spec.md specs/system/010-app-fork-improvements/026-conversion-install/plan.md specs/system/010-app-fork-improvements/026-conversion-install/tasks.md | wc -l` prints 3 Observed 2026-12-09: prints 3.
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line with the measured cost Observed 2026-12-09: The 2026-12-09 line.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/026-conversion-install/scratch/` only Observed 2026-12-09: `scratch/` of this phase, apart from the review part in `013-phase-reviews`.
- [x] CHK-051 [P1] The scratch folder of the drill is removed Observed 2026-12-09: Removed.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 9 | 8/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-09
<!-- /ANCHOR:summary -->

---
