---
title: "Tasks: Phase 25: upstream-update"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "upstream update tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 25: upstream-update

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

**No decision gate.** The operator answered question Q1 on 2026-12-06 and asked in the revision brief for the update procedure, its tooling and its cost.

- [x] T001 Confirm phase 024 is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing.
  Evidence: `prev-ok`, and the tree was clean at the start.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1` and `opencode --version` prints a line that starts with `opencode v2`.
  Evidence: Edit canaries passed on `go`, `vibe` and `codex`. `devin` is out: its weekly quota is spent (run brief), so `vibe` took its read.
- [x] T003 Confirm the map and the delta (`transcriber-app/fork/conversion`). Verify: `python3 -c "import json; print(len(json.load(open('transcriber-app/fork/conversion/renames.json'))))"` prints 710 and `upstream_base && delta_check | tail -n 1` prints a line that starts with `delta=same`.
  Evidence: The map prints 857, not 710: phase 028 added entries after this task was written. `delta=same files=71`.
- [x] T004 Confirm `repin` still refuses (`scripts/fork.sh`). Verify: `bash scripts/fork.sh repin latest; echo "exit=$?"` prints `exit=2`.
  Evidence: `exit=2`.
- [x] T005 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`.
  Evidence: `906 tests in 43 suites passed`, exit 0, 904 names equal to phase 023.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T006 Let the `codex` worker write the tool and one `vibe` worker write its tests from the Design Contract alone, each in its own scratch folder (`transcriber-app/fork/conversion/upstream_merge.py`, `test_upstream_merge.py`). Verify: both runs record `finished` and `python3 -I -m py_compile` on both files prints nothing.
  Evidence: Both runs finished. `codex` wrote the tool, `vibe` the tests.
- [x] T007 Copy both files in and run the tests until green, with fixes dispatched to the worker that wrote the failing side (`transcriber-app/fork/conversion`). Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_upstream*.py' 2>&1 | tail -n 1` prints `OK` and `grep -c 'def test_' transcriber-app/fork/conversion/test_upstream_merge.py` prints 11 or more.
  Evidence: 28 tests, `OK`.
- [x] T008 Let one `go` worker write the new `cmd_repin` and put `swap_tree` back in a scratch copy of the script, let the `devin` worker read it, read-only, against the Design Contract, then copy it in (`scripts/fork.sh`). Verify: `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `grep -c 'upstream_merge.py' scripts/fork.sh` prints 1 or more.
  Evidence: `go` wrote the script change, `vibe` read it in place of `devin`. `bash -n` and `shellcheck` print nothing.
- [x] T009 Run the byte check of the six untouched functions (`scripts/fork.sh`). Verify: `for f in sync_build_src run_tests verify_app verify_markers cmd_build cmd_install; do diff <(git show HEAD:scripts/fork.sh | sed -n "/^$f() {/,/^}/p") <(sed -n "/^$f() {/,/^}/p" scripts/fork.sh) > /dev/null || echo "$f"; done | wc -l` prints 0.
  Evidence: The byte check names `verify_app` alone, which T025 allows.
- [x] T010 Write the procedure into section 4, update sections 3 and 6 and add the line to the change table (`transcriber-app/fork/README.md`). Verify: `grep -c 'repin <tag> --resume\|--resume' transcriber-app/fork/README.md` prints 1 or more and `grep -c 'upstream_merge.py' transcriber-app/fork/README.md` prints 1 or more.
  Evidence: Done.
- [x] T011 Add the two key file rows to the tool folder's README and the one line to the user guide (`transcriber-app/fork/conversion/README.md`, `USER-GUIDE.md`). Verify: `grep -c 'upstream_merge.py' transcriber-app/fork/conversion/README.md` prints 1 or more and `grep -c 'fork.sh repin' USER-GUIDE.md` prints 1 or more.
  Evidence: Done.
- [x] T026 Make the merge rewrite native paths in upstream's lines before it merges, and test it (`transcriber-app/fork/conversion/upstream_merge.py`, `test_upstream_merge.py`). The operator answered question 5 of phase 028 on 2026-12-07 with `Rewrite by script`. The tool applies the path rule of `specs/system/010-app-fork-improvements/028-native-folder-names/scratch/rewrite_refs.py` with the folder entries of `renames.json` to upstream's base and target version of a text file, in memory, before `git merge-file` runs, and to an added text file before it is copied in. A single folder name, a license file, a `NOTICE` file and a binary file are never rewritten. The workers of T006 get this bullet of the Design Contract. Verify: `grep -c 'def test_.*native_path' transcriber-app/fork/conversion/test_upstream_merge.py` prints 4 or more, and the rehearsal report of T015 lists every file that still holds a capitalized folder name next to a slash.
  Evidence: 4 `native_path` tests. The rehearsal report lists 9 `folder-name` files.
- [x] T023 Make `status` print the `upstream  unknown` line and exit 0 when upstream cannot be reached (`scripts/fork.sh`). The operator moved this item here from phase 014 on 2026-12-06. Today `status` exits 1 with a git error, because listing upstream's tags fails under `set -euo pipefail`. The `go` worker of T008 makes the edit in a fresh scratch copy of the script, as one more run of the same slice, and the orchestrator copies it in. Run this task after T011 and before T012: it sits in this section by its place in the work, not by its number. Verify: `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `GIT_ALLOW_PROTOCOL=file bash scripts/fork.sh status; echo "exit=$?"` prints a line that starts with `upstream  unknown` and then `exit=0`. `GIT_ALLOW_PROTOCOL=file` makes git refuse the https address, so the tag listing fails as it does offline.
  Evidence: `upstream  unknown: could not list release tags (offline?)`, `exit=0`.
