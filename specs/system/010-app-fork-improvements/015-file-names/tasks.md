---
title: "Tasks: Phase 15: file-names"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "file names tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 15: file-names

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
S=transcriber-app/native/TranscriberNative/Sources
T=transcriber-app/native/TranscriberNative/Tests/TranscriberTests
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

**No decision gate.** The operator answered question Q2 on 2026-12-06 with `Kebab-case every Swift file`, and named `main.swift` as the one that keeps its name. Planning added `Package.swift` for the same reason.

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Done 2026-12-06: `prev-ok`, and the status command printed nothing.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Done 2026-12-06: `devin models list` count 1, `codex-cli 0.174.0`, `vibe 3.2.1`, `opencode v2.4.5`, model count 1. The first `devin` dispatch then failed with `Your daily usage quota has been exhausted`, so the route is out.
- [x] T003 Seed the work copy from the tree and fetch the upstream base (`$A`, `$U`). Verify: `work_copy && upstream_base && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1. Done 2026-12-06: `tree-ok` and 1.
- [x] T004 Confirm the fork's logic delta is the recorded one before any edit (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done 2026-12-06: `delta=same files=54`.
- [x] T005 Build the rename map and check it (`transcriber-app/fork/conversion/renames.json`). Verify: `python3 -I "$K/kebab_names.py" map transcriber-app > "$K/renames.json" && python3 -I "$K/kebab_names.py" check "$K/renames.json" transcriber-app | tail -n 1` prints `renames=710 collisions=0 case-only=2`. Another line marks the task `[B]`. Done 2026-12-06: `renames=712 collisions=0 case-only=2`. [DEVIATION: 712, not 710. `013-code-conventions/scratch/counts.txt` holds `swift=715`, and the counts rule above says that file wins.]
- [x] T006 Record the names that already point nowhere (`scratch/proof.txt`). Verify: `python3 -I "$K/kebab_names.py" dangling transcriber-app | tail -n 1` prints `dangling=<n>`. Write the line into `scratch/proof.txt`. Done 2026-12-06: `dangling=103`, written into `scratch/proof.txt`.
- [x] T007 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Done 2026-12-06: `Test run with 906 tests in 43 suites passed after 20.617 seconds.` and `gate exit=0`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Rehearse the moves in the work copy and commit them there as `moves` (`$A`). Verify: `python3 -I "$K/kebab_names.py" apply "$K/renames.json" "$A" && git -C "$A" add -A -f && git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm moves && git -C "$A" show -M100% --name-status --format= HEAD | grep -c '^R100'` prints 710. Done 2026-12-06: `applied=712`, then 712 lines `R100` and 0 others.
- [x] T009 Dispatch two read-only workers, one per executor, to hunt for references a name search misses, and write the tool's own list (`scratch/references.txt`). Verify: `python3 -I "$K/kebab_names.py" refs "$K/renames.json" "$A" | wc -l` prints a number near 262 and the file holds that list plus each worker's report. Done 2026-12-06: the tool's list holds 125 lines for the work copy, which leaves out `fork/`. Three dispatches and one reassignment, see `scratch/dispatch.tsv`. `devin` was out of quota and its slice ran on `go`. All three reports are in `scratch/references.txt` and agree.
- [x] T010 Rewrite the references in the work copy and commit them there as `references` (`$A`). Verify: `python3 -I "$K/kebab_names.py" rewrite "$K/renames.json" <the files of the list>`, then `python3 -I "$K/kebab_names.py" refs "$K/renames.json" "$A"` prints only lines for the base name `LLM.swift` where it means the outside library, then `git -C "$A" add -A -f && git -C "$A" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm references`. Done 2026-12-06: `rewritten=31 replacements=189`. `refs` then prints 13 lines, all for `LLM.swift`, and all three hunters report that every one of them means the library. The base name `LLM.swift` is therefore never rewritten. Four hand edits joined the commit: the built name in `fork-query-plan-tests.swift` line 62, two comments where the name stands before a full stop, and one glob in a plan document. The planned Verify said `refs` prints 0. The operator accepted the reworded check and the hand edit of the built name on 2026-12-07 with `Accept all four`.
- [x] T011 Check the opt-in test list by name (`native/TranscriberNative/Package.swift`). Verify: every `*.swift` name in the `sources:` line of `"$A/native/TranscriberNative/Package.swift"` exists under `"$A/native/TranscriberNative/Tests/TranscriberTests"`: the loop over those eleven names prints no `missing` line. Done 2026-12-06: 11 names in the `sources:` list, no `missing` line.
- [x] T012 Prove the rehearsal (`scratch/proof.txt`). Verify: `python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD~2 --head HEAD --path native --path scripts --renames "$K/renames.json" | tail -n 1` prints `logic_changes=2`, and the two files it lists are `native/AIElementsSwift/.github/workflows/swift.yml`, which the tool compares byte for byte, and `ForkQueryPlanTests.swift`, whose built file name follows the rename. Write it into `scratch/proof.txt`. Done 2026-12-06: `logic_changes=2 files_checked=722` with those two files. Without `--path` the command prints `logic_changes=15 files_checked=735`: 14 documents and workflows, compared byte for byte, and the same test. A second proof, independent of the tool, shows that every other modified file of the work copy differs by mapped names only. See `scratch/proof.txt`. On 2026-12-07 the same comparison over the pushed commits, with the map prefixed by `transcriber-app/`, printed the same two files and `logic_changes=2 files_checked=722`. The planned Verify said `logic_changes=0`. The operator accepted the reworded check on 2026-12-07 with `Accept all four`.
- [x] T013 Empty the build copy's source folders and run the whole list against the work copy until green (`$A`). Verify: `rm -rf "$C/src/native/TranscriberNative/Sources" "$C/src/native/TranscriberNative/Tests" "$C/src/native/AIElementsSwift" "$C/src/scripts" && gate "$(gate_list)" "$A"` prints the baseline result line and then `gate exit=0`. Done 2026-12-06: `Test run with 906 tests in 43 suites passed after 22.436 seconds.` and `gate exit=0`. The first run passed with 866 tests in 38 suites: five suites had been matched through the old file names only. Their type names were added to `TEST_FILTERS` in `scripts/fork.sh`, and the second run gave the baseline. [DEVIATION: `scripts/fork.sh` changed, which the plan did not expect.]
- [x] T014 Move the files in the tree and stage only the moves (`transcriber-app`). Verify: `python3 -I "$K/kebab_names.py" apply "$K/renames.json" transcriber-app && git diff --cached -M100% --name-status | grep -c '^R100'` prints 710 and `git diff --cached -M100% --name-status | grep -vc '^R100'` prints 0. Done 2026-12-06 without `git mv`: `moved=712` by a plain rename on disk, because this run may not stage. `git diff --cached --quiet` exits 0. [DEVIATION: the `R100` count was taken in a clone, where the index recipe of `scratch/stage_moves.py` gives 712 lines `R100` and 0 others.]
- [x] T015 Apply the reference changes to the tree, unstaged, and compare the names by exact case (`transcriber-app`). Verify: `git -C "$A" diff --binary --full-index HEAD~1 HEAD > "$C/work/land.diff" && git apply --directory=transcriber-app "$C/work/land.diff" && same_tree` prints `tree-ok`, and `git ls-files transcriber-app | sed 's#^transcriber-app/##' | grep -v '^fork/' | sort | diff - <(git -C "$A" ls-files | sort) | wc -l` prints 0. Done 2026-12-06: `tree-ok`, and the name comparison by exact case prints 0 lines, taken with `find` because the index still holds the old names.
- [x] T016 Update the two file lines of the exclusion list and the mentions in this system's reference file (`transcriber-app/fork/conversion/exclusions.txt`, `references/data-model.md`). Verify: `grep -c 'ai-icon.swift\|whisper-preview-segment-seeker.swift' transcriber-app/fork/conversion/exclusions.txt` prints 2. Done 2026-12-06: the count is 2. `fork-delta.txt` got its 15 `only-new` lines under the new names, `code-conventions.md` and `test_convention_check.py` name the two excluded files by their new names, and `references/data-model.md` follows.
- [x] T017 Rewrite the mentions in the fork README and add the line for this phase to the change table, with the note that the first commit is a rename-only commit (`transcriber-app/fork/README.md`). Verify: `grep -c 'file-names' transcriber-app/fork/README.md` prints 1 and `python3 -I "$K/kebab_names.py" refs "$K/renames.json" transcriber-app | grep -c 'fork/README.md'` prints 0. Done 2026-12-06: the counts are 1 and 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T018 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Done 2026-12-06: `Test run with 906 tests in 43 suites passed after 22.025 seconds.` and `gate exit=0`. The test names equal the baseline list.
- [x] T019 Build and check the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Done 2026-12-06: `build exit=0`. The last line reads `ok    ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers`. All 11 marker literals are in the staged app. Nothing was installed.
- [x] T020 Run the delta check and the name checks from the tree (`transcriber-app`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`, `python3 -I "$K/kebab_names.py" dangling transcriber-app` prints the list of `scratch/dangling-after.txt`, which is the baseline 103 plus `CustomWordMatcher.swift` and `LLM.swift`, and `git ls-files 'transcriber-app/*.swift' | sed 's#.*/##' | grep -vxE 'main\.swift|Package\.swift' | grep -c '[A-Z_]'` prints 0. Done 2026-12-06 in the clone: `delta=same files=54`, the name check 0 and `dangling=105`. The two new names are `CustomWordMatcher.swift`, a fixture of the tool's own test, and `LLM.swift`, the outside library in a test title. Done again 2026-12-07 at `737fbfe`: `delta=same files=54`, the name check 0 and a `dangling` list equal to `scratch/dangling-after.txt`. The planned Verify said `dangling` prints the baseline line. The operator accepted the reworded check on 2026-12-07 with `Accept all four`.
- [x] T021 Confirm that every old name left sits in a file that holds old names by design (`transcriber-app`, `references`). Verify: `python3 -I "$K/kebab_names.py" refs "$K/renames.json" . | grep -v 'fork/patches/\|history-and-open-items.md' | cut -d: -f1 | sort | uniq -c` equals the counts of `scratch/old-names-left.txt`, 1511 lines in 14 files. Done 2026-12-06 in the clone: 1511. Every line is a file that holds old names by design: the keys of `renames.json` 712, `testdata/swift-files.txt` 712, the upstream paths of `fork-delta.txt` 38, the tool tests and rule examples 36 and the library name `LLM.swift` 13. No line names a file of the tree by an old name. Done again 2026-12-07 at `737fbfe`: 1511 lines in the same 14 files with the same counts. The planned Verify said 0. The operator accepted the reworded check on 2026-12-07 with `Accept all four`.
- [x] T022 Run the short deep review with two lineages of three iterations on both diffs of this phase, with the reference list read in full, or take the operator's ruling in its place (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict, or `../decision-record.md` holds the operator's ruling that the proof stands in place of the review. Not run. The fan-out runner starts its lineages with the repository root as working folder, and the build run could not put a worker there. A read-only review of both rehearsal commits ran in the clone and does not replace this task. Closed 2026-12-07 by the operator's answer `Accept the proof, no review`, recorded as Q025 in `../decision-record.md`. No review part was written for this phase.
- [x] T023 Add a dated line for the rename to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'kebab-case' references/history-and-open-items.md` prints 1 or more. Done 2026-12-06: the count is 2.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/015-file-names`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/015-file-names --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done 2026-12-06: the count is 1. The recursive run over the parent prints `RESULT: PASSED` for 27 folders and none failed.
- [x] T025 Commit and push this phase in two commits, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, commit the staged moves first and nothing else, with the suggested subject `refactor(transcriber-app): rename the Swift files to kebab-case`. Then stage the reference changes, `renames.json`, `exclusions.txt`, the fork README and the two reference files and commit them with the suggested subject `refactor(transcriber-app): update references to the renamed Swift files`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if a staged diff holds a name, an email address or meeting content. Write both commit ids into `scratch/commit.txt`, the second on the last line. Verify: `git show -M100% --name-status --format= "$(tail -n 1 scratch/commit.txt)~1" | grep -vc '^R100'` prints 0, `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(tail -n 1 scratch/commit.txt)" | wc -l` prints 1 or more. Done 2026-12-07: committed as `37f1289`, 712 lines `R100` and 0 others, and `737fbfe`, 46 files, both pushed. `main` and `origin/main` are at `737fbfe`. `git branch -r --contains 737fbfe | wc -l` prints 2 and the status command prints nothing. `scratch/commit.txt` holds only the full id of `737fbfe`, on one line, so the first commit is read as its parent `~1`. The second commit holds three files more than `scratch/commit-2-paths.txt`: `kebab_names.py`, `test_kebab_names.py` and the tool `README.md`, for the brand list the operator widened on 2026-12-07 with `Add iPhone and QoL`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task is closed: commits `37f1289` and `737fbfe`, pushed
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
- [x] `specs/system/010-app-fork-improvements/015-file-names/scratch/commit.txt` holds a commit id that `main` contains, whose parent is the first commit of this phase, and `git ls-files` shows no Swift file with a capital in its base name but `Package.swift`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/015-file-names/spec.md` prints 8. Evidence: prints 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/015-file-names/plan.md` prints 9 or more. Evidence: prints 9
- [x] CHK-003 [P1] Phase 014 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Evidence: `prev-ok`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Commit 1 is renames only: every line of its name status starts with `R100`. Evidence: `37f1289` shows 712 lines `R100` and 0 others, read on 2026-12-07
- [x] CHK-011 [P0] No logic changed: `logic_diff.py --renames` over both commits lists only the two known files of AC-003. Evidence: `logic_changes=2 files_checked=722` over `37f1289~1..737fbfe` on 2026-12-07, the workflow `swift.yml` and `ForkQueryPlanTests.swift`. The planned `logic_changes=0` was reworded by the operator's answer of 2026-12-07 `Accept all four`
- [x] CHK-012 [P1] No identifier changed: `git show "$(tail -n 1 scratch/commit.txt)" -- '*.swift' | grep -E '^[-+][^-+]' | grep -vc '\.swift'` prints 2, the removed and the added line of the built name in `fork-query-plan-tests.swift`. Evidence: prints 2 at `737fbfe` on 2026-12-07. The operator accepted that hand edit on 2026-12-07 with `Accept all four`
- [x] CHK-013 [P1] The tracked names have the exact case of the map: `git ls-files | grep -c '/Models.swift$\|/LLM.swift$'` prints 0. Evidence: prints 0 at `737fbfe` on 2026-12-07
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Evidence: 8 of 8 Met on 2026-12-07. AC-003, AC-004 and AC-008 were reworded by the operator's answers of 2026-12-07
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Evidence: `Test run with 906 tests in 43 suites passed after 22.025 seconds.` and `gate exit=0` from the tree
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/proof.txt`. Evidence: the section on edge cases at the end of `scratch/proof.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data. Evidence: `grep -c -i` for the account name, an email sign and `/Users/` prints 0 for the three briefs in `scratch/`
- [x] CHK-031 [P0] No worker moved, created or deleted a file: both workers were read-only and their worktrees were thrown away. Evidence: `git status --porcelain` printed `?? HUNT/` for each of the three worktrees before and after, and the worktrees were removed
- [x] CHK-032 [P1] No license file and no vendored file changed in content: commit 1 is `R100` for all of them and commit 2 names none of the excluded paths. Evidence: 712 lines `R100` in the first commit, and `scratch/commit-2-paths.txt` names no path under the three excluded folders and neither of the two excluded files
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md` and `tasks.md` name the count that landed: `grep -l '712' specs/system/010-app-fork-improvements/015-file-names/spec.md specs/system/010-app-fork-improvements/015-file-names/tasks.md | wc -l` prints 2. Evidence: prints 2 on 2026-12-07. `plan.md` keeps the planned 710, and `spec.md` names both. The operator accepted 712 on 2026-12-07 with `Accept all four`
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` holds the line for this phase and no old file name. Evidence: `grep -c 'file-names'` prints 1 and `refs` prints no line for `fork/README.md`
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Evidence: `grep -c 'kebab-case'` prints 2
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/015-file-names/scratch/` only. Evidence: the evidence files are in `scratch/` of this phase. Helper copies stayed in the session scratchpad outside the repository
- [x] CHK-051 [P1] The work copy stays under `~/Library/Caches/transcriber-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Evidence: `git worktree list | wc -l` prints 1, as before
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-07
<!-- /ANCHOR:summary -->

---
