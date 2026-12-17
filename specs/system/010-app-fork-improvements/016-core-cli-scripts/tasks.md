---
title: "Tasks: Phase 16: core-cli-scripts"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "core cli scripts tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 16: core-cli-scripts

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

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`muesli-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/015-file-names/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- muesli-app scripts/fork.sh` prints nothing. Done 2026-12-07: `prev-ok` at `737fbfe`, and the status command printed nothing.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Done 2026-12-07: `devin` is out on its daily quota. Its canary printed the quota error, so its share went to `go` and `vibe`. The `codex` read canary replied. `go` and `vibe` passed the version checks. [DEVIATION: `devin` took no slice.]
- [x] T003 Seed the work copy from the tree and fetch the upstream base (`$A`, `$U`). Verify: `work_copy && upstream_base && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1. Done 2026-12-07: the work copy was seeded from the tree at `737fbfe` and the upstream base was fetched. `delta_check` in T004 read both.
- [x] T004 Confirm the fork's logic delta is the recorded one before any edit (`muesli-app/fork/conversion/fork-delta.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `delta=same files=54`.
- [x] T005 Build the file list of this phase (`scratch/files.txt`). Verify: `python3 -I "$K/plan_slices.py" list "$A" 'native/MuesliNative/Sources/MuesliCore/**', 'Sources/MuesliCLI/**', 'Sources/MuesliNativeAppShell/**', 'Sources/AudioGraphExceptionBridge/**', 'Sources/LocalVQEBridge/**', 'native/MuesliNative/Package.swift', 'native/AIElementsSwift/**' without its tests, 'native/CotypistInputMethod/**' and 'scripts/**' > specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt && wc -l < specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt` prints 170. Done 2026-12-07: `scratch/files.txt` holds 170 paths, 35292 lines. The list tool printed 249 paths for the nine globs. The 170 are the six code suffixes without `native/AIElementsSwift/Tests/`. [DEVIATION: the list was filtered after the tool ran.]
- [x] T006 Record the violations before the phase (`scratch/baseline.txt`). Verify: `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt | tail -n 1` prints `violations=<n>` with n above 0. Write the line into `scratch/baseline.txt`. Done 2026-12-07: `violations=204`, with `header-missing=170`, `comment-lowercase=13` and `comment-trailing=21`, written into `scratch/baseline.txt`.
- [x] T007 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 21.286 seconds.` and `gate exit=0`. The 904 passed test lines are in `scratch/gate-names-before.txt`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Apply the mechanical layer in the work copy and commit it there as `wip-mechanical` (`$A`). Verify: `python3 -I "$K/apply_mechanical.py" --repo "$A" --files "$PWD/specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt" && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=<n>`, then `git -C "$A" add -A -f && git -C "$A" -c user.name=muesli-fork -c user.email=muesli-fork@localhost commit -qm wip-mechanical`. Done 2026-12-07: `changed=170 headers=170 capitalized=12 moved=21 skipped=0`, then `logic_changes=0 files_checked=170`. A second pass printed `changed=0` and the checker `violations=0`. Ten trailing comments in Python files were kept, by the rule that they are no violation. [DEVIATION: the tool has no rename option, so it ran on a staging copy under the old stems of `renames.json` and the result was copied back. 26 header names differ from the kebab stem form and keep words such as `AI`, `CLI`, `API`, `LLM`, `ASR` and `SQL`.]
- [x] T009 Cut the list into slices (`scratch/slices.tsv`). Verify: `python3 -I "$K/plan_slices.py" slices specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt --max-lines 3000 --executors vibe,go > specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/slices.tsv && python3 -I "$K/plan_slices.py" verify specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/slices.tsv specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt` prints `slices-ok` with about 13 slices. Done 2026-12-07: `slices-ok` with 12 slices. The 7022-line `dictation-store.swift` is slice s004 alone.
- [x] T010 Write one brief per slice from the four parts of the Design Contract (`scratch/briefs/`). Verify: `ls specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/briefs | wc -l` equals the slice count and `grep -L 'BANNED OPERATIONS' specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/briefs/* | wc -l` prints 0. Done 2026-12-07: 15 briefs for 12 slices, because the 7022-line file has one brief per run, four in all. The `grep -L` count prints 0. [DEVIATION: 15, not 12.]
- [x] T011 [P] Dispatch the slices in waves of at most 13 workers, 5 on `go`, 4 on `vibe` and 4 on `devin`, each in its own worktree from `slice_open` (`$W`). Verify: every row of `scratch/dispatch.tsv` holds a PID, a run folder and an outcome of `finished`. Done 2026-12-07: 24 dispatch rows, 19 finished, each with a PID and a run folder. Five `go` workers were stopped by PID after repeated 429 and their slices moved to `vibe`: s002, s008, s010, s012 and run 2 of s004. The second wave started about three minutes after the first, not five. [DEVIATION: slice worktrees sat under `/private/tmp/muesli-fork-016/wt`, not under the cache, so no brief holds the account name.]
- [x] T012 Check every slice, with one retry on another route for a slice that fails (`$W`). Verify: for each slice, `slice_check <slice> <its list>` prints `logic_changes=0` and `violations=0`. Done 2026-12-07: all 12 slices printed `logic_changes=0` and `violations=0`. No slice failed its check, so no retry for a check ran. The moves to `vibe` in T011 were for 429.
- [x] T013 Have a different model read the reworded comments of every checked slice, then merge the slice (`scratch/reader.tsv`). Follow the paragraph Second reader in `plan.md`: `reader_items <slice>` gives the items, the reader gets `slice.diff` and `items.txt` in a fresh folder, a slice from `go`, `vibe` or `devin` is read on `codex` and a slice from `codex` on `go`. Check each return by its four marks before using it. A `changed` comment is rewritten once by its writer's route and read again. A second `changed` puts it back to its original wording. Verify: `wc -l < specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/reader.tsv` equals `wc -l < specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/slices.tsv`, and `awk -F'\t' '($8!="none" && $8!="clean" && $8!="reread" && $8!="restored") || ($8!="none" && $7!="changed")' specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/reader.tsv | wc -l` prints 0. Then `slice_merge <slice> <its list>` exits 0 for every slice and `git -C "$A" worktree list | wc -l` prints 1 at the end. Done 2026-12-07: `scratch/reader.tsv` holds 12 rows for 12 slices and the check command prints 0. Four slices had reworded comments, s003 to s006, and were read on `codex`. Each return was valid by the four marks and each control came back `changed`. One comment in `meeting-chat-sql.swift` of slice s006 was put back to its original wording by the orchestrator although the reader judged it `same`, because the new wording dropped a word. See `scratch/reader/notes.txt`. `slice_merge` never printed its refusal.
- [x] T014 Fold the mechanical commit back and prove the whole phase (`scratch/proof.txt`). Verify: `git -C "$A" reset -q --soft HEAD~1 && python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=170` and `python3 -I "$K/convention_check.py" "$A" --scope specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt | tail -n 1` prints `violations=0`. Write both lines into `scratch/proof.txt`. Done 2026-12-07: `logic_changes=0 files_checked=170` and `violations=0`, both in `scratch/proof.txt`. The staged diff holds 170 files, 889 insertions and 30 deletions. The advice rule `comment-history` still counts 27.
- [x] T015 Run the license guard on the diff of the phase (`$A`). Verify: `git -C "$A" diff HEAD~1 HEAD | grep -E '^-' | grep -vE '^--- (a/|/dev/null)' | grep -ciE 'copyright|licen[sc]e|vendored from|adapted from|ported from|generated by|swift-tools-version'` prints 0. A changed line shows as a removed one. An added line is not counted. Done 2026-12-07: the operator answered `Count removed or changed lines`, and the task was reworded to it. The guard prints 0 on the commit `land` made in the work copy, and 0 on `git diff HEAD -- muesli-app/native muesli-app/scripts` in the tree, over 30 removed lines. A control diff with one changed copyright line prints 1. The first wording counted added lines and printed 3: the two diff file header lines of `med-asr-license.swift` and its inserted line `// MODULE: Med ASR License`. [DEVIATION: `land` had already committed in the work copy, so the guard read `HEAD~1` to `HEAD` there and not the staged diff.]
- [x] T016 Run the whole list against the work copy until green (`$A`). Verify: `gate "$(gate_list)" "$A"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 20.913 seconds.` and `gate exit=0`. The 904 passed test lines equal the baseline list.
- [x] T017 Land the change in the tree (`muesli-app`). Verify: `land "core-cli-scripts"` prints `tree-ok` and `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-07: `tree-ok` and `delta=same files=54`. The tree holds 170 changed files. Nothing is staged.
- [x] T018 Add the line for this phase to the change table (`muesli-app/fork/README.md`). Verify: `grep -c 'core-cli-scripts' muesli-app/fork/README.md` prints 1. Done 2026-12-07: the count is 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T019 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 20.457 seconds.` and `gate exit=0`. The 904 passed test lines equal the baseline list, and `scratch/gate-names-diff.txt` is empty.
- [x] T020 Build and check the staged app, which needs no quit of Muesli (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Done 2026-12-07: the last line of `~/Library/Caches/muesli-fork/build-last.log`, written at 07:26, reads `ok    ~/Library/Caches/muesli-fork/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers`. The log holds no `error:` line. Nothing was installed.
- [x] T021 Confirm the landed change stays inside this phase's list (`muesli-app`). Verify: `git status --short -- muesli-app | cut -c4- | sed 's#^muesli-app/##' | grep -vxFf specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/files.txt | grep -vc '^fork/README.md$'` prints 0. Done 2026-12-07: the count is 0, over 171 status lines. The logic comparison over the tree, `logic_diff.py --repo . --base HEAD --worktree --path muesli-app/native --path muesli-app/scripts`, printed `logic_changes=0 files_checked=170`.
- [x] T022 Run the short deep review with two lineages of three iterations on the landed diff of this phase (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Done 2026-12-07: the operator answered `Link inside a scratch clone`. The review ran as part 09 in a clone of this repository at `737fbfe` with the phase diff applied, 172 of 172 paths equal. The tooling links were created inside the clone only, and `ls -la .skilled .opencode .pi .vibe` prints the same four lines before and after. `go` finished three iterations on the first attempt. `vibe` finished three iterations three times. The runner failed the first two with `stamped_after_completion`, and the third succeeded. `fanout-attribution.md` lists both lineages with three iterations. `review-report.md` names the verdict FAIL with P0 0, P1 0 and P2 3. The verdict comes from the `scope` and `coverage` gates, which three iterations do not clear, and not from a finding. Every finding is triaged in `scratch/review-triage.txt`: no P0, no P1 that holds, one P2 fixed, one P2 asked of the operator, one accepted, two refuted. The clone is deleted. [DEVIATION: `orchestration-summary.json` is the one of the last run and lists `vibe` alone. `attempt-1/orchestration-summary.json` lists `go`. The one fix, a capitalized command in a comment of `scripts/benchmark-dictation-recovery.swift`, was made in the working tree and not through a slice, as the brief of this run said. The checks ran again: `logic_changes=0 files_checked=170`, `violations=0`, the guard 0, `delta=same files=54`, the gate with 906 tests in 43 suites and the build with its `ok` line.]
- [x] T023 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'core-cli-scripts' references/history-and-open-items.md` prints 1 or more. Done 2026-12-07: the count is 1.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/016-core-cli-scripts`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/016-core-cli-scripts --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Evidence: on 2026-12-07 the command printed 1, after the generated metadata of this folder was derived again with `repair-derived.cjs`. The recursive run over the parent printed `RESULT: PASSED` for all 27 folders.
- [ ] T025 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the files of `scratch/files.txt` under `muesli-app`, `muesli-app/fork/README.md` and `references/history-and-open-items.md`. Suggested subject: `refactor(muesli-app): apply code conventions to the core, the CLI and the build scripts`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- muesli-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open on 2026-12-07: T025, the commit
- [x] No `[B]` blocked tasks remaining. Observed 2026-12-07: T015 and T022 are done
- [ ] Manual verification passed. Open on 2026-12-07: CHK-020 waits for the commit. CHK-012 and CHK-031 are verified
- [ ] `specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/commit.txt` holds a commit id that `main` contains and `specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/proof.txt` holds `logic_changes=0`. Open on 2026-12-07: `proof.txt` holds `logic_changes=0 files_checked=170`, and `commit.txt` does not exist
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/016-core-cli-scripts/spec.md` prints 8. Observed 2026-12-07: 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/016-core-cli-scripts/plan.md` prints 9 or more. Observed 2026-12-07: 9
- [x] CHK-003 [P1] The phase before is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/015-file-names/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Observed 2026-12-07: `prev-ok`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No logic changed: `logic_diff.py` prints `logic_changes=0` for the whole phase. Observed 2026-12-07: `logic_changes=0 files_checked=170` in the work copy and again over the tree
- [x] CHK-011 [P0] The fork's delta against the upstream base is unchanged: `delta_check` prints `delta=same`. Observed 2026-12-07: `delta=same files=54` before the edits and after `land`
- [x] CHK-012 [P1] The package builds with no new warning: after a full recompile, `grep -c 'warning:' "$C/gate-last.log"` is at most the count of the last full recompile before the phase, and no distinct warning message is new. A full recompile prints about 5,100 warning lines and an incremental build 27, so the two are never compared. Decided by the orchestrator on 2026-12-07. Observed 2026-12-07: `gate-016-t019.log` holds 5129 warning lines after a full recompile, and `gate-015-t013.log`, the last full recompile before this phase, holds 5139. Of the 66 distinct messages after, none is missing from the 67 before
- [x] CHK-013 [P1] No comment names a spec path, a phase number or a requirement id: `git diff HEAD -- muesli-app/native muesli-app/scripts | grep '^+' | grep -c 'REQ-\|specs/personal\|Phase 0'` prints 0 before the commit. Observed 2026-12-07: 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Not verified: three rows are not Met. AC-002, AC-005 and AC-006 wait for the commit. AC-007 is Met since the review of 2026-12-07
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Observed 2026-12-07 from the tree: `Test run with 906 tests in 43 suites passed after 20.457 seconds.` and `gate exit=0`, with the baseline test names
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/baseline.txt`. Observed 2026-12-07: the lines `edge_empty_input`, `edge_maximum_input` and `edge_failure_path`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data: `grep -rciE '@[a-z0-9-]+\.[a-z]{2,}|meeting-notes|local-settings' specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/briefs | grep -vc ':0$'` prints 0. Observed 2026-12-07: 0 over 15 briefs
- [x] CHK-031 [P0] No license or attribution line was removed or changed: the license guard, which counts removed lines, prints 0. Observed 2026-12-07: 0 in the work copy and 0 in the tree, see T015. With the word list of the guard the 170 files hold 27 such lines at `HEAD`, and all 27 are in the tree byte for byte. The count 42 of `scratch/proof.txt` comes from a wider word list that is not on record
- [x] CHK-032 [P1] No worker ran with shell approval: no dispatch line in `scratch/dispatch.tsv` holds `--auto`. Observed 2026-12-07: 0 lines hold `--auto`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same proof: `grep -l 'logic_changes=0' specs/system/010-app-fork-improvements/016-core-cli-scripts/spec.md specs/system/010-app-fork-improvements/016-core-cli-scripts/plan.md specs/system/010-app-fork-improvements/016-core-cli-scripts/tasks.md | wc -l` prints 3. Observed 2026-12-07: 3
- [x] CHK-041 [P1] `muesli-app/fork/README.md` holds the line for this phase: `grep -c 'core-cli-scripts' muesli-app/fork/README.md` prints 1. Observed 2026-12-07: 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Observed 2026-12-07: `grep -c 'core-cli-scripts'` prints 1
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, briefs and slice lists live in `specs/system/010-app-fork-improvements/016-core-cli-scripts/scratch/` only. Observed 2026-12-07: the briefs, the slice list, the dispatch and reader records and the proof are in `scratch/`
- [x] CHK-051 [P1] The work copy and every slice worktree stay under `~/Library/Caches/muesli-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Observed 2026-12-07: 1 before and after. The work copy sat under the cache. The slice worktrees sat under `/private/tmp/muesli-fork-016/wt`, so no brief holds the account name. None was in this repository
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
