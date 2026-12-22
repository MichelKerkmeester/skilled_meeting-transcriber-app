---
title: "Tasks: Phase 22: feature-catalog"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "feature catalog tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 22: feature-catalog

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

**No decision gate.** The operator answered questions N1 to N5 of `../spec.md` on 2026-12-06 and these docs follow the answers.

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Done: prints `prev-ok` and the status prints nothing.
- [x] T002 Confirm the operator's answers to N1 to N5 are on file (`../spec.md`). Verify: `grep -c '^- Answered, question N[1-5]' specs/system/010-app-fork-improvements/spec.md` prints 5. Done: prints 5.
- [x] T003 Run the executor preflight (`opencode`, `vibe`, `devin`, `codex`). Verify: `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1, `vibe --version </dev/null` prints `vibe 3.2.1`, `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more and `codex --version` prints a line that starts with `codex-cli`. A route that fails stays out of this phase and its share goes to the others. Done: `opencode` 1, `vibe 3.2.1`, `devin` model 1, `codex-cli 0.174.0`. `devin` then failed its first two dispatches with an exhausted weekly quota and stayed out. Its share went to `go` and `vibe`.
- [x] T004 Try the sk-doc package validator on a scratch catalog of one entry and record the choice (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/validator.txt`). Verify: the file holds one line, `package` or `document`. Done: the file holds `package`. The validator passed a scratch catalog of one entry and failed a broken one.
- [x] T005 Dispatch three read-only inventory readings, one each on `go`, `vibe` and `devin`, each over the whole tree with the 16 categories and the fork feature list in the brief, and reconcile them (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/inventory.tsv`). A feature only one reading names is kept when the orchestrator finds it in the code. Verify: `cut -f2 specs/system/010-app-fork-improvements/022-feature-catalog/scratch/inventory.tsv | sort -u | wc -l` prints 17 with the header, `grep -c 'command-line' specs/system/010-app-fork-improvements/022-feature-catalog/scratch/inventory.tsv` prints 21 or more and each `feature` row of `transcriber-app/fork/features.tsv` appears in the fork feature column. Done with `vibe`, `go` and a second `go` run in place of `devin`: 211, 200 and 205 rows, reconciled to 229 rows (`scratch/inventory-reconciliation.md`). The cut prints 17, the grep prints 21 and all 13 rows of kind `feature` are named. The gate review later moved three rows from upstream to fork-changed: 11 added and 15 changed.
- [x] T006 Cut the inventory into slices of at most eight rows of one category (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/slices.tsv`). Verify: every inventory id appears in exactly one slice. Done: 36 slices in `scratch/slices.tsv`, 229 paths in `scratch/lists/`, none double.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Dispatch `codex` to write the checker from the contract in a scratch git folder, and a `vibe` worker to write its tests from the contract alone (`transcriber-app/fork/conversion/check_catalog_anchors.py`). A `go` worker reads the checker, read-only. Verify: `cd transcriber-app/fork/conversion && python3 -I -m unittest discover -p 'test_check_catalog_anchors.py'` ends with `OK` and runs 5 tests or more. Done: `codex` wrote the checker, `vibe` wrote 15 tests from the contract alone, a `vibe` reader read the checker after the `go` reader ran into its time limit. The orchestrator added four rules after the root file and the reviews showed gaps, each with a test that the older tool fails: the root section, the feature kind, the test table and the root links. A `vibe` reader read the changed tool against the changed contract. The Verify prints `Ran 19 tests` and `OK`.
- [x] T008 Run a pilot of two slices, one on `go` and one on `devin`, and read all entries in full (`transcriber-app/feature-catalog/`). Verify: the checker ends with `violations=0` for both slices. The brief is corrected for what the pilot shows before the waves start. Done on `go` (s07) and `vibe` (s20), since `devin` was out. All six entries of s20 and three of s07 were read in full. The brief gained one line.
- [x] T009 Dispatch the remaining slices in waves of at most 20 workers, 7 on `go`, 7 on `vibe` and 6 on `devin` (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/dispatch.tsv`). Each brief holds the inventory rows, the snippet template, the anchor rule, the origin rule and the content rule. Verify: every slice has a row with a route, an exit status and a check result. Done: 36 slices, 18 on `go` and 18 on `vibe`, each written on the first attempt with exit status 0. `scratch/dispatch.tsv` holds 85 rows.
- [x] T010 Check every handback: the completion mark, `git status --porcelain` for files outside the list, the diff and the checker on the slice. Reset and dispatch a failed slice once more on another route. Verify: no slice is open and no worktree holds a file outside its list. Done: every slice passed `check_slice.sh` (nothing outside its list, nothing missing, blocking=0, every entry valid, 0 anchor findings), was read by a second `vibe` session and merged. The readers reported 31 sentences in 27 entries, each confirmed in the code and corrected (`scratch/fixes.tsv`). No slice needed a second dispatch. `scratch/entry-checks.tsv` holds one row per entry.
- [x] T011 Dispatch `codex`, read-only, to compare a sample of 30 entries with the code they anchor, two per category or more (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/sample-read.md`). Verify: each finding is fixed through a slice or answered in the file. Done with 32 entries, two per category: 31 without a finding, one entry with two conditions of the clipboard restore, now stated (`scratch/sample-read.md`). A canary with three planted false sentences showed that this reader reports them.
- [x] T012 Write the root file from the entries, with one H3 per feature and the fork index (`transcriber-app/feature-catalog/feature-catalog.md`). Verify: the count of H3 headings equals the count of per-feature files. Done: `make_root.py` prints `h3=229 entries=229 fork-links=26`.
- [x] T013 Add the two document lines and land the one diff (`transcriber-app/fork/README.md`, `references/system-map.md`). Verify: `land` prints its done line and `git status --short -- transcriber-app` lists only new catalog files, the two checker files and the fork README. Done: `land` printed `tree-ok` twice, for the catalog and for the review fixes. The status lists the new catalog files, the two checker files, the fork README and the conversion README, which gained two rows on the operator's answer `Add the two rows`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T014 Run the checker on the landed catalog with the inventory. Verify: `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app --inventory specs/system/010-app-fork-improvements/022-feature-catalog/scratch/inventory.tsv | tail -1` ends with `violations=0`. Done: `entries=229 anchors=510 violations=0`.
- [x] T015 Run the validator of `scratch/validator.txt` on the landed catalog. Verify: the package validator prints `PASS: 0 violations (all enforced catalog checks).`, or `validate_document.py` reports no blocking error for any file. Done: `PASS: 0 violations (all enforced catalog checks).` on a staging folder that links the landed catalog, and `validate_document.py` prints VALID for all 230 files.
- [x] T016 Run the gate, the delta check and the build, one after another and never beside another fork command. Verify: `gate "$(gate_list)"` prints `gate exit=0`, `delta_check` prints `delta=same` and `bash scripts/fork.sh build` ends with a line that starts with `ok`. Done after the review fixes: 906 tests in 43 suites, `gate exit=0`, 904 passed test names equal to the baseline (`scratch/gate-final.out`). `delta=same files=70` (`scratch/delta-final.txt`). The build ends with `ok` and `build exit=0`.
- [x] T017 Run the short deep review with two lineages of three iterations on the landed catalog, read by category (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Done as part `013-phase-reviews-pt-16`: `go` and `vibe`, three iterations each, attempt 1. Merged verdict CONDITIONAL with P0 0, P1 2, P2 5. Both P1 and one P2 are fixed in the checker, three P2 are limits that stay and one P2 is rejected against the code (`scratch/review-triage.txt`). The gate review of the workflow returned CHANGES_REQUESTED with 3 P1 and 10 P2: 12 fixed, one left as a question (`scratch/gate-review.txt`). The fixes went through one more `land`, and the checks ran again.
- [x] T018 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'feature-catalog' references/history-and-open-items.md` prints 1 or more. Done: prints 1.
- [x] T019 Validate this folder (`specs/system/010-app-fork-improvements/022-feature-catalog`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/022-feature-catalog --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done: see the validate line in `scratch/state.md`.
- [ ] T020 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the new files under `transcriber-app/feature-catalog/`, the two checker files, `transcriber-app/fork/README.md`, `references/system-map.md` and `references/history-and-open-items.md`. Suggested subject: `docs(transcriber-app): add a feature catalog with file and line anchors`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Follow-up, second read and upstream pass

The operator answered `Second read now` on 2026-12-08, after the commit of T020. This follow-up changes only `.md` files under `transcriber-app/feature-catalog/`. Its records sit in `scratch/second-read/`. Readers work in copies without a git folder under `/private/tmp/transcriber-fork-022c`.

- [x] T021 Build the list of entries that only the one `vibe` cross-read covered (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list.txt`). Verify: `grep -vc '^#' specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list.txt` prints 147. Done: prints 147. The 229 rows of `scratch/entry-checks.tsv` minus the union of 82: the `codex` sample (32), the fan-out sample (48), the 8 entries the gate review names, the 7 the orchestrator read in full and the 2 the main session read. The gate reviewer's other 12 entries are not on record and stay in the list.
- [x] T022 Prove the reader on a copy with three planted false sentences (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/plant-canary.sh`). Verify: the reply names all three and prints `NO FINDINGS` for the clean entry. Done: the `go` reader named all three (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/replies/canary.txt`) and so did the `vibe` reader (`replies/canaryv.txt`). The checksums of both copies are equal before and after.
- [x] T023 Read the 147 entries against the code in slices of at most five, and read each old patch against the upstream-marked entries (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/dispatch.tsv`). Verify: `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/collect.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read | grep -c ' COMPLETE'` prints 43. Done: prints 43. The first wave of 20 `go` readers hit the provider rate limit, with status 429 in 19 run logs, so the route was out by the rule of this run and its workers were stopped. All 30 slices and the 13 per-patch readers ran on `vibe`, which is the same model as the first reader. Each ended with the outcome `finished`, a block per entry and `DONE` on the first attempt. `grep -c unchanged specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/sums/verify.txt` prints 43.
- [x] T024 Check each finding of the second read in the code and correct the sentence (`scratch/fixes-15.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results.tsv`). Verify: the script prints `applied=10 of 10`. Done: prints that. 147 entries read, 138 without a finding, 10 findings in 9 entries. All 10 hold in the code, 10 corrected, 0 rejected.
- [x] T025 List the source files the old patches touched and check each upstream entry that lists one (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/patched-files.tsv`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/upstream-pass.tsv`, `scratch/fixes-16.py`). Verify: `grep -c 'moved to fork-changed' specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/upstream-pass.tsv` prints 10 and the script prints `applied=20 of 20`. Done: prints 10 and that line. Patches 0001 to 0016 of the commit `UPSTREAM.json` names touch 54 files, 29 of them sources, all present under their names from `renames.json`. 154 upstream entries list a patched file. 10 move to fork-changed with an origin line and one fork sentence each, 144 stay upstream with a reason. The orchestrator read one of its own fork sentences against the code again and tightened it (`scratch/fixes-17.py`, `applied=1 of 1`).
- [x] T026 Change the 10 inventory rows, write the root file again and run the checks (`transcriber-app/feature-catalog/feature-catalog.md`). Verify: `make_root.py` prints `fork-links=36` and the checker ends with `violations=0` plain, with `--inventory` and with `--features`. Done: `h3=229 entries=229 fork-links=36`, and `entries=229 anchors=510 violations=0` three times. Package validator `PASS: 0 violations (all enforced catalog checks).`, `validate_document.py` VALID for 230 of 230 files, tool tests `Ran 266 tests` and `OK`, `convention_check.py` `violations=0`, 724 relative links with 0 broken, 0 private data matches in the 50 changed lines. `git status --porcelain` lists 20 changed `.md` files under `transcriber-app/feature-catalog/` and the untracked `specs/system/014-competitor-research/`.
- [x] T027 Validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: see the validate line of the follow-up in `scratch/state.md`.
- [x] T028 Commit and push the follow-up, only on the operator's go-ahead for this change (`main`). Stage only the 20 changed files under `transcriber-app/feature-catalog/`. Suggested subject: `docs(transcriber-app): correct catalog entries after a second read`. Verify: `git status --short -- transcriber-app` prints nothing after the push. Done: the operator gave the go-ahead and the main session committed and pushed `f2bc2c2`. `git rev-parse --short origin/main` prints `f2bc2c2`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Follow-up 2, second read on another model and build-time pass

The operator answered the questions of the first follow-up on 2026-12-08: run the second read again on `go` with about four readers at once, keep the strict fork-changed rule and the moves, and make a small pass over the build-time fork settings. This follow-up changes only `.md` files under `transcriber-app/feature-catalog/`. Its records sit in `scratch/second-read/go/` and beside it. Readers work in copies without a git folder under `/private/tmp/transcriber-fork-022d`.

- [x] T029 Rebuild the reader base from the committed tree and write the dispatch tooling for a low reader count (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/d3.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/pump.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/step.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/collect.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/n429.py`). Verify: the base holds 1249 files and its catalog equals the tree. Done: `find` counts 1249 and `diff -rq` prints nothing. The tooling starts at most 4 readers, lowers the limit to 2 after two 429 events and stops the route after two more quota events at 2.
- [x] T030 Prove the `go` reader on a copy with the three planted false sentences (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/replies/canary.txt`). Verify: the reply names all three and prints `NO FINDINGS` for the clean entry. Done: attempt 2 does, with last step reason `stop`, and the checksums of its copy are equal before and after. Attempt 1 ended without a reply: the provider answered 18 times with status 429 and the message that the inference service is overloaded, then closed the stream. One reader ran alone, so that is provider load and not this run's reader count.
- [x] T031 Read the 147 entries of `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list.txt` against the code on `go`, in the 30 slices of the first follow-up (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/dispatch.tsv`). Verify: `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/collect.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read | grep -c ' COMPLETE'` prints 31, the 30 slices and the canary. Done: prints 31. Every slice ended with last step reason `stop`, a block per entry and `DONE`. `grep -c unchanged specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/sums/verify.txt` prints 31. 35 dispatches in all: 2 for the canary, 30 first dispatches and 3 second ones (`r03` after an overload failure, `r24` and `r25` after the background pump reached its two hour limit and was stopped with them). The limit fell from 4 to 2 two minutes after the start, on two 429 events of the overload kind. No quota event occurred in the whole run, so the route stayed in. No slice moved to `vibe`.
- [x] T032 Check each finding of the `go` read in the code and correct the sentence (`scratch/fixes-18.py`, `scratch/fixes-19.py`, `scratch/fixes-20.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results-go.tsv`). Verify: the scripts print `applied=20 of 22`, `applied=4 of 4` and `applied=2 of 2`. Done: they print that. 147 entries read, 129 without a finding, 21 findings in 18 entries. All 21 hold in the code, 21 corrected, 0 rejected. One more sentence of one entry was corrected from the orchestrator's own read of the same code. The two skipped replacements of the first script are sentences that stand in an entry twice, as description and as first overview line, and the second script made them in both places. The third script made one description and its overview line equal again. Two of the 21 correct sentences the first follow-up had written.
- [x] T033 List each behavior a build-time fork setting changes and check the entries that name it (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/build-time-pass.tsv`). Verify: the file holds 9 behavior rows and 13 entry rows. Done: it does. `scripts/fork.sh`, `transcriber-app/fork/settings.json`, `transcriber-app/fork/markers.json`, `transcriber-app/fork/UPSTREAM.json`, `transcriber-app/scripts/build_native_app.sh` and the two entitlement files were read in full, and the staged build confirms four behaviors read-only. Under the strict rule two entries name a setting the build changes: `app-shell/updates.md` names `SUFeedURL` and `export-and-hooks/icloud-sync.md` names the iCloud container entitlements. `transcriber-app/fork/features.tsv` holds no row that fits a build-time change, so neither entry is marked and the origin name is a question for the operator.
- [x] T034 Write the root file again and run the checks (`transcriber-app/feature-catalog/feature-catalog.md`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/go/checks.txt`). Verify: `make_root.py` prints `fork-links=36` and the checker ends with `violations=0` plain, with `--inventory` and with `--features`. Done: `h3=229 entries=229 fork-links=36`, and `entries=229 anchors=510 violations=0` three times. Two descriptions changed, so the root file changed in two lines. Package validator `PASS: 0 violations (all enforced catalog checks).`, `validate_document.py` VALID for 230 of 230 files, tool tests `Ran 266 tests` and `OK`, `convention_check.py` `violations=0`, 724 relative links with 0 broken, 0 private data matches in the 27 changed lines. `git status --porcelain` lists 19 changed `.md` files under `transcriber-app/feature-catalog/` and the untracked `specs/system/014-competitor-research/`.
- [x] T035 Validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: see the validate line of this follow-up in `scratch/state.md`.
- [x] T036 Commit and push this follow-up, only on the operator's go-ahead for this change (`main`). Stage only the 19 changed files under `transcriber-app/feature-catalog/`. Suggested subject: `docs(transcriber-app): correct catalog entries after a read on a second model`. Verify: `git status --short -- transcriber-app` prints nothing after the push. Done: the operator committed and pushed it as `d87432f` on 2026-12-08.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Follow-up 3, third read on a third model and the build settings row

The operator answered the questions of the second follow-up on 2026-12-08: add one feature row `local-build-settings` for the build-time settings of the fork and mark the two entries that name such a setting, add one sentence on the build effect to the two entries that stay upstream, accept that an overload answer is retryable and only a quota answer ends a route, and run a third read of the same 147 entries on `codex` with up to 6 readers on the fast service tier. This follow-up changes `.md` files under `transcriber-app/feature-catalog/`, `transcriber-app/fork/features.tsv` and `transcriber-app/fork/README.md`. Its records are in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/`.

- [x] T037 Read the codex skill document, build the reader base from the committed tree, write the dispatch tooling and prove the `codex` reader on a copy with the three planted false sentences (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/d4.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/step.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/replies/canary.txt`). Verify: the reply names all three planted sentences and prints `NO FINDINGS` for the clean entry, and the checksums of the copy are equal before and after. Done: it does on the first attempt, with the turn completed, 12 commands run and `FILES READ: 17`. `canary unchanged files=1249`. The reader ran `gpt-6-luna` at `xhigh` on the fast service tier in a read-only sandbox. It also reported one sentence of `meetings-get.md` that was not planted, which held in the code and is corrected in T040.
- [x] T038 Add the feature row `local-build-settings` and the four sentences (`transcriber-app/fork/features.tsv`, `transcriber-app/fork/README.md`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-21.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-26.py`). Verify: `fixes-21.py` prints `applied=6 of 6`, the checker with `--features` ends with `violations=0`, and the same checker against the feature table of `HEAD` prints `unknown fork feature: local-build-settings` twice. Done: all three. `app-shell/updates.md` and `export-and-hooks/icloud-sync.md` carry `fork-changed (local-build-settings)` and one fork sentence each. `app-shell/app-intents.md` and `export-and-hooks/iphone-bridge.md` stay upstream and carry one sentence on the build effect. The README of the fork names the row: 17 features, one table row and six features without a marker. `markers.json` and the checker did not change, because a feature without a marker is skipped and the checker reads the names from the table. `fixes-26.py` (`applied=1 of 1`) took the backticks off a file name that no listed source file holds, which the entry check blocks. Two rows of the scratch inventory changed, with the old file kept as `second-read/inventory-before-build-row.tsv`.
- [x] T039 Read the 147 entries of `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list.txt` against the code on `codex`, in the 30 slices of the earlier follow-ups (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/dispatch.tsv`). Verify: `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/collect.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read` prints `COMPLETE` for 31 slices, and `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/sums/verify.txt` holds 31 lines `unchanged`. Done: both. 31 dispatches, the canary and 30 slices, each once, 6 readers at a time, about 29 minutes for the 30 slices. Every reply has a block per entry, a `FILES READ` line of 13 or more and `DONE`. No rate limit line, no error event and no retry. No slice moved to another route.
- [x] T040 Check each finding of the `codex` read in the code and correct the sentence (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-22.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-23.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-24.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-25.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results-codex.tsv`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/rejected.tsv`). Verify: the scripts print `applied=39 of 39`, `applied=18 of 18`, `applied=21 of 21` and `applied=4 of 4`, and `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/tally.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes.tsv` prints `disagree []`. Done: all five. 109 findings in 68 entries. 79 held in the code and are corrected, in 58 entries. 30 are rejected, each with its reason: the sentence is true as a summary and the body gives the condition, or the entry already states the case, or the finding is about another function. The canary slice added one corrected sentence in `meetings-get.md`. `fixes.tsv` holds 197 lines, 89 new.
- [x] T041 Write the root file again and run the checks (`transcriber-app/feature-catalog/feature-catalog.md`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex/checks.txt`). Verify: `make_root.py` prints `fork-links=38` and the checker ends with `violations=0` plain, with `--inventory` and with `--features`. Done: `h3=229 entries=229 fork-links=38`, and `entries=229 anchors=510 violations=0` three times. The fork table holds 38 rows, 38 entries carry a fork origin and 191 are upstream. Package validator `PASS: 0 violations (all enforced catalog checks).`, `validate_document.py` VALID for 230 of 230 files and for the README of the fork, entry check `blocking=0` for 229 entries, tool tests `Ran 266 tests` and `OK`, `convention_check.py` `violations=0`, 726 relative links with 0 broken, 0 private data matches in the 95 changed lines. `git status --porcelain` lists 64 changed `.md` files under `transcriber-app/feature-catalog/`, `transcriber-app/fork/README.md`, `transcriber-app/fork/features.tsv` and the untracked `specs/system/014-competitor-research/`. No code file and no tool file changed, so the gate, the delta check and the build were not run.
- [x] T042 Validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: see the validate line of this follow-up in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/state.md`.
- [x] T043 Commit and push this follow-up, only on the operator's go-ahead for this change (`main`). Stage only the 64 changed files under `transcriber-app/feature-catalog/`, `transcriber-app/fork/features.tsv` and `transcriber-app/fork/README.md`. Suggested subject: `docs(transcriber-app): correct catalog entries after a third read and name the build settings`. Verify: `git status --short -- transcriber-app` prints nothing after the push. Done: the operator committed and pushed it as `89c8dfc` on 2026-12-08.
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:phase-7 -->
## Phase 7: Follow-up 4, the other 82 entries on codex and a recheck of the third follow-up's texts

The operator answered the questions of the third follow-up on 2026-12-08: the commit is done as `89c8dfc`, `codex` reads the 82 entries outside the second-read list, DeepSeek on `vibe` checks only the texts the third follow-up wrote, and a short summary sentence may leave a condition to the body of the entry that states it. A correction by the main session stands for this section: the `go` route and the `vibe` route run the same model, DeepSeek V4.1 Flash at max, on separate quotas. They are never independent readers of each other, and `codex` is the only reader of another model family. Only `.md` files under `transcriber-app/feature-catalog/` changed. The decision records are untouched.

- [x] T044 Write the list of the 82 entries, build the reader base from the committed tree, write the dispatch tooling and prove the `codex` reader on a copy with the three planted false sentences (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list-82.txt`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/f5.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/step5.sh`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/replies/canary.txt`). Verify: `grep -vc '^#' specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/list-82.txt` prints 82, the canary reply names all three planted sentences and prints `NO FINDINGS` for the clean entry, and the checksums of the copy are equal before and after. Done: all three. The list is the 229 rows of `entry-checks.tsv` minus the 147 entries of `list.txt`. The base is `HEAD` `89c8dfc` without the fork folder, 1249 files, no git folder. The canary passed on the first attempt: turn completed, 47 commands, `FILES READ: 16`, `canary unchanged files=1249`. The reader ran `gpt-6-luna` at `xhigh` on the fast service tier in a read-only sandbox.
- [x] T045 Check the texts of the third follow-up against the code on `vibe` (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/recheck/sentences.json`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/recheck/dispatch.tsv`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results-recheck.tsv`). Verify: the canary reply names the three planted texts and neither of the two true ones, `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/collect5.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read recheck` prints `COMPLETE` for 16 slices, and `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/recheck/sums/verify.txt` holds 16 lines `unchanged`. Done: all three. The set is every replacement of `fixes-22.py` to `fixes-26.py`: 83 texts in 60 entries, all still in the tree, in 15 slices. 16 dispatches, the canary and 15 slices, each once, up to 16 readers at once, about 7 minutes. Every reply has `export.json` with `finished` and exit code 0, a block per entry and `DONE`. No 429 line of any kind and no retry. The `go` route was not used. All 60 blocks read `NO FINDINGS`. The reader is the same model as the first two readers, on another quota.
- [x] T046 Read the 82 entries against the code on `codex`, in 17 slices (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/slices.tsv`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/dispatch.tsv`). Verify: `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/collect5.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read codex82` prints `COMPLETE` for 18 slices, and `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/sums/verify.txt` holds 18 lines `unchanged`. Done: both. 18 dispatches, the canary and 17 slices, each once, 6 readers at a time, about 19 minutes for the 17 slices. Every reply has a block per entry, a `FILES READ` line of 13 or more and `DONE`. No error event, no rate limit line and no retry. No slice moved to another route. The brief of slice c15 carries the build note for `icloud-sync.md`.
- [x] T047 Check each finding of the `codex` read in the code and correct the sentence (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-27.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-28.py`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results-codex-82.tsv`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/rejected.tsv`). Verify: the scripts print `applied=23 of 23` and `applied=21 of 21`, and `python3 -I specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/tally5.py specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes.tsv` prints `disagree []`. Done: all three. 56 findings in 37 entries. 44 held in the code and are corrected, in 30 entries. 12 are rejected, each with its reason: the sentence is true as a summary and the body gives the condition, or the entry states the case in its next paragraph, or the sentence is true but vague. `fixes.tsv` holds 241 lines, 44 new. Five log rows first carried the id of the neighbour slice and now carry the slice of `slices.tsv`.
- [x] T048 Write the root file again and run the checks (`transcriber-app/feature-catalog/feature-catalog.md`, `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex82/checks.txt`). Verify: `make_root.py` prints `fork-links=38` and the checker ends with `violations=0` plain, with `--inventory` and with `--features`. Done: `h3=229 entries=229 fork-links=38`, and `entries=229 anchors=510 violations=0` three times. The fork table holds 38 rows, 38 entries carry a fork origin and 191 are upstream. Package validator `PASS: 0 violations (all enforced catalog checks).`, `validate_document.py` VALID for 230 of 230 files, entry check `blocking=0` for 229 entries, tool tests `Ran 266 tests` and `OK`, `convention_check.py` `violations=0`, 726 relative links with 0 broken, 0 private data matches in the 46 changed lines. `git status --porcelain` lists 31 changed `.md` files under `transcriber-app/feature-catalog/` and the untracked `specs/system/014-competitor-research/`. No code file and no tool file changed, so the gate, the delta check and the build were not run.
- [x] T049 Validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: see the validate line of this follow-up in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/state.md`.
- [x] T050 Commit and push this follow-up, on the operator's go-ahead of 2026-12-08: commit `e46f495` (`main`). Stage only the 31 changed files under `transcriber-app/feature-catalog/`. Suggested subject: `docs(transcriber-app): correct catalog entries after a read of the other 82 entries`. Verify: `git status --short -- transcriber-app` prints nothing after the push.
<!-- /ANCHOR:phase-7 -->

---

<!-- ANCHOR:phase-8 -->
## Phase 8: Follow-up 5, codex checks the texts of follow-ups 3 and 4, and three sentences get their condition

The operator answered the fourth follow-up's questions on 2026-12-08: `codex` checks the 127 texts written in follow-ups 3 and 4, the three sentences rejected as true but vague get their condition, and the wording of `d87432f` stays. The operator recorded a meeting in the app during this run, so nothing was built, no gate ran and every local check ran at the lowest priority.

- [x] T051 Read the code behind the three sentences rejected as true but vague and correct each with its condition (`transcriber-app/feature-catalog/`). Verify: `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-29.py` prints `applied=3 of 3`. Done: one sentence of `auto-stop-meeting.md` and two of `cotypist-suggestions.md`, evidence in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes.tsv`.
- [x] T052 Build the text set, the reader base and the briefs, and prove the `codex` reader on a planted copy in the check format (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex127/`). Verify: the canary reply names the three planted texts and neither true text, and the copy's checksums are equal. Done: 130 replacement texts (83, 44 and the 3 of T051), 126 for readers in 92 entries after 4 repeated descriptions, 12 slices. Canary passed on the first attempt, see `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/state.md`.
- [x] T053 Dispatch the 12 slices to `codex`, read-only, six readers at once (`specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex127/dispatch.tsv`). Verify: every slice has a completed turn, a block per entry, a files read line and `DONE`, and `sums/verify.txt` holds 13 lines `unchanged`. Done: 13 dispatches, each once, no error event and no rate limit line.
- [x] T054 Read the code for each of the 14 findings and correct or reject it (`transcriber-app/feature-catalog/`). Verify: `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/fixes-30.py` prints `applied=12 of 12` and `tally127.py` prints `disagree []`. Done: 12 corrected in 11 entries, 2 rejected in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex127/rejected.tsv`, per entry in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/results-codex-127.tsv`.
- [x] T055 Run the check round on the tree (`transcriber-app/feature-catalog/`). Verify: the checker ends with `violations=0` three times, the validators print PASS and VALID, the tool tests print `Ran 266 tests` and `OK`. Done: `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/second-read/codex127/checks.txt`. The status output also lists one Swift test file that this run did not change, recorded as a question for the operator.
- [x] T056 Validate the packet (`specs/system/010-app-fork-improvements`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements --recursive --strict` prints `RESULT: PASSED` for 29 folders. Done: see the validate line of this follow-up in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/state.md`.
- [ ] T057 Commit and push this follow-up, only on the operator's go-ahead for this change (`main`). Stage only the 13 changed files under `transcriber-app/feature-catalog/`. Suggested subject: `docs(transcriber-app): correct catalog entries after a check of the new texts`. Verify: `git status --short -- transcriber-app/feature-catalog` prints nothing after the push.
<!-- /ANCHOR:phase-8 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
- [ ] `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/commit.txt` holds a commit id that `main` contains and the checker ends with `violations=0`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/022-feature-catalog/spec.md` prints 9. Evidence: prints 9
- [x] CHK-002 [P0] The operator's answers to N1 to N5 are on file in `../spec.md`. Evidence: the grep prints 5
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No source logic changed: the landed diff adds or changes only `.md` files and the checker files named in `spec.md`. Evidence: `git status` lists new `.md` files, the two checker files and four changed documents. `logic_diff.py` prints `delta=same files=70`
- [x] CHK-011 [P1] No document holds an em dash, a semicolon in prose or a measured count that sk-doc forbids. Evidence: 0 files with an em dash, 0 lines with a semicolon in prose. The gate reviewer found no measured count in the catalog prose
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Evidence: 9 of 9 rows are Met
- [x] CHK-021 [P1] A failed slice was retried once on another route and the result is in `scratch/dispatch.tsv`. Evidence: no slice failed. The one failed write, s26 on `devin`, went to `vibe`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data. Evidence: 81 briefs in `scratch/briefs`, 0 with the account name or a mail address
- [x] CHK-031 [P0] No catalog entry holds a name, an address or meeting content. Evidence: the mail pattern prints 0, and the gate reviewer found no name, home path or spec path in the 230 files
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same location: `grep -l 'transcriber-app/feature-catalog' specs/system/010-app-fork-improvements/022-feature-catalog/spec.md specs/system/010-app-fork-improvements/022-feature-catalog/plan.md specs/system/010-app-fork-improvements/022-feature-catalog/tasks.md | wc -l` prints 3. Evidence: prints 3
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, the inventory and the briefs live in `specs/system/010-app-fork-improvements/022-feature-catalog/scratch/` only. Evidence: true. Slice worktrees and run folders sat under `/private/tmp/transcriber-fork-022`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 6 | 6/6 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-08. Only the commit task is open.
<!-- /ANCHOR:summary -->

---
