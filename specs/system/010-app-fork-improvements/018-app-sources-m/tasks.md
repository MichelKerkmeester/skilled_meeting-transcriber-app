---
title: "Tasks: Phase 18: app-sources-m"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "app sources m tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 18: app-sources-m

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

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`muesli-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/017-app-sources-a-l/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- muesli-app scripts/fork.sh` prints nothing. Done 2026-12-07: `prev-ok`, with `main` and `origin/main` at `e393fbb`, and the status command printed nothing.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Done 2026-12-07: the `devin` model count is 1, `codex-cli 0.174.0`, `vibe 3.2.1`, `opencode v2.4.5` and the model count is 1. The read-only canaries replied `CANARY-DEVIN-OK`, `CANARY-GO-OK` and `CANARY-CODEX-OK` with `turn.completed`. The `devin` quota is back. One `devin` edit canary in a throwaway git folder changed the one comment it was asked to change and nothing else.
- [x] T003 Seed the work copy from the tree and fetch the upstream base (`$A`, `$U`). Verify: `work_copy && upstream_base && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1. Done 2026-12-07: `tree-ok` and 1 commit in the work copy.
- [x] T004 Confirm the fork's logic delta is the recorded one before any edit (`muesli-app/fork/conversion/fork-delta.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `delta=same files=54`.
- [x] T005 Build the file list of this phase (`scratch/files.txt`). Verify: `python3 -I "$K/plan_slices.py" list "$A" 'native/MuesliNative/Sources/MuesliNativeApp/m*.swift' > specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt && wc -l < specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt` prints 106. Done 2026-12-07: `scratch/files.txt` holds 106 paths, 56,562 lines.
- [x] T006 Record the violations before the phase (`scratch/baseline.txt`). Verify: `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt | tail -n 1` prints `violations=<n>` with n above 0. Write the line into `scratch/baseline.txt`. Done 2026-12-07: `violations=124`, with 106 `header-missing`, 12 `comment-trailing`, 3 `comment-lowercase` and 3 `comment-issue-id`. The advice rule `comment-history` counts 28. The checker over the whole app printed `violations=831`.
- [x] T007 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 20.448 seconds.` and `gate exit=0`. The 904 passed test names are in `scratch/gate-names-before.txt`. The tool tests printed `Ran 244 tests` and `OK`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Apply the mechanical layer in the work copy and commit it there as `wip-mechanical` (`$A`). Verify: `python3 -I "$K/apply_mechanical.py" --repo "$A" --files "$PWD/specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt" --renames "$K/renames.json" && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=<n>`, then `git -C "$A" add -A -f && git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm wip-mechanical`. Done 2026-12-07: with `--renames` the tool printed `changed=106 headers=106 capitalized=3 moved=12 skipped=0`, then `logic_changes=0 files_checked=106`. The orchestrator read the 3 capitalized lines in context and kept all 3: `// Frontmost`, `// A handoff worker that slipped past...` and `// Exactly one degraded/recovered signal pair...`. None starts with a code name, a command, a flag or a variable. The 12 moved trailing comments were read too, and each sits directly above its own code line. The record is `scratch/capitalized-check.txt` and `scratch/capitalized.tsv`. A second tool pass printed `changed=0 headers=0 capitalized=0 moved=0 skipped=0`. The result was committed in the work copy as `wip-mechanical`.
- [x] T009 Cut the list into slices (`scratch/slices.tsv`). Verify: `python3 -I "$K/plan_slices.py" slices specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt --max-lines 3000 --executors vibe,go > specs/system/010-app-fork-improvements/018-app-sources-m/scratch/slices.tsv && python3 -I "$K/plan_slices.py" verify specs/system/010-app-fork-improvements/018-app-sources-m/scratch/slices.tsv specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt` prints `slices-ok` with about 19 slices. Done 2026-12-07: `slices-ok` with 19 slices.
- [x] T010 Write one brief per slice from the four parts of the Design Contract (`scratch/briefs/`). Verify: `ls specs/system/010-app-fork-improvements/018-app-sources-m/scratch/briefs | wc -l` equals the slice count and `grep -L 'BANNED OPERATIONS' specs/system/010-app-fork-improvements/018-app-sources-m/scratch/briefs/* | wc -l` prints 0. Done 2026-12-07: 25 briefs for 19 slices, each with `BANNED OPERATIONS`. The two long files have one brief per run: two for the 3,106-line `models.swift` and six for the 15,562-line `muesli-controller.swift`. The brief also tells a worker to keep a comment that gives a unit, a value or a limit, to copy a label's words letter by letter and to keep a code name's spelling in a label. [DEVIATION: 25, not 19.]
- [x] T011 [P] Dispatch the slices in waves of at most 18 workers, 6 on `go`, 6 on `vibe` and 6 on `devin`, each in its own worktree from `slice_open` (`$W`). Verify: every row of `scratch/dispatch.tsv` holds a PID, a run folder and an outcome of `finished`. Done 2026-12-07: 25 write dispatches, all finished. 16 ran on `vibe` for 10 slices, with `muesli-controller.swift` in six runs and `models.swift` in two. 6 ran on `go`: s002, s006, s010, s014, s016 and s018. 3 ran on `devin`: s004, s008 and s012, each verified by its diff. No `429` or `402` on any route and no retry. `vibe` was dispatched first: 5 slices and the two long-file chains, then 3 more slices about 4 minutes later. `go` never ran above 3 workers. At most 10 workers ran at once. [DEVIATION: the ceiling of 18 with `go` capped at 3 and `vibe` first follows the orchestrator rulings of phase 017, not the split of 6, 6 and 6 written here. `muesli-controller.swift` ran on `vibe` in six runs, not on `go`, and each run read its own 2,600 lines and not the whole file. s004, s008 and s012 were planned for `go` and ran on `devin`. Every other slice ran on its planned route. Slice worktrees sat under `/private/tmp/muesli-fork-018/wt`, so no brief holds the account name.]
- [x] T012 Check every slice, with one retry on another route for a slice that fails (`$W`). Verify: for each slice, `slice_check <slice> <its list>` prints `logic_changes=0` and `violations=0`. Done 2026-12-07: every slice printed `logic_changes=0` and `violations=0`, with 0 files outside its list. No check retry ran.
- [x] T013 Have a different model read the reworded comments of every checked slice, then merge the slice (`scratch/reader.tsv`). Follow the paragraph Second reader in `plan.md`: `reader_items <slice>` gives the items, the reader gets `slice.diff` and `items.txt` in a fresh folder, a slice from `go`, `vibe` or `devin` is read on `codex` and a slice from `codex` on `go`. Check each return by its four marks before using it. A `changed` comment is rewritten once by its writer's route and read again. A second `changed` puts it back to its original wording. Verify: `wc -l < specs/system/010-app-fork-improvements/018-app-sources-m/scratch/reader.tsv` equals `wc -l < specs/system/010-app-fork-improvements/018-app-sources-m/scratch/slices.tsv`, and `awk -F'\t' '($8!="none" && $8!="clean" && $8!="reread" && $8!="restored") || ($8!="none" && $7!="changed")' specs/system/010-app-fork-improvements/018-app-sources-m/scratch/reader.tsv | wc -l` prints 0. Then `slice_merge <slice> <its list>` exits 0 for every slice and `git -C "$A" worktree list | wc -l` prints 1 at the end. Done 2026-12-07: `scratch/reader.tsv` holds 19 rows for 19 slices, the awk check prints 0 and the work copy holds 1 worktree. 9 slices held reworded comments, 45 items in all, read on `codex`. It judged all 45 `same`, and all 9 control comments came back `changed`. All 10 read returns were valid by the four marks on the first return. The outcome is `clean` 9 times and `none` 10 times, with no `reread` and no `restored`. 41 of the 45 items are existing `// MARK:` labels that got a number and capitals. 4 are real rewordings: three removed issue numbers, `#322` in `meeting-mic-recording.swift`, `#632` in a `///` line and `#598` in `muesli-controller.swift`, and one removed history word, `historically` in `muesli-setting.swift`. The orchestrator made three comment edits itself, each inside a slice worktree before its read: it numbered the 8 existing `// MARK:` labels of `muesli-controller.swift` by script before its six runs, renamed a repeated label in `meeting-participants-view.swift` to `3. UI IMPORTS`, and numbered the label `Markdown → HTML (kept for tests)` in `meeting-exporter.swift` as 5, with the two labels after it as 6 and 7. [DEVIATION: s005 was read twice, because the orchestrator numbered one label after the first read. Its row in `scratch/reader.tsv` is the second read, of the final diff: 18 items, 18 `same`, control caught. The first return is kept as `scratch/reader/s005-r1.txt`. That makes 10 read dispatches for 9 slices.] After the review one more read ran on `codex`, of the one comment the orchestrator reworded, kept as `scratch/reader/s000.txt`: 1 item, `same`, control caught. `codex` ran 11 read dispatches in all, every one valid on its first return, and all 10 controls were caught.
- [x] T014 Fold the mechanical commit back and prove the whole phase (`scratch/proof.txt`). Verify: `git -C "$A" reset -q --soft HEAD~1 && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=106` and `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt | tail -n 1` prints `violations=0`. Write both lines into `scratch/proof.txt`. Done 2026-12-07: `logic_changes=0 files_checked=106` and `violations=0`, both in `scratch/proof.txt`. The landed diff holds 106 files, 720 lines added and 67 removed. 54 files got the header and nothing else. All 50 files of 200 lines or more hold numbered dividers, numbered 1 to N with no gap and no repeated label. 331 numbered dividers were added and 41 existing labels were numbered.
- [x] T015 Run the license guard on the staged diff (`$A`). Verify: `git -C "$A" diff --cached HEAD | grep -E '^-' | grep -vE '^--- (a/|/dev/null)' | grep -ciE 'copyright|licen[sc]e|vendored from|adapted from|ported from|generated by|swift-tools-version'` prints 0. A changed line shows as a removed one. An added line is not counted. Done 2026-12-07: the guard prints 0. A control diff with one changed copyright line prints 1. After the second landing the guard prints 0 on the tree diff. The 19 lines with a license or provenance word in the 106 files are identical before and after.
- [x] T016 Run the whole list against the work copy until green (`$A`). Verify: `gate "$(gate_list)" "$A"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07 in two runs. Run 1 compiled the app target first and printed `Test run with 906 tests in 43 suites passed after 22.610 seconds.` and `gate exit=0`, but its log held 820 of the 904 pass lines, all 820 in the baseline, with no failure line. Run 2, with no compile, printed `Test run with 906 tests in 43 suites passed after 21.976 seconds.` and `gate exit=0`, its log held all 904 names and the diff against the baseline is empty. The recompile of the app target compiled all 106 changed files and printed 312 warning lines with 18 distinct messages. None is new against the 66 of the last full recompile. [DEVIATION: the first run had an incomplete log, 865 `passed after` lines where a full log holds 948, at a load average of 6.3, so it was run again. The gate command is unchanged.]
- [x] T017 Land the change in the tree (`muesli-app`). Verify: `land "app-sources-m"` prints `tree-ok` and `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `tree-ok` and `delta=same files=54`. `land` ran two times in all. The second, `land "app-sources-m-review-fixes"`, carried the review fixes through the work copy, comments only: 11 files, 52 lines changed. The fix worktree printed `logic_changes=0 files_checked=11` and `violations=0`, and `land` printed `tree-ok`. The landed diff of the phase is still 106 files, 720 lines added and 67 removed. After landing 2, on the tree: `delta=same files=54`, `logic_changes=0 files_checked=106` from `logic_diff.py --repo . --base HEAD --worktree`, and `violations=0` over the 106 files. The checker over the whole app prints `violations=707`, down from 831. A second tool pass over the tree prints `changed=0 headers=0 capitalized=0 moved=0 skipped=0`. [DEVIATION: two landings, not one.]
- [x] T018 Add the line for this phase to the change table (`muesli-app/fork/README.md`). Verify: `grep -c 'app-sources-m' muesli-app/fork/README.md` prints 1. Done 2026-12-07: one row in the change table.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T019 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 21.319 seconds.` and `gate exit=0`. The 904 passed test names equal the baseline list, and `scratch/gate-names-diff.txt` is empty. The flaky timer suites did not fail in any run. The gate ran again after landing 2: `Test run with 906 tests in 43 suites passed after 22.584 seconds.` and `gate exit=0`, with the same 904 names, and `scratch/gate-names-diff.txt` is empty.
- [x] T020 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Done 2026-12-07: `build exit=0`. The last line reads `ok    ~/Library/Caches/muesli-fork/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers`. Nothing was installed. The build ran again after landing 2 and printed `build exit=0` and the same `ok` line.
- [x] T021 Confirm the landed change stays inside this phase's list (`muesli-app`). Verify: `git status --short -- muesli-app | cut -c4- | sed 's#^muesli-app/##' | grep -vxFf specs/system/010-app-fork-improvements/018-app-sources-m/scratch/files.txt | grep -vc '^fork/README.md$'` prints 0. Done 2026-12-07: the count is 0. The working tree holds 106 Swift files, one row in `muesli-app/fork/README.md` and one line in `references/history-and-open-items.md`, nothing staged. `scratch/commit-paths.txt` holds the 108 paths.
- [x] T022 Run the short deep review with two lineages of three iterations on the landed diff of this phase (`specs/system/013-phase-reviews/review/`). The review runs in a scratch clone, as the paragraph Review route in `plan.md` says, never in this repository. Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Done 2026-12-07: part `013-phase-reviews-pt-11`, run in a scratch clone at `e393fbb` with the diff of the 108 paths applied, `compared=108 different=0`. The scope was 28 sampled code files and 4 docs. `go` and `vibe` each finished three iterations on the first attempt, `fanout exit=0`. `orchestration-summary.json` lists both lineages as succeeded and `fanout-attribution.md` lists both with three iterations. `review-report.md` names the verdict: FAIL from the `coverage` terminal gate, which failed in the `vibe` lineage after three iterations, with P0 0, P1 0 and P2 2. No finding makes it fail. The read-only gate review of the implement workflow, one Opus worker over the diff of landing 1, returned `COMMENTED` with P0 0, P1 0 and 4 P2. Triage in `scratch/review-triage.txt`: 6 distinct P2 findings, 4 fixed through the second landing and 2 accepted as fact. The gate, the build, the delta check, the logic comparison, the checker and the license guard ran again after landing 2. The part is copied into this repository and the clone is deleted. `ls -la .skilled .opencode .pi .vibe` prints the same four lines before the phase and after the clone was removed. [DEVIATION: four P2 findings were fixed, though the task names P0 and P1. `synthesis-closeout.cjs` did not run: the orchestrator ran the merge and the verdict script and wrote the review report by hand, as in phases 016 and 017.]
- [x] T023 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'app-sources-m' references/history-and-open-items.md` prints 1 or more. Done 2026-12-07: one dated line in the timeline.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/018-app-sources-m`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/018-app-sources-m --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done 2026-12-07: the first run failed on stale generated metadata only, `SOURCE_FINGERPRINT_MISMATCH` in `graph-metadata.json`. `repair-derived.cjs --folder <this folder> --apply` printed `inspected=1 repaired=1 failed=0`, as in phases 016 and 017. The next run printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED` with exit 0. `.skilled` is present and no link was created.
- [ ] T025 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the files of `scratch/files.txt` under `muesli-app`, `muesli-app/fork/README.md` and `references/history-and-open-items.md`. Suggested subject: `refactor(muesli-app): apply code conventions to the app sources m`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- muesli-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open on 2026-12-07: T024 and T025, the commit
- [x] No `[B]` blocked tasks remaining. Observed 2026-12-07: no task is marked `[B]`
- [ ] Manual verification passed. Open on 2026-12-07: CHK-020 waits for the commit. CHK-012, CHK-022, CHK-030 and CHK-031 are verified
- [ ] `specs/system/010-app-fork-improvements/018-app-sources-m/scratch/commit.txt` holds a commit id that `main` contains and `specs/system/010-app-fork-improvements/018-app-sources-m/scratch/proof.txt` holds `logic_changes=0`. Open on 2026-12-07: `proof.txt` holds `logic_changes=0 files_checked=106`, and nothing is committed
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/018-app-sources-m/spec.md` prints 8. Observed 2026-12-07: 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/018-app-sources-m/plan.md` prints 9 or more. Observed 2026-12-07: 9
- [x] CHK-003 [P1] The phase before is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/017-app-sources-a-l/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Observed 2026-12-07: `prev-ok`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No logic changed: `logic_diff.py` prints `logic_changes=0` for the whole phase. Observed 2026-12-07: `logic_changes=0 files_checked=106` for the whole phase in the work copy, and `logic_changes=0` for every slice. On the tree, after landing 1 and after landing 2: `logic_changes=0 files_checked=106`
- [x] CHK-011 [P0] The fork's delta against the upstream base is unchanged: `delta_check` prints `delta=same`. Observed 2026-12-07: `delta=same files=54` before the edits, after landing 1 and after landing 2
- [x] CHK-012 [P1] The package builds with no new warning: after a full recompile, `grep -c 'warning:' "$C/gate-last.log"` is at most the count of the last full recompile before the phase, and no distinct warning message is new. A full recompile prints about 5,100 warning lines and an incremental build 27, so the two are never compared. Decided by the orchestrator on 2026-12-07. Observed 2026-12-07: the recompile of the app target in T016 compiled all 106 changed files and printed 312 warning lines with 18 distinct messages. None is new against the 66 distinct messages of the last full recompile. This was a recompile of the app target and not a full recompile. It counts for this item by the orchestrator ruling of phase 017
- [x] CHK-013 [P1] No comment names a spec path, a phase number or a requirement id: `git diff HEAD -- muesli-app/native muesli-app/scripts | grep '^+' | grep -c 'REQ-\|specs/personal\|Phase 0'` prints 0 before the commit. Observed 2026-12-07: 0 added lines hold a spec id, a spec path or a phase number
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Not verified: three rows are not Met. AC-002, AC-005 and AC-006 wait for the commit. AC-001, AC-003, AC-004, AC-007 and AC-008 are Met
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Observed 2026-12-07 from the tree: `Test run with 906 tests in 43 suites passed after 21.319 seconds.` and `gate exit=0`, with the 904 baseline test names. After landing 2: `Test run with 906 tests in 43 suites passed after 22.584 seconds.` and `gate exit=0`, with the same 904 names
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/baseline.txt`. Observed 2026-12-07: three edge-case lines. Empty input: 54 of the 106 files got the three header lines and nothing else. Maximum input: `muesli-controller.swift`, 15,562 lines, was one slice in six runs of 2,600 lines, and `models.swift`, 3,106 lines, one slice in two runs. Failure path: no slice changed a file outside its list, so `slice_merge` never printed its refusal, and each slice printed `outside: 0` before its merge
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data: `grep -rciE '@[a-z0-9-]+\.[a-z]{2,}|meeting-notes|local-settings' specs/system/010-app-fork-improvements/018-app-sources-m/scratch/briefs | grep -vc ':0$'` prints 0. Observed 2026-12-07: the command prints 1, not 0. The brief of s007 lists the source path `meeting-notes-view.swift`, which the pattern `meeting-notes` matches. That is a file name of the app, not private data. No brief holds a mail address or the account name. [DEVIATION: the literal check prints 1, for a source file name.]
- [x] CHK-031 [P0] No license or attribution line was removed or changed: the license guard, which counts removed lines, prints 0. Observed 2026-12-07: 0 on the staged diff in the work copy, see T015. A control diff with one changed copyright line prints 1. After landing 2 the guard prints 0 on the tree diff, and the 19 lines with a license or provenance word are identical before and after
- [x] CHK-032 [P1] No worker ran with shell approval: no dispatch line in `scratch/dispatch.tsv` holds `--auto`. Observed 2026-12-07: no line holds `--auto`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same proof: `grep -l 'logic_changes=0' specs/system/010-app-fork-improvements/018-app-sources-m/spec.md specs/system/010-app-fork-improvements/018-app-sources-m/plan.md specs/system/010-app-fork-improvements/018-app-sources-m/tasks.md | wc -l` prints 3. Observed 2026-12-07: 3
- [x] CHK-041 [P1] `muesli-app/fork/README.md` holds the line for this phase: `grep -c 'app-sources-m' muesli-app/fork/README.md` prints 1. Observed 2026-12-07: one row in the change table, see T018
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Observed 2026-12-07: one dated line, see T023
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, briefs and slice lists live in `specs/system/010-app-fork-improvements/018-app-sources-m/scratch/` only. Observed 2026-12-07: the briefs, the slice list, the dispatch and reader records and the proof are in `scratch/`
- [x] CHK-051 [P1] The work copy and every slice worktree stay under `~/Library/Caches/muesli-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Observed 2026-12-07: 1 line before and after. The slice worktrees sat under `/private/tmp/muesli-fork-018/wt`, so no brief holds the account name. None was in this repository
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
<!-- /ANCHOR:summary -->

---
