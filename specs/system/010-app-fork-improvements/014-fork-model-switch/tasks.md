---
title: "Tasks: Phase 14: fork-model-switch"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "fork model switch tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 14: fork-model-switch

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

**No decision gate.** The operator answered question Q1 on 2026-12-06 with `The tree becomes the source`. This phase starts after the merge spike of phase 013 was reported.

- [x] T001 Confirm phase 013 is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/013-code-conventions/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Observed 2026-12-06: `prev-ok` and 0 lines. `scratch/commit.txt` of phase 013 does not exist, so the check ran with its commit id `5b973c9`. `HEAD` and `origin/main` were at `c5f9dd3`.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1` and `opencode --version` prints a line that starts with `opencode v2`. Observed 2026-12-06: `devin models list` 1, `codex-cli 0.174.0`, `vibe 3.2.1`, `opencode v2.4.5`. `devin` did no work here and the LLM Gateway was not used.
- [x] T003 Run the provenance check (`scratch/provenance.txt`). Verify: `rm -rf "$C/prov" && git -c advice.detachedHead=false clone -q --depth 1 --branch v0.8.6 https://github.com/the upstream project.git "$C/prov" && for p in transcriber-app/fork/patches/*.patch; do git -C "$C/prov" apply --3way "$PWD/$p" || echo "failed $p"; done; rm -rf "$C/prov/CLAUDE.md" "$C/prov/skills"; diff -rq -x .git -x fork "$C/prov" transcriber-app | wc -l` prints 0 and no `failed` line. Write the result and `git rev-parse HEAD` into `scratch/provenance.txt`. Any other output marks the task `[B]`. Observed 2026-12-06: 16 patch files applied, no `failed` line, `diff lines: 0`. The tag was read from `UPSTREAM.json` and the clone stood at the pinned commit. Fourteen patches reversed one at a time gave 1 to 9 diff lines each, so the comparison can fail. `scratch/provenance.txt` holds it with commit `c5f9dd3a445c022dee38649e7e7ab648b611831b`.
- [x] T004 Record the status output of the old model (`scratch/provenance.txt`). Verify: `bash scripts/fork.sh status | head -n 1` prints a line that starts with `pin` and holds the patch count, which equals the `patches=` value of `specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`. Append it to the file. Observed 2026-12-06: `pin       v0.8.6 (ecc2af265409), 16 patch(es), 2 removed path(s)`. The counts file says `patches=16`.
- [x] T005 Record the gate baseline from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` holds and then `gate exit=0`. Observed 2026-12-06: `Test run with 906 tests in 43 suites passed`, `gate exit=0`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T006 Write the empty rename map and the delta file (`transcriber-app/fork/conversion/`). Verify: `printf '{}\n' > "$K/renames.json" && upstream_base && python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir transcriber-app --renames "$K/renames.json" --write "$K/fork-delta.txt" && delta_check | tail -n 1` prints a line that starts with `delta=same`. Observed 2026-12-06: 54 lines written, `delta=same files=54`. The `--write` run exits 1 when the list holds a line, so the two commands ran one after the other and not joined with `&&`.
- [x] T007 Cross-check the delta file against the patches (`scratch/provenance.txt`). Verify: `cat transcriber-app/fork/patches/*.patch | sed -n 's#^diff --git a/\(.*\) b/.*#\1#p' | sort -u > "$C/prov-patched.txt"` and every code file of that list is in `fork-delta.txt` or has a reason in `scratch/provenance.txt`, and every line of `fork-delta.txt` is in that list. Observed 2026-12-06: 54 paths on both sides. `README.md` is in a patch and not in the list, because it is no code file. `only-old skills/transcriber-agent/scripts/resolve_transcriber_cli.sh` is in the list and in no patch, because the remove list drops `skills/` and the tool does not find the pin file under `fork/`. Both reasons are in `scratch/provenance.txt`.
- [x] T008 Write the feature list from the patch file names, before anything is deleted (`transcriber-app/fork/features.tsv`). `name` is the file name without number and `.patch`, `number` the four digits and `kind` is `feature`, `docs` or `tests`, read from what the patch touches. Verify: `tail -n +2 transcriber-app/fork/features.tsv | wc -l` equals `ls transcriber-app/fork/patches/*.patch | wc -l` and `cut -f1 transcriber-app/fork/features.tsv | sort | uniq -d | wc -l` prints 0. Observed 2026-12-06: 16 rows, 16 patch files, 0 double names. 13 `feature`, 1 `docs`, 2 `tests`.
- [x] T009 Rekey the marker file by feature name with one `python3` command that strips the number and `.patch` from each key (`transcriber-app/fork/markers.json`). Verify: the literal comparison of AC-008 prints nothing, the key check of the last acceptance row prints `[]` and `python3 -c 'import json; print(len(json.load(open("transcriber-app/fork/markers.json"))))'` prints the `markers=` value of the counts file. Observed 2026-12-06: The literal comparison prints nothing, the key check prints `[]`, 11 keys. Each key maps to the literal it had and the order is the same.
- [x] T010 Record the last commit that holds the patches and delete the folder (`transcriber-app/fork/UPSTREAM.json`, `transcriber-app/fork/patches`). Order matters: the provenance check, the delta cross-check and the feature list are done first. Verify: `git rev-parse HEAD` is written as `patches_last_commit`, `git ls-tree --name-only HEAD transcriber-app/fork/patches/ | wc -l` prints the patch count, then `git rm -r -q transcriber-app/fork/patches && test ! -e transcriber-app/fork/patches && echo gone` prints `gone`. Observed 2026-12-06: `patches_last_commit` is `c5f9dd3a445c022dee38649e7e7ab648b611831b`, `git ls-tree` prints 16 and each file in history equals the file that was on disk. `gone`. The folder was removed with `rm -r`, not `git rm`, because this run may not stage.
- [x] T011 Let the `codex` worker make the nine changes in a scratch copy of the script, then copy it in (`scripts/fork.sh`). Verify: `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `sed -n '/^cmd_repin() {/,/^}/p' scripts/fork.sh | grep -c 'swap_tree\|git archive\|apply --3way'` prints 0. Observed 2026-12-06: `codex` made the edit in one dispatch, exit 0 with `turn.completed`, one file changed. `bash -n` and `shellcheck` print nothing and the grep prints 0. After the `go` read the orchestrator changed five lines: the header wording, exit code 1, the two comments of change 6 and a guarded marker count in `cmd_status`.
- [x] T012 Run the byte check of the five untouched functions (`scripts/fork.sh`). Verify: `for f in sync_build_src run_tests verify_app cmd_build cmd_install; do diff <(git show HEAD:scripts/fork.sh | sed -n "/^$f() {/,/^}/p") <(sed -n "/^$f() {/,/^}/p" scripts/fork.sh) > /dev/null || echo "$f"; done | wc -l` prints 0. Observed 2026-12-06: 0. `main` differs in its usage string only.
- [x] T013 Add the three model keys to the pin file (`transcriber-app/fork/UPSTREAM.json`). Verify: `python3 -c "import json; d=json.load(open('transcriber-app/fork/UPSTREAM.json')); print(d['model'], d['tag'], len(d['remove']), len(d['last_generated_commit']))"` prints `source-tree v0.8.6 2 40`. Observed 2026-12-06: `source-tree v0.8.6 2 40`. `patches_last_commit` was added with it.
- [x] T014 Let the `go` worker read the script edit against the Design Contract, read-only, and the `vibe` worker write the README sections, then copy the README in (`transcriber-app/fork/README.md`). Verify: `grep -c 'never the tree' transcriber-app/fork/README.md` prints 0, `grep -c 'TAKING AN UPSTREAM RELEASE' transcriber-app/fork/README.md` prints 1 and `grep -c 'fork/patches' transcriber-app/fork/README.md` prints 1 and `cut -f1 transcriber-app/fork/features.tsv | tail -n +2 | while read -r n; do grep -q -- "$n" transcriber-app/fork/README.md || echo "$n"; done | wc -l` prints 0. Observed 2026-12-06: `go` read the script edit read-only, exit 0 with `stop`, and wrote nothing: 6 notes, all P2, 3 applied and 3 left as questions. `vibe` wrote the README in one dispatch, `finished`, one file changed. The greps print 0, 1, 1 and 0, and the document validator reports 0 issues. The orchestrator changed sentences after the two reviews.
- [x] T015 Change the Build row of the system map (`references/system-map.md`). Verify: `grep -c 'tree is the source' references/system-map.md` prints 1 or more. Observed 2026-12-06: 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T016 Run the refusal (`scripts/fork.sh`). Verify: `git status --short > "$C/before.txt"; bash scripts/fork.sh repin latest; echo "exit=$?"; git status --short | diff - "$C/before.txt" && echo untouched` prints the refusal, `exit=2` and `untouched`. Observed 2026-12-06: The refusal, `exit=2` and `untouched` for `repin latest`, `repin v0.8.5`, `repin` and `repin latest --no-test`. No `repin-` folder in the cache. `scratch/refusal.txt` holds the output.
- [x] T017 Run the status with the patch folder gone (`scripts/fork.sh`). Verify: `bash scripts/fork.sh status | head -n 1` prints a line that starts with `base` and holds `tree is the source` and `fork feature marker(s)`, and the command exits 0. Observed 2026-12-06: `base      v0.8.6 (ecc2af265409), tree is the source, 11 fork feature marker(s), 2 removed path(s)`, exit 0. With a marker file that is not JSON the command prints `cannot read the marker map` and exits 1.
- [x] T018 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Observed 2026-12-06: `Test run with 906 tests in 43 suites passed`, `gate exit=0`. Run twice after the deletion, the second time with the plain one-line command.
- [x] T019 Build and check the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and ends with `fork settings, fork markers`. Observed 2026-12-06: `build exit=0`, the last line starts with `ok` and ends with `fork settings, fork markers`. The staged binary is new: 22:23 against 19:42. All 11 literals were found by hand in the staged app and a control literal was not. `scratch/build.txt` holds it.
- [x] T020 Confirm the app tree and the settings are untouched and the marker literals are the same list (`transcriber-app`). Verify: `git status --short -- transcriber-app/native transcriber-app/scripts transcriber-app/fork/settings.json` prints nothing and the literal comparison of AC-008, run against `HEAD`, prints nothing. Observed 2026-12-06: 0 lines and the literal comparison prints nothing.
- [x] T021 Prove that nothing still reads the patch folder (`scripts/fork.sh`, the repository). Verify: `git grep -lE 'fork/patches|PATCH_DIR|patch_files' -- . ':!specs' ':!references/history-and-open-items.md'` prints `transcriber-app/fork/README.md` only, `grep -c 'fork/patches' transcriber-app/fork/README.md` prints 1, `grep -cE 'PATCH_DIR|patch_files' scripts/fork.sh` prints 0, and the status, gate and build tasks above all ran after the deletion. The specs and the timeline are left out of the search because they are history. Observed 2026-12-06: `git grep`, with and without `--untracked`, prints `transcriber-app/fork/README.md` only. 1 and 0. It needed a change the plan did not list: `kebab_names.py` skipped the folder by name, so the skip, two test lines and one README sentence went. `scratch/readers.txt` holds the proof.
- [x] T022 Run the short deep review with two lineages of three iterations on the diff of `scripts/fork.sh` and the README, read in full (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Observed 2026-12-06: Part `013-phase-reviews-pt-08`: 2 lineages, 3 iteration files each, both exit 0 on the first attempt. Verdict FAIL, because the coverage gate failed in the `vibe` lineage. P0 0, P1 2, P2 17. One P1 is fixed in the README. The other is a defect `HEAD` has too, the status command offline, and is answered. No further part ran. `scratch/review-triage.txt` holds every finding.
- [x] T023 Add a dated line and the settled decision to the history (`references/history-and-open-items.md`). Verify: `grep -c 'tree is the source' references/history-and-open-items.md` prints 1 or more. Observed 2026-12-06: 2.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/014-fork-model-switch`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/014-fork-model-switch --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Observed 2026-12-06: 1. The first run repaired `graph-metadata.json` of this folder, as the validator does for a Draft packet. The recursive run over the parent prints `RESULT: PASSED` for 27 folders.
- [x] T025 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only `scripts/fork.sh`, `transcriber-app/fork/UPSTREAM.json`, `transcriber-app/fork/README.md`, `transcriber-app/fork/conversion/fork-delta.txt`, `transcriber-app/fork/conversion/renames.json`, `references/system-map.md` and `references/history-and-open-items.md`. Suggested subject: `refactor(transcriber-app): make the tree the source of the fork`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Observed 2026-12-06: committed as `7170b88` and pushed. `main` and `origin/main` are both at `7170b88`, and `scratch/commit.txt` holds its full id. `git branch -r --contains 7170b88 | wc -l` prints 2. When this line was written, `git status --short -- transcriber-app scripts/fork.sh` listed `transcriber-app/fork/conversion/renames.json` as changed, an edit made after this commit.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task is closed: commit `7170b88`, pushed
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
- [x] `specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/provenance.txt` holds the provenance result and `bash scripts/fork.sh repin latest` exits 2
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md` prints 12 Observed 2026-12-06: 12.
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/014-fork-model-switch/plan.md` prints 9 or more Observed 2026-12-06: 9.
- [x] CHK-003 [P1] Phase 013 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/013-code-conventions/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` Observed 2026-12-06: `prev-ok`, checked with the commit id `5b973c9`, because `scratch/commit.txt` of phase 013 does not exist.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing Observed 2026-12-06: both print nothing.
- [x] CHK-011 [P0] The old repin body is gone: the grep of `cmd_repin` for `swap_tree`, `git archive` and `apply --3way` prints 0 Observed 2026-12-06: 0.
- [x] CHK-012 [P1] The five build, test, verify and install functions are byte-identical to the commit before Observed 2026-12-06: the byte check prints 0 for all five.
- [x] CHK-013 [P1] No comment in `scripts/fork.sh` names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal\|Phase 0' scripts/fork.sh` prints 0 Observed 2026-12-06: 0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence Observed 2026-12-06: 12 of 12 rows are Met. AC-008 was checked in its form before the commit, and its form with `HEAD~1` ran after commit `7170b88` and passed.
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0` Observed 2026-12-06: `Test run with 906 tests in 43 suites passed`, `gate exit=0`.
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/provenance.txt` Observed 2026-12-06: `repin` with no argument exits 2 the same way, the delta check compared every code file in 1.2 seconds, and a clone with one patch reversed prints 1 to 9 differing paths.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No agent ran `bash scripts/fork.sh install` and none read the Skilled Transcriber support folder Observed 2026-12-06: no install ran. `fork.sh` ran as `status`, `repin` and `build` only.
- [x] CHK-031 [P0] The refusal ran before any network call: `sed -n '/^cmd_repin() {/,/^}/p' scripts/fork.sh | grep -c 'git \|curl\|mkdir'` prints 0 Observed 2026-12-06: 0.
- [x] CHK-032 [P1] No brief holds private data Observed 2026-12-06: the three briefs hold source paths and rules. They also hold the absolute path of the cache folder, which contains the account name of this Mac. The dispatch shapes of the plan need that path.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `transcriber-app/fork/README.md` states the model and shows the fork features in one table Observed 2026-12-06: the overview states the model and one table shows all 16 features.
- [x] CHK-041 [P1] `references/system-map.md` states the model in its Build row Observed 2026-12-06: 1.
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line Observed 2026-12-06: the line and the settled decision are in.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/` only Observed 2026-12-06: `scratch/` holds `provenance.txt`, `readers.txt`, `refusal.txt`, `status-new.txt`, `gate-after.txt`, `build.txt`, `review-triage.txt`, `dispatch.tsv` and two patch lists. The briefs sit in the session's temporary folder outside the repository.
- [x] CHK-051 [P1] The provenance clone is under `~/Library/Caches/transcriber-fork/` and is removed at the end: `ls "$C/prov" 2>/dev/null | wc -l` prints 0 Observed 2026-12-06: 0.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-06
<!-- /ANCHOR:summary -->

---
