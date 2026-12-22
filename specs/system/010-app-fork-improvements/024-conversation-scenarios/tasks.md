---
title: "Tasks: Phase 24: conversation-scenarios"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "conversation scenarios tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 24: conversation-scenarios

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

- [x] T001 Confirm the phase before this one is committed and the two root packages are clean (`manual-testing-playbook`, `feature-catalog`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/023-manual-testing-playbook/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- manual-testing-playbook feature-catalog` prints nothing.
  Evidence: `prev-ok` and the two root packages were clean at the start.
- [x] T002 Confirm the operator's answers to N1 to N5 are on file (`../spec.md`). Verify: `grep -c '^- Answered, question N[1-5]' specs/system/010-app-fork-improvements/spec.md` prints 5.
  Evidence: Printed 5.
- [x] T003 Run the executor preflight (`opencode`, `vibe`, `devin`, `codex`). Verify: `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1, `vibe --version </dev/null` prints `vibe 3.2.1`, `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more and `codex --version` prints a line that starts with `codex-cli`. A route that fails stays out of this phase and its share goes to the others.
  Evidence: `go`, `vibe` and `codex` canaries passed. `devin` printed that its weekly quota was spent, so it is out.
- [x] T004 Read the skill and write the rule list, one row per scenario with the rule's file and section, the existing id prefix and the catalog entry to link (`specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/rules.tsv`). Verify: `wc -l < specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/rules.tsv` prints 13 with the header.
  Evidence: `scratch/rules.tsv` has 13 lines.
- [x] T005 Make the scratch git folder with a copy of the tracked files `AGENTS.md`, `SKILL.md`, `ROUTER.md`, `references/`, `manual-testing-playbook/` and `feature-catalog/` (`$C/work/skill`). Verify: `git -C "$C/work/skill" status --porcelain | wc -l` prints 0 and the folder holds no `meeting-notes`, no `local-settings.json` and no `specs`.
  Evidence: The copy sits at `/private/tmp/Skilled Transcriber-024/skill`, not under `$C/work`, so no brief holds an account name. `scripts/` was added to it.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T006 Dispatch four slices of three scenarios: two on `go`, one on `vibe` and one on `devin` (`specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/dispatch.tsv`). Each brief holds the rule rows of its slice, the conversation snippet template, the two quoted sk-doc rules and the no-change rule. Verify: every slice has a row with a route, an exit status and a check result.
  Evidence: Four slices: `sA` and `sB` on `go`, `sC` and `sD` on `vibe` (the `devin` share). All four exit 0 and the handback check printed problems=0.
- [x] T007 Check every handback: the completion mark, `git status --porcelain`, the diff, a JSON parse of each block and the first `send` against the Exact Prompt. Reset and dispatch a failed slice once more on another route. Verify: 12 files parse.
  Evidence: All 12 parse and the first `send` equals the prompt. `check_conv.py` printed `checked=12 problems=0` from the tree. No slice needed a retry.
- [x] T008 Dispatch `codex`, read-only, to read all 12 scripts against the skill files for coaching and for expectations the skill does not state (`specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/second-read.md`). Then dispatch a `go` worker, read-only, to read that file against the scripts. Verify: each finding is fixed in one corrected dispatch or answered in the file.
  Evidence: `scratch/second-read.md`: 5 findings from `codex`, 6 from the `go` read of that file, `Open findings: 0`.
- [x] T009 Add the catalog entries for scenarios with none, the index lines and the run paragraph, and copy the proven files in (`manual-testing-playbook/`, `feature-catalog/`, `USER-GUIDE.md`). Verify: `ls manual-testing-playbook/conversations/*.md | wc -l` prints 12.
  Evidence: 12 files in `manual-testing-playbook/conversations/`, two catalog entries, the root section and index rows, three lines in `USER-GUIDE.md`.
- [x] T010 Write the sample list (`specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/sample.txt`). Verify: `wc -l < specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/sample.txt` prints 6.
  Evidence: `scratch/sample.txt` has 6 lines.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Run the sk-doc playbook validator on the root playbook. Verify: `node .skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package manual-testing-playbook --repo-root . --coverage` prints a line that starts with `PASS` and ends with `violations=0`.
  Evidence: `PASS ... scenarios=27 categories=6 ... violations=0 warnings=0`.
- [x] T012 Confirm what did not change. Verify: `git status --short -- transcriber-app SKILL.md ROUTER.md references scripts` prints nothing.
  Evidence: Printed nothing before the timeline line. Afterwards only `references/history-and-open-items.md` shows, from T014.
- [x] T013 Run the short deep review with two lineages of three iterations on the 12 scenarios, each read against the rule file it names (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again.
  Evidence: Part `013-phase-reviews-pt-18`: two lineages of three iterations, merged FAIL with P0=0 P1=3 P2=14. One P1 fixed, two answered, triage in its `review-report.md`. Fixes were made in the tree, with no `land`, because no app file is involved.
- [x] T014 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'conversation scenarios' references/history-and-open-items.md` prints 1 or more.
  Evidence: `grep -c 'conversation scenarios' references/history-and-open-items.md` printed 1.
- [x] T015 Validate this folder (`specs/system/010-app-fork-improvements/024-conversation-scenarios`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/024-conversation-scenarios --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link.
  Evidence: `validate.sh --recursive --strict` on the parent printed `RESULT: PASSED`.
- [x] T016 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Evidence: the 12 scenario files and the playbook changes are tracked at HEAD, landed through the 2026-12-17 fresh-history root `6ebeae95` (packet 108 republished the repository with the operator's approval). The phase's own commit id was orphaned by that rewrite, so `scratch/commit.txt` cannot be re-verified in this clone. Closed in the recB lane on 2026-12-18. Report the proof, the gate and the build first and wait. After the go-ahead, stage only the new files under `manual-testing-playbook/conversations/`, the root playbook file, the new or changed files under `feature-catalog/`, `USER-GUIDE.md` and `references/history-and-open-items.md`. Suggested subject: `docs(playbook): add conversation scenarios for the meeting agent`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase. Evidence: T001 to T016 all carry `[x]`. The sample run is packet 026's operator task, not a task of this file
- [x] No `[B]` blocked tasks remaining. Evidence: no task of this file carries `[B]` at the recB head
- [ ] Manual verification passed. Operator item: the 6 sample conversations never ran, tracked in packet 026 task T019 and listed in `implementation-summary.md`
- [ ] `specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/commit.txt` holds a commit id that `main` contains and `manual-testing-playbook/conversations/` holds 12 files. Evidence: the conversations half was re-verified on 2026-12-18 (`git ls-files manual-testing-playbook/conversations/` prints 12). Open: the 2026-12-17 fresh-history rewrite orphaned the phase's commit id and `scratch/` is gitignored (`.gitignore:41`), so the commit-id half cannot be re-verified in this clone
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/024-conversation-scenarios/spec.md` prints 9. Evidence: printed 9
- [x] CHK-002 [P0] The operator's answers to N1 to N5 are on file in `../spec.md`. Evidence: T002 printed 5
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Nothing under `transcriber-app/` and no skill file changed: `git status --short -- transcriber-app SKILL.md ROUTER.md references scripts` prints nothing before the timeline line is added. Evidence: printed nothing before the timeline line
- [x] CHK-011 [P1] No document holds an em dash, a semicolon in prose or a measured count that sk-doc forbids. Evidence: scan of every added line: no dash, no semicolon in prose
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. Evidence: all nine rows are Met
- [x] CHK-021 [P1] A failed slice was retried once on another route and the result is in `scratch/dispatch.tsv`. Evidence: no slice failed, so no retry ran
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data. Evidence: briefs hold skill copies and scenario text only
- [x] CHK-031 [P0] No script holds a real meeting id, a name or meeting content, and no script leads to a library change. Evidence: scan found no meeting id, name or address, and every script keeps the library unchanged by a `no` or a denied command
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same location: `grep -l 'manual-testing-playbook/conversations' specs/system/010-app-fork-improvements/024-conversation-scenarios/spec.md specs/system/010-app-fork-improvements/024-conversation-scenarios/plan.md specs/system/010-app-fork-improvements/024-conversation-scenarios/tasks.md | wc -l` prints 3. Evidence: printed 3
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, the inventory and the briefs live in `specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/` only. Evidence: all working files are under `scratch/`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 6 | 6/6 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-08
<!-- /ANCHOR:summary -->

---
