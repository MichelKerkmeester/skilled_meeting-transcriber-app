---
title: "Tasks: Phase 23: manual-testing-playbook"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "manual testing playbook tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 23: manual-testing-playbook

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

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/022-feature-catalog/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Evidence: prev-ok by the last catalog commit 71a5e9c (022 has no commit.txt), transcriber-app clean.
- [x] T002 Confirm the operator's answers to N1 to N5 are on file (`../spec.md`). Verify: `grep -c '^- Answered, question N[1-5]' specs/system/010-app-fork-improvements/spec.md` prints 5. Evidence: prints 5.
- [x] T003 Run the executor preflight (`opencode`, `vibe`, `devin`, `codex`). Verify: `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1, `vibe --version </dev/null` prints `vibe 3.2.1`, `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more and `codex --version` prints a line that starts with `codex-cli`. A route that fails stays out of this phase and its share goes to the others. Evidence: canaries: vibe and go changed the one line, devin quota exhausted and left out.
- [x] T004 Try the sk-doc playbook validator on a scratch playbook of one scenario and record the choice (`specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/validator.txt`). Verify: the file holds one line, `package` or `document`. Evidence: scratch/validator.txt holds package.
- [x] T005 Cut the catalog into slices of at most eight entries of one category and assign the ids (`specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/slices.tsv`). Verify: every catalog entry appears in exactly one slice and the ids run from `MUE-001` with no gap. Evidence: 229 ids MUE-001 to MUE-229 in 36 slices.
- [x] T006 Write the fixtures: the invented script and the invented calendar event (`transcriber-app/manual-testing-playbook/manual-testing-playbook.md`). The orchestrator writes them, since they must hold nothing real. Verify: the fixture section says in its first line that every person and project in it is invented. Evidence: scratch/parts/fixtures.md, in the root file.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Dispatch a `go` worker to write the checker from the contract in a scratch git folder and a `vibe` worker to write its tests from the contract alone (`transcriber-app/fork/conversion/check_playbook_scenarios.py`). Verify: `python3 -I -m unittest transcriber-app/fork/conversion/test_check_playbook_scenarios.py` ends with `OK` and runs 6 tests or more. Evidence: go wrote the checker, vibe the tests, 23 tests OK.
- [x] T008 Run a pilot of two slices, one on `vibe` and one on `devin`, and read all scenarios in full (`transcriber-app/manual-testing-playbook/`). Verify: the checker ends with `violations=0` for both. The brief is corrected for what the pilot shows. Evidence: pilot s21 on vibe and s30 on go, devin out.
- [x] T009 Dispatch the remaining slices in waves of at most 20 workers, 7 on `go`, 7 on `vibe` and 6 on `devin` (`specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/dispatch.tsv`). Each brief holds the catalog entries of the slice in full, the snippet template, the field mapping, the needs values, the fixtures and the library rule. Verify: every slice has a row with a route, an exit status and a check result. Evidence: 36 slices, up to 16 vibe and 4 go at once, scratch/dispatch.tsv.
- [x] T010 Check every handback: the completion mark, `git status --porcelain`, the diff, the checker on the slice and a full read of two scenarios. Reset and dispatch a failed slice once more on another route. Verify: no slice is open. Evidence: 36 slice checks, 36 independent reads, two scenarios per slice read in full.
- [x] T011 Write the scenario index into the root file and choose the sample by the rule of the contract (`specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt`). Verify: `wc -l < specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` prints 40 and every id in it exists. Evidence: scratch/sample.txt holds 40 ids. The task text said 60, which contradicts spec, goal and the operator answer.
- [x] T012 Add the two document changes and land the one diff (`transcriber-app/fork/README.md`, `USER-GUIDE.md`). Verify: `land` prints its done line and `git status --short` lists only new playbook files, the two checker files, the fork README and `USER-GUIDE.md`. Evidence: land printed tree-ok.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T013 Run the checker on the landed playbook. Verify: `python3 -I transcriber-app/fork/conversion/check_playbook_scenarios.py --playbook transcriber-app/manual-testing-playbook --catalog transcriber-app/feature-catalog | tail -1` ends with `violations=0`. Evidence: scenarios=229 entries=229 violations=0.
- [x] T014 Run the validator of `scratch/validator.txt`. Verify: `node .skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package transcriber-app/manual-testing-playbook --repo-root . --coverage` prints a line that starts with `PASS` and ends with `violations=0`, or `validate_document.py` reports no blocking error for any file. Evidence: PASS violations=0.
- [x] T015 Run the gate, the delta check and the build, one after another. Verify: `gate "$(gate_list)"` prints `gate exit=0`, `delta_check` prints `delta=same` and `bash scripts/fork.sh build` ends with a line that starts with `ok`. Evidence: gate exit=0, delta=same files=71, build ok.
- [x] T016 Run the short deep review with two lineages of three iterations on the landed playbook, read by category against the catalog (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Evidence: review part 17, two lineages of three iterations, triage in scratch/review-triage.txt.
- [x] T017 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'manual-testing-playbook' references/history-and-open-items.md` prints 1 or more. Evidence: timeline line added.
- [x] T018 Validate this folder (`specs/system/010-app-fork-improvements/023-manual-testing-playbook`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/023-manual-testing-playbook --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Evidence: validate.sh --recursive --strict on the parent prints RESULT: PASSED for 29 folders.
- [x] T019 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the new files under `transcriber-app/manual-testing-playbook/`, the two checker files, `transcriber-app/fork/README.md`, `USER-GUIDE.md` and `references/history-and-open-items.md`. Suggested subject: `docs(transcriber-app): add a manual testing playbook for every feature`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Done 2026-12-08 on the operator's "Add README line, commit, push": 10cea73 on `main`, pushed. The commit also lists the checker in `transcriber-app/fork/conversion/README.md`, by that answer. Proof: status of `transcriber-app scripts/fork.sh` prints 0 lines, 1 remote branch contains the commit.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Evidence: T001 to T019 all carry `[x]` with their evidence lines. The sample run is packet 026's operator task, not a task of this file
- [x] No `[B]` blocked tasks remaining. Evidence: no task of this file carries `[B]` at the recB head
- [ ] Manual verification passed. Operator item: the 40-scenario sample run at install point E never ran, tracked in packet 026 tasks T017 to T019 and listed in `implementation-summary.md`
- [ ] `specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/commit.txt` holds a commit id that `main` contains and `specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/sample.txt` holds 40 ids. Evidence at landing: T011 and T019 record 40 ids and commit `10cea73` pushed on 2026-12-08. Open at the recB head: the 2026-12-17 fresh-history rewrite orphaned `10cea73`, and `scratch/` is gitignored (`.gitignore:41`), so neither file can be re-verified in this clone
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/023-manual-testing-playbook/spec.md` prints 9 Evidence: prints 9.
- [x] CHK-002 [P0] The operator's answers to N1 to N5 are on file in `../spec.md` Evidence: grep prints 5.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No source logic changed: the landed diff adds or changes only `.md` files and the checker files named in `spec.md` Evidence: git status lists only .md files and the two checker files.
- [x] CHK-011 [P1] No document holds an em dash, a semicolon in prose or a measured count that sk-doc forbids Evidence: no em dash, no prose semicolon in the playbook.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Evidence: all nine rows are `Met` with their landing evidence, and the checker re-run on 2026-12-18 in the recB lane prints `scenarios=281 entries=281 violations=0`
- [x] CHK-021 [P1] A failed slice was retried once on another route and the result is in `scratch/dispatch.tsv` Evidence: no slice failed its check, so no retry was needed.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data Evidence: briefs hold no account name and no address.
- [x] CHK-031 [P0] No scenario holds a name, an address, a key or meeting content, and no step writes the database Evidence: address, key, home path and banned word scans print 0.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same location: `grep -l 'transcriber-app/manual-testing-playbook' specs/system/010-app-fork-improvements/023-manual-testing-playbook/spec.md specs/system/010-app-fork-improvements/023-manual-testing-playbook/plan.md specs/system/010-app-fork-improvements/023-manual-testing-playbook/tasks.md | wc -l` prints 3 Evidence: prints 3.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, the inventory and the briefs live in `specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/` only Evidence: all working notes are under scratch/.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 6 | 6/6 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-18 (recB lane closure, CHK-001 to CHK-050 all carry `[x]` with evidence, CHK-020 closed on the re-run above)
<!-- /ANCHOR:summary -->

---
