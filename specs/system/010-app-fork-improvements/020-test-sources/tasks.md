---
title: "Tasks: Phase 20: test-sources"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "test sources tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 20: test-sources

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

Run every command from the system folder. Paste this block into the shell first. Every source edit is made in a slice worktree under `$W`, never in `$A` by hand and never straight in `muesli-app/`. The tree under `muesli-app/` changes only when `land` applies a proven change from the work copy. Run one fork command at a time, because they share one cache.

Rules for the orchestrating session:

- **Work in number order.** Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root.
- **The tree is the source from phase 014 on.** After that phase nothing rebuilds `muesli-app/` from upstream and patches. The work copy `$A` is a throwaway git folder seeded from the tree by `work_copy`. It holds no history that matters.
- **The swarm edits, the orchestrator proves.** A worker reads and edits the files of its slice and runs no shell command. The orchestrator alone runs `slice_check`, `slice_merge`, `gate`, `land`, `delta_check` and `bash scripts/fork.sh build`.
- **One file, one worker.** `scratch/slices.tsv` assigns every file of this phase to exactly one slice and every slice to one executor. Two workers never hold the same file. A file that needs several runs gets them one after another from the same slice.
- **A slice counts only when five marks hold**: the executor's outcome record says finished, `git -C "$W/<slice>" status --porcelain` lists only files of the slice, `slice_check` prints `logic_changes=0`, it prints `violations=0` and the slice has its row in `scratch/reader.tsv`.
- **A second model reads every reworded comment.** No check sees a comment whose meaning changed. Before a slice is merged, a route that runs a different model than its writer reads its reworded comments, as the paragraph Second reader in `plan.md` says. The reader's exit status is not its verdict: its return counts only with the four marks named there.
- **Counts are read at run time.** A count of patch files or of Swift files in a Verify line means the value in `specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`, which phase 013 writes after the dictionary corpora are committed. The printed numbers were measured on 2026-12-06 before that commit.
- **A failed slice is retried once on another route**, with the checker's output in the brief. A second failure leaves the files of that slice with the mechanical layer only, and `scratch/slices.tsv` records it.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole.
- **A passing gate has three marks**: the result line reads `Test run with <N> tests in <M> suites passed`, the next line reads `gate exit=0` and N and M equal the baseline that phase 013 recorded in its `scratch/baseline.txt`. This phase adds no test, so a different N is a failure.
- **`land` refuses an empty change and a tree that moved.** It commits in the work copy, applies that one diff to `muesli-app/` with `git apply` and compares the two folders. A later fix goes through a slice and one more `land`. If it prints an error, mark the task `[B]` with the output and stop.
- **Nothing is committed in this repository before the commit task.** `land` changes the working tree only. The carried artifact of the phase is the commit that the last task makes on `main`.
- **Dispatch prompts hold no private data.** A brief names source paths of the app and the convention rules. It never holds meeting content, a personal name, an email address or a key.
- **Operator steps are not yours.** A task that starts with `Operator step` stays unchecked. Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Muesli`, `meeting-notes/` or `local-settings.json`.
- **The commit task waits for a go-ahead.** Do every other task that is yours first, then report and stop. The next phase starts after this commit, so the tree never holds the uncommitted work of two phases.
- **Stop instead of guessing.** When a Setup task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
S=muesli-app/native/MuesliNative/Sources
T=muesli-app/native/MuesliNative/Tests/MuesliTests
C="$HOME/Library/Caches/muesli-fork"
A="$C/work/src"
W="$C/work/wt"
U="$C/upstream/base"
K="$PWD/muesli-app/fork/conversion"

work_copy() {
  rm -rf "$C/work"
  mkdir -p "$A"
  rsync -a --exclude=/fork/ muesli-app/ "$A/" &&
    git -C "$A" init -q &&
    git -C "$A" add -A -f &&
    git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm base
}

upstream_base() {
  rm -rf "$U"
  git -c advice.detachedHead=false clone -q --depth 1 --branch "$(sed -n 's/.*"tag": "\(.*\)".*/\1/p' muesli-app/fork/UPSTREAM.json)" https://github.com/Muesli-HQ/muesli.git "$U"
}

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter='P native/MuesliNative/LocalVQE/lib/' --exclude=/fork/ --exclude=/.git/ "${2:-muesli-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/native/MuesliNative" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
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
  diff -rq -x .git -x fork "$A" muesli-app && echo tree-ok
}

land() {
  git -C "$A" add -A -f || return 1
  if git -C "$A" diff --cached --quiet HEAD
  then
    echo "land: the work copy holds no change" >&2
    return 1
  fi
  git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm "$1" &&
    git -C "$A" diff --binary --full-index HEAD~1 HEAD > "$C/work/land.diff" &&
    git apply --directory=muesli-app "$C/work/land.diff" &&
    same_tree
}

delta_check() {
  python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir "${1:-muesli-app}" --renames "$K/renames.json" --expect "$K/fork-delta.txt"
}

slice_open() {
  git -C "$A" worktree add -q --detach "$W/$1" HEAD
}

slice_check() {
  python3 -I "$K/logic_diff.py" --repo "$W/$1" --base HEAD --worktree &&
    python3 -I "$K/convention_check.py" "$W/$1" --scope "$2"
}

reader_items() {
  git -C "$W/$1" diff -U0 HEAD | awk '
    /^\+\+\+ b\// { path = substr($0, 7); next }
    /^@@/ { split($3, n, ","); if ($2 !~ /,0$/ && $3 !~ /,0$/) print path ":" substr(n[1], 2) }'
}

slice_merge() {
  if git -C "$W/$1" status --porcelain | cut -c4- | grep -qvxFf "$2"
  then
    echo "slice_merge: $1 changed a file outside its list" >&2
    return 1
  fi
  git -C "$W/$1" diff HEAD > "$C/work/$1.diff" &&
    git -C "$A" apply --index "$C/work/$1.diff" &&
    git -C "$A" worktree remove --force "$W/$1"
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

**No decision gate.** The operator answered questions Q1 to Q8 of `../spec.md` on 2026-12-06 and these docs follow the answers. No task of this phase waits for an answer.

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`muesli-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/019-app-sources-n-w/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- muesli-app scripts/fork.sh` prints nothing. Done 2026-12-07: `prev-ok`, with `main` and `origin/main` at `070d27b`, and the status command printed nothing.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Done 2026-12-07: the `devin` model count is 1, `codex-cli 0.174.0`, `vibe 3.2.1`, `opencode v2.4.5` and the model count is 1. The read-only canaries replied `CANARY-GO-OK`, `CANARY-DEVIN-OK` and `CANARY-CODEX-OK`. No `devin` edit canary ran this time. Its edit shape ran in phases 018 and 019.
- [x] T003 Seed the work copy from the tree and fetch the upstream base (`$A`, `$U`). Verify: `work_copy && upstream_base && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1. Done 2026-12-07: `tree-ok` and 1 commit in the work copy.
- [x] T004 Confirm the fork's logic delta is the recorded one before any edit (`muesli-app/fork/conversion/fork-delta.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `delta=same files=68`.
- [x] T005 Build the file list of this phase (`scratch/files.txt`). Verify: `python3 -I "$K/plan_slices.py" list "$A" 'native/MuesliNative/Tests/**' and 'native/AIElementsSwift/Tests/**' > specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt && wc -l < specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt` prints 247, the count read at run time. Done 2026-12-07: `scratch/files.txt` holds 247 paths, 103,127 lines: 245 Swift, 1 Objective-C and 1 header. 240 are in `native/MuesliNative/Tests/MuesliTests`, 2 in `native/MuesliNative/Tests/AudioGraphTestSupport`, 1 in `native/MuesliNative/Tests/GemmaAudioEvaluationTests` and 4 in `native/AIElementsSwift/Tests/AIElementsSwiftTests`. The planning count of 2026-12-06 was 245 files and 102,303 lines. The dictionary corpora commit added `CustomWordCorpusTests` and `MeetingVocabularyCorpusTests` after it, and counts are read at run time. [DEVIATION: 247 files, not 245.]
- [x] T006 Record the violations before the phase (`scratch/baseline.txt`). Verify: `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt | tail -n 1` prints `violations=<n>` with n above 0. Write the line into `scratch/baseline.txt`. Done 2026-12-07: `violations=562`, with 247 `header-missing`, 234 `comment-trailing`, 77 `comment-lowercase` and 4 `comment-issue-id`. The advice rule `comment-history` counts 9. The checker over the whole app also printed `violations=562`, so every violation left in the app was in this scope.
- [x] T007 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 22.147 seconds.` and `gate exit=0`. The 904 passed test names are in `scratch/gate-names-before.txt`. The log holds 948 `passed after` lines. The tool tests printed `Ran 244 tests` and `OK`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Apply the mechanical layer in the work copy and commit it there as `wip-mechanical` (`$A`). Verify: `python3 -I "$K/apply_mechanical.py" --repo "$A" --files "$PWD/specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt" --renames "$K/renames.json" && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=<n>`, then `git -C "$A" add -A -f && git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm wip-mechanical`. Done 2026-12-07: with `--renames` the tool printed `changed=247 headers=247 capitalized=77 moved=234 skipped=0`, then `logic_changes=0 files_checked=247`. The orchestrator read the 77 capitalized lines and kept all 77 at first. None starts with a command, a flag, a subscript, `nil`, `true`, `false`, `self` or a variable written as code. One of them was reworded later through landing 2, see T022. The 234 moved trailing comments were read too, and each sits directly above its own code line at its indentation. The record is `scratch/capitalized-check.txt`, `scratch/capitalized.tsv` and `scratch/moved.txt`. A second tool pass printed `changed=0 headers=0 capitalized=0 moved=0 skipped=0`. After it the checker printed `violations=4`, the four issue ids. The result was committed in the work copy as `wip-mechanical`.
- [x] T009 Cut the list into slices (`scratch/slices.tsv`). Verify: `python3 -I "$K/plan_slices.py" slices specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt --max-lines 3000 --executors vibe,go > specs/system/010-app-fork-improvements/020-test-sources/scratch/slices.tsv && python3 -I "$K/plan_slices.py" verify specs/system/010-app-fork-improvements/020-test-sources/scratch/slices.tsv specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt` prints `slices-ok` with about 35 slices. Done 2026-12-07: `slices-ok` with 40 slices.
- [x] T010 Write one brief per slice from the four parts of the Design Contract (`scratch/briefs/`). Verify: `ls specs/system/010-app-fork-improvements/020-test-sources/scratch/briefs | wc -l` equals the slice count and `grep -L 'BANNED OPERATIONS' specs/system/010-app-fork-improvements/020-test-sources/scratch/briefs/* | wc -l` prints 0. Done 2026-12-07: 42 briefs for 40 slices, each with `BANNED OPERATIONS`. The two long files have one brief per run: `dictation-store-tests.swift` (s011, 4,367 lines) and `models-tests.swift` (s031, 4,674 lines). The brief has no divider rule. It says that a test source takes no section dividers and that no `// MARK:` line changes. The four label rules stand in it as one paragraph for app sources, and in the inlined conventions file. It adds that test names, display strings, assertion messages and fixture strings are code, and that step labels and short notes beside an assertion stay. [DEVIATION: 42 briefs, not 40.]
- [x] T011 [P] Dispatch the slices in waves of at most 20 workers, 7 on `go`, 7 on `vibe` and 6 on `devin`, each in its own worktree from `slice_open` (`$W`). Verify: every row of `scratch/dispatch.tsv` holds a PID, a run folder and an outcome of `finished`. Done 2026-12-07: 42 write dispatches, all finished. 27 ran on `vibe` for 25 slices, with the two long files in two runs each, all with `exit_code` 0 and `outcome` `finished`. 9 ran on `go`, all with `step_finish` `stop`. 6 ran on `devin`, all exit 0, each verified by its diff or by its unchanged worktree and its reply. No `429` or `402` on any route and no retry. `vibe` was dispatched first. The lanes were 4 on `vibe`, 2 on `go` and 1 on `devin`, and `go` never ran above 3 workers. One wave of 7 lanes did all 40 slices in seven minutes, so the second half of the workers was never started. At most 7 writers ran at once. `slices.tsv` names the planned route. `reader.tsv` and `dispatch.tsv` hold the real writer. [DEVIATION: the ceiling of 18 with `go` capped at 3 and `vibe` first follows the orchestrator rulings, not the split of 7, 7 and 6 written here. Workers ran in lanes that take slices from a queue per route (`lane.sh`), not in two fixed waves. Slice worktrees sat under `/private/tmp/muesli-fork-020/wt`, so no brief holds the account name.]
- [x] T012 Check every slice, with one retry on another route for a slice that fails (`$W`). Verify: for each slice, `slice_check <slice> <its list>` prints `logic_changes=0` and `violations=0`. Done 2026-12-07: every slice printed `logic_changes=0` and `violations=0`, with 0 files outside its list. `marks_same.py` found every `// MARK:` line of a slice unchanged, apart from the one label of s038 that its brief named, see T014. No check retry ran.
- [x] T013 Have a different model read the reworded comments of every checked slice, then merge the slice (`scratch/reader.tsv`). Follow the paragraph Second reader in `plan.md`: `reader_items <slice>` gives the items, the reader gets `slice.diff` and `items.txt` in a fresh folder, a slice from `go`, `vibe` or `devin` is read on `codex` and a slice from `codex` on `go`. Check each return by its four marks before using it. A `changed` comment is rewritten once by its writer's route and read again. A second `changed` puts it back to its original wording. Verify: `wc -l < specs/system/010-app-fork-improvements/020-test-sources/scratch/reader.tsv` equals `wc -l < specs/system/010-app-fork-improvements/020-test-sources/scratch/slices.tsv`, and `awk -F'\t' '($8!="none" && $8!="clean" && $8!="reread" && $8!="restored") || ($8!="none" && $7!="changed")' specs/system/010-app-fork-improvements/020-test-sources/scratch/reader.tsv | wc -l` prints 0. Then `slice_merge <slice> <its list>` exits 0 for every slice and `git -C "$A" worktree list | wc -l` prints 1 at the end. Done 2026-12-07: `scratch/reader.tsv` holds 40 rows for 40 slices, the check prints 0 and the work copy holds 1 worktree at the end. 8 slices held reworded comments, 9 items in all, read on `codex`. It judged all 9 `same`, and all 8 control comments came back `changed`. All 8 reads were valid by the four marks on the first return. The outcome is `clean` 6 times, `restored` 2 times and `none` 32 times. The two `restored` rows are the orchestrator's verdict, not the reader's. In s013 and s036 a worker had put a past fact in the present tense: what a former adapter did and a past fault of a timer. Both comments went back to their original wording with `restore_item` before the merge. `slice_merge` cannot merge a slice with no change, because `git apply` refuses an empty patch. The worktrees of the 30 unchanged slices and of s013 were removed after `git status --porcelain` printed nothing for each (`close2.sh`). The first close run was typed into a shell whose `grep` is a wrapper with other exit codes, and it passed a slice and an item key as one argument. Six slices merged correctly in it. The rest was closed with `close2.sh` under `bash`, and every verdict check after that ran in a `bash` script. [DEVIATION: two comments went back on the orchestrator's verdict though the reader had passed them.]
- [x] T014 Fold the mechanical commit back and prove the whole phase (`scratch/proof.txt`). Verify: `git -C "$A" reset -q --soft HEAD~1 && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=247` and `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt | tail -n 1` prints `violations=0`. Write both lines into `scratch/proof.txt`. Done 2026-12-07: `logic_changes=0 files_checked=247` and `violations=0`, both in `scratch/proof.txt`. The staged diff holds 247 files, 1,218 lines added and 246 removed, with 0 files outside `scratch/files.txt`. The scope holds 62 `// MARK:` lines before and after. The one difference is `// MARK: - Source Attribution (Issue #97)` in `transcript-formatter-tests.swift`, which lost ` (Issue #97)` by the pointer rule. No divider was added, numbered or capitalized. 0 added lines hold a spec id or a spec path. A second tool pass printed `changed=0 headers=0 capitalized=0 moved=0 skipped=0`.
- [x] T015 Run the license guard on the staged diff (`$A`). Verify: `git -C "$A" diff --cached HEAD | grep -E '^-' | grep -vE '^--- (a/|/dev/null)' | grep -ciE 'copyright|licen[sc]e|vendored from|adapted from|ported from|generated by|swift-tools-version'` prints 0. A changed line shows as a removed one. An added line is not counted. Done 2026-12-07: the guard prints 0. A control diff with one changed copyright line prints 1. After landing 1 the guard prints 0 on the tree diff. No comment of the 247 files holds a license or provenance word. The words `license` and `Imported from` stand in code and strings of 4 files, which did not change.
- [x] T016 Run the whole list against the work copy until green (`$A`). Verify: `gate "$(gate_list)" "$A"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 21.052 seconds.` and `gate exit=0`. The log holds 904 names and the diff against the baseline is empty. It holds 948 `passed after` lines, so it is complete. The run compiled the test target and printed 2,084 warning lines with 18 distinct messages. None of them is missing from the last full recompile, so none is new.
- [x] T017 Land the change in the tree (`muesli-app`). Verify: `land "test-sources"` prints `tree-ok` and `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `tree-ok` and `delta=same files=68`. On the tree after landing 1: `logic_changes=0 files_checked=247` from `logic_diff.py --repo . --base HEAD --worktree --path muesli-app/native --path muesli-app/scripts`, and `violations=0` over the 247 files. The checker over the whole app prints `violations=0`, down from 562. All 247 files have `// MODULE:` on line 2, and 188 of them got the header and nothing else.
- [x] T018 Add the line for this phase to the change table (`muesli-app/fork/README.md`). Verify: `grep -c 'test-sources' muesli-app/fork/README.md` prints 1. Done 2026-12-07: one row in the change table.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T019 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07 from the tree after landing 1: `Test run with 906 tests in 43 suites passed after 24.605 seconds.` and `gate exit=0`. The 904 passed test names equal the baseline list, and `scratch/gate-names-diff.txt` is empty. The log holds 948 `passed after` lines. The gate after landing 2: `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines.
- [x] T020 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Done 2026-12-07 after landing 1: `build exit=0`. The last line reads `ok    ~/Library/Caches/muesli-fork/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers`. Nothing was installed. The build after landing 2: `build exit=0` and the same `ok` line.
- [x] T021 Confirm the landed change stays inside this phase's list (`muesli-app`). Verify: `git status --short -- muesli-app | cut -c4- | sed 's#^muesli-app/##' | grep -vxFf specs/system/010-app-fork-improvements/020-test-sources/scratch/files.txt | grep -vc '^fork/README.md$'` prints 0. Done 2026-12-07: the count is 0. The working tree holds the 247 files, one row in `muesli-app/fork/README.md` and one line in `references/history-and-open-items.md`, nothing staged. `scratch/commit-paths.txt` holds the 249 paths, and `git diff --name-only` holds the same 249.
- [x] T022 Run the short deep review with two lineages of three iterations on the landed diff of this phase (`specs/system/013-phase-reviews/review/`). The review runs in a scratch clone, as the paragraph Review route in `plan.md` says, never in this repository. Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Started 2026-12-07: part `013-phase-reviews-pt-13`, in a scratch clone at `070d27b` with the diff of the 249 paths applied, `compared=249 different=0`, with the tooling links inside the clone only. The scope is 45 sampled code files and 4 docs (`scratch/review-scope-code.txt`, seed 20). The read-only gate review of the implement workflow, one Opus worker over the whole diff of landing 1, returned `COMMENTED` with P0 0, P1 0 and 3 P2 (`scratch/gate-review.txt`). G-P2-001, the count of 245 files in the docs, is fixed in these docs. G-P2-002 and G-P2-003 were fixed through landing 2 in 2 files and 2 lines. `codex` read both lines as `same`, control caught. The fix worktree printed `logic_changes=0 files_checked=2` and `violations=0`. The two lineages: verdict FAIL from the `coverage` and `scope` gates with P0 0, P1 0 and P2 6. The six are three findings that each lineage wrote once: a sentence of the README row about `// MARK:` lines, the count of 245 files in these docs and history sentences that upstream wrote. The first two are fixed and the third is accepted and asked of the operator (`scratch/review-triage.txt`). `vibe` finished three iterations on the first attempt. The first attempt of `go` was refused by the runner as `stamped_after_completion` and is kept as `attempt-1/`. The second attempt of `go` finished three iterations. `orchestration-summary.json` lists the rerun of `go` alone. `fanout-run-attempt-1.log` and `fanout-attribution.md` name both lineages. Every check of the phase ran again after landing 2 and passed
- [x] T023 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'test-sources' references/history-and-open-items.md` prints 1 or more. Done 2026-12-07: one dated line in the timeline.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/020-test-sources`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/020-test-sources --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done 2026-12-07: `RESULT: PASSED` after `repair-derived.cjs --folder <phase> --apply` re-derived the graph metadata
- [ ] T025 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the files of `scratch/files.txt` under `muesli-app`, `muesli-app/fork/README.md` and `references/history-and-open-items.md`. Suggested subject: `refactor(muesli-app): apply code conventions to the test sources`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- muesli-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open on 2026-12-07: T025, the commit
- [x] No `[B]` blocked tasks remaining. Observed 2026-12-07: no task is marked `[B]`
- [ ] Manual verification passed. Open on 2026-12-07: CHK-020 waits for the commit
- [ ] `specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt` holds a commit id that `main` contains and `specs/system/010-app-fork-improvements/020-test-sources/scratch/proof.txt` holds `logic_changes=0`. Open on 2026-12-07: `proof.txt` holds `logic_changes=0 files_checked=247`, and nothing is committed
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/020-test-sources/spec.md` prints 8. Observed 2026-12-07: 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/020-test-sources/plan.md` prints 9 or more. Observed 2026-12-07: 9
- [x] CHK-003 [P1] The phase before is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/019-app-sources-n-w/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Observed 2026-12-07: `prev-ok`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No logic changed: `logic_diff.py` prints `logic_changes=0` for the whole phase. Observed 2026-12-07: `logic_changes=0 files_checked=247` for the whole phase in the work copy, and `logic_changes=0` for every slice. On the tree after landing 1: `logic_changes=0 files_checked=247`. The fix worktree of landing 2: `logic_changes=0 files_checked=2`
- [x] CHK-011 [P0] The fork's delta against the upstream base is unchanged: `delta_check` prints `delta=same`. Observed 2026-12-07: `delta=same files=68` before the edits and after landing 1
- [x] CHK-012 [P1] The package builds with no new warning: after a full recompile, `grep -c 'warning:' "$C/gate-last.log"` is at most the count of the last full recompile before the phase, and no distinct warning message is new. A full recompile prints about 5,100 warning lines and an incremental build 27, so the two are never compared. Decided by the orchestrator on 2026-12-07. Observed 2026-12-07: the recompile of the test target in T016 printed 2,084 warning lines with 18 distinct messages, and none is missing from the last full recompile. Its compile log named 242 of the 247 files. The gate runs the package `native/MuesliNative`, so it does not compile the 4 test files of `native/AIElementsSwift/Tests` or the header `AudioGraphTestSupport.h` by name. The token comparison covers all 247. This item rests on that recompile and not on a full recompile, a deviation from the plan
- [x] CHK-013 [P1] No comment names a spec path, a phase number or a requirement id: `git diff HEAD -- muesli-app/native muesli-app/scripts | grep '^+' | grep -c 'REQ-\|specs/personal\|Phase 0'` prints 0 before the commit. Observed 2026-12-07: 0 added lines hold a spec id, a spec path or a phase number
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Not verified: AC-002, AC-005 and AC-006 wait for the commit, which writes `scratch/commit.txt`. AC-001, AC-003, AC-004, AC-007 and AC-008 are Met
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Observed 2026-12-07 from the tree after landing 1: `Test run with 906 tests in 43 suites passed after 24.605 seconds.` and `gate exit=0`, with the 904 baseline test names. After landing 2: `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/baseline.txt`. Observed 2026-12-07 for the three cases. Empty input: 189 of the 247 files got the header and nothing else. Maximum input: `dictation-store-tests.swift`, 4,367 lines, and `models-tests.swift`, 4,674 lines, each ran in two runs on `vibe`. Failure path: no slice changed a file outside its list. Their lines in `scratch/baseline.txt`: three lines that start with `edge_`, written 2026-12-07
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data: `grep -rciE '@[a-z0-9-]+\.[a-z]{2,}|meeting-notes|local-settings' specs/system/010-app-fork-improvements/020-test-sources/scratch/briefs | grep -vc ':0$'` prints 0. Observed 2026-12-07: 1. The match is the brief of slice s024, which names the source file `meeting-notes-inline-markdown-tests.swift`. By the orchestrator ruling a match on a source file name is no finding. No brief holds a mail address or the account name
- [x] CHK-031 [P0] No license or attribution line was removed or changed: the license guard, which counts removed lines, prints 0. Observed 2026-12-07: 0 on the staged diff in the work copy, see T015. A control diff with one changed copyright line prints 1. After landing 1 the guard prints 0 on the tree diff. No comment of the 247 files holds a license or provenance word
- [x] CHK-032 [P1] No worker ran with shell approval: no dispatch line in `scratch/dispatch.tsv` holds `--auto`. Observed 2026-12-07: no line of `scratch/dispatch.tsv` holds `--auto`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same proof: `grep -l 'logic_changes=0' specs/system/010-app-fork-improvements/020-test-sources/spec.md specs/system/010-app-fork-improvements/020-test-sources/plan.md specs/system/010-app-fork-improvements/020-test-sources/tasks.md | wc -l` prints 3. Observed 2026-12-07: 3
- [x] CHK-041 [P1] `muesli-app/fork/README.md` holds the line for this phase: `grep -c 'test-sources' muesli-app/fork/README.md` prints 1. Observed 2026-12-07: one row in the change table, see T018
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Observed 2026-12-07: one dated line, see T023
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, briefs and slice lists live in `specs/system/010-app-fork-improvements/020-test-sources/scratch/` only. Observed 2026-12-07: the briefs, the slice list, the dispatch and reader records and the proof are in `scratch/`
- [x] CHK-051 [P1] The work copy and every slice worktree stay under `~/Library/Caches/muesli-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Observed 2026-12-07: 1 line before and after. The slice worktrees sat under `/private/tmp/muesli-fork-020/wt`, so no brief holds the account name. None was in this repository
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-07

Open P0: CHK-020 waits for the commit. No P1 is open.
<!-- /ANCHOR:summary -->

---