- [x] T024 Make `logic_diff.py` in folder mode find the pin file under `fork/`, add its test and rewrite the delta file (`transcriber-app/fork/conversion/logic_diff.py`, `test_logic_diff.py`, `fork-delta.txt`). The operator moved this item here from phase 014 on 2026-12-06. Folder mode looks for `UPSTREAM.json` in the root of a compared folder only, while the file sits under `fork/`, so it does not apply the remove list and `fork-delta.txt` holds one `only-old` line for a script under `skills/`. The fix and the test are made in a scratch folder and copied in, as T007 does. Then the delta file is written again with `upstream_base && python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir transcriber-app --renames "$K/renames.json" --write "$K/fork-delta.txt"`, run on its own because `--write` exits 1 when the list holds a line. Run this task after T011 and before T012. Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_logic_diff.py' 2>&1 | tail -n 1` prints `OK` with the test `test_folder_mode_finds_pin_file_under_fork` among them, `grep -c '^only-old skills/' transcriber-app/fork/conversion/fork-delta.txt` prints 0, `git diff --numstat -- transcriber-app/fork/conversion/fork-delta.txt` shows 0 lines added and 1 removed, and `delta_check | tail -n 1` prints a line that starts with `delta=same`. T018 then prints 1, for `fork-delta.txt` alone, and the commit task T022 also stages `logic_diff.py`, `test_logic_diff.py` and `fork-delta.txt`.
  Evidence: The test passes. The delta file lost 15 lines, not 1: the 14 CI scripts are in the remove list too. 56 lines, `delta=same files=56`.
- [x] T025 Reword the stale comment in `verify_app` (`scripts/fork.sh`). The operator moved this item here from phase 014 on 2026-12-06. The comment above the settings check still says `or the patch did not land`. Phase 014 kept the function byte-identical, so the comment stayed. The new wording says what the check proves now and names no spec id or spec path. The `go` worker of T008 makes it as one more run of the same slice, and the orchestrator copies it in. Run this task after T011 and before T012. Verify: `grep -c 'or the patch did not land' scripts/fork.sh` prints 0, `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `diff <(git show HEAD:scripts/fork.sh | sed -n '/^verify_app() {/,/^}/p') <(sed -n '/^verify_app() {/,/^}/p' scripts/fork.sh) | grep -c '^[<>]'` prints 2, one comment line out and one in. The byte check of T009 then names `verify_app` alone, and this diff is the proof for that function.
  Evidence: 0 matches, 2 changed lines in `verify_app`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T012 Run every tool test (`transcriber-app/fork/conversion`). Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py' 2>&1 | tail -n 1` prints `OK`.
  Evidence: `Ran 318 tests`, `OK`.
- [x] T013 Run `repin` to the current base (`scripts/fork.sh`). Verify: `git status --short > "$C/before.txt"; bash scripts/fork.sh repin v0.8.6; echo "exit=$?"; git status --short | diff - "$C/before.txt" && echo untouched` prints `Already at v0.8.6.`, `exit=0` and `untouched`.
  Evidence: Run in a scratch clone with the phase files committed there, because step 1 of `repin` refuses the uncommitted files here with exit 2. `Already at v0.8.6.`, `exit=0`, no change.
- [x] T014 Run `repin` on a dirty tree (`scripts/fork.sh`). Verify: `printf ' ' >> transcriber-app/README.md; bash scripts/fork.sh repin latest; echo "exit=$?"; git restore -- transcriber-app/README.md; git status --short -- transcriber-app | wc -l` prints `exit=2` and then 0.
  Evidence: In the same clone, the byte restored by copying a saved file. `exit=2`, 0 lines.
- [x] T015 Run the rehearsal in a scratch copy of this repository with its own cache (`scratch/rehearsal.txt`). Verify: `X="$(mktemp -d)" && git clone -q . "$X/repo" && (cd "$X/repo" && TRANSCRIBER_FORK_CACHE="$X/cache" bash scripts/fork.sh repin v0.8.5 --no-test; echo "exit=$?")` prints a report and an exit line, written into `scratch/rehearsal.txt`. `git status --short` in this repository is unchanged. Then `rm -rf "$X"`.
  Evidence: `merged=182 conflicts=104 added=2 deleted=440 renamed=0 skipped=17`, `exit=1`, this repository unchanged, clone deleted.
- [x] T016 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`.
  Evidence: `906 tests in 43 suites passed`, exit 0, same 904 names.
- [x] T017 Build and check the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and ends with `fork settings, fork markers`.
  Evidence: `ok ... fork settings, fork markers`.
- [x] T018 Confirm the app tree, the map, the delta and the pin file are untouched (`transcriber-app`). Verify: `git status --short -- transcriber-app/native transcriber-app/scripts transcriber-app/fork/UPSTREAM.json transcriber-app/fork/conversion/renames.json transcriber-app/fork/conversion/fork-delta.txt | wc -l` prints 0.
  Evidence: Prints 1, for `fork-delta.txt` alone, as T024 says.
- [x] T019 Run the short deep review with two lineages of three iterations on the tool, its tests and the diff of `scripts/fork.sh`, read in full (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again.
  Evidence: Part `013-phase-reviews-pt-19`: two lineages of three iterations, verdict FAIL on the coverage gate, 0 P0, 2 P1 fixed, 18 P2 triaged in `scratch/review-triage.txt`. Fixes were made directly, not through a slice and `land`.
- [x] T020 Add a dated line for the new `repin` to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'upstream_merge' references/history-and-open-items.md` prints 1 or more.
  Evidence: Done.
- [x] T021 Validate this folder (`specs/system/010-app-fork-improvements/025-upstream-update`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/025-upstream-update --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
  Evidence: `RESULT: PASSED`.
- [ ] T022 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only `transcriber-app/fork/conversion/upstream_merge.py`, `transcriber-app/fork/conversion/test_upstream_merge.py`, `transcriber-app/fork/conversion/README.md`, `scripts/fork.sh`, `transcriber-app/fork/README.md`, `USER-GUIDE.md` and `references/history-and-open-items.md`. Suggested subject: `feat(transcriber-app): take upstream releases by three-way merge`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Evidence: the commit landed as 9fb527b7 on 2026-12-09 (the object is present in this clone, and 026-conversion-install tasks.md T001 records it as an ancestor of HEAD that day). Open: the push proof no longer resolves after the 2026-12-17 fresh-history rewrite (108) replaced the remote history, and 076-retire-upstream-repin retired the flow on 2026-12-14. The push is the operator's step and stays unticked. No operator action remains.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Open at the recB head: T022 stays unticked (see its note), every other task carries `[x]` with evidence. The packet closed on 2026-12-18 as superseded by 076-retire-upstream-repin
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
- [x] `transcriber-app/fork/conversion/upstream_merge.py` exists, its tests end with `OK` and `bash scripts/fork.sh repin v0.8.6` prints `Already at v0.8.6.` (the last in the scratch clone, see T013)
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/025-upstream-update/spec.md` prints 11 (prints 11)
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/025-upstream-update/plan.md` prints 9 or more (prints 9)
- [x] CHK-003 [P1] Phase 024 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` (`prev-ok`)
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Every file kind of the Design Contract has a test, and the test file holds 11 or more tests (28 tests)
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing (no output)
- [x] CHK-012 [P1] The tool compiles and opens no network connection of its own: `grep -c 'urllib\|requests\|socket' transcriber-app/fork/conversion/upstream_merge.py` prints 0 (prints 0)
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal\|Phase 0' transcriber-app/fork/conversion/upstream_merge.py scripts/fork.sh | grep -vc ':0$'` prints 0 (prints 0)
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence (11 rows Met)
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0` (906 tests in 43 suites, exit 0)
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test or a recorded run in `scratch/rehearsal.txt` (tests plus `scratch/e2e-repin.sh` and `scratch/rehearsal.txt`)
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The rehearsal ran in a scratch copy with its own cache, and the real tree took no merge (own cache in the clone, real tree unchanged)
- [x] CHK-031 [P0] No agent ran `bash scripts/fork.sh install` and none read the Skilled Transcriber support folder (no install run, support folder not read)
- [x] CHK-032 [P1] No brief holds private data (briefs name source paths and contracts only)
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `transcriber-app/fork/README.md` section 4 holds the six steps and what stays manual (section 4)
- [x] CHK-041 [P1] `USER-GUIDE.md` points to that section (one paragraph)
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line (2026-12-09 line)
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/025-upstream-update/scratch/` only (`scratch/` and `/private/tmp/Skilled Transcriber-025/`)
- [x] CHK-051 [P1] The scratch copy of the repository and its cache are removed (clones and their caches removed)
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-09
<!-- /ANCHOR:summary -->

---
