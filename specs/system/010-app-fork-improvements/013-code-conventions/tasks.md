---
title: "Tasks: Phase 13: code-conventions"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "code conventions tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 13: code-conventions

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

**No decision gate.** The operator answered questions Q1 to Q8 of `../spec.md` on 2026-12-06: the tree becomes the source, every Swift file gets a kebab-case name and Q3 to Q8 as recommended. The first Setup task confirms that the answers are on file.

- [x] T001 Confirm the operator's answers are on file (`../spec.md`). Verify: `grep -c '^- Answered, question Q[1-8]' specs/system/010-app-fork-improvements/spec.md` prints 8. If it prints less, mark the task `[B]` and stop. Observed 2026-12-06: 8.
- [x] T002 Confirm the dictionary corpora are committed, the tree is clean and record the run-time counts (`specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`). The corpora are test-only suites of packet `015-dictionary-meeting-vocabulary-research`, built under the stacked-patch model before this phase, so more patch files and two more test files exist than on 2026-12-06. Verify: `git merge-base --is-ancestor <corpora commit id> HEAD && echo corpora-ok` prints `corpora-ok`, `git status --short -- transcriber-app scripts/fork.sh` prints nothing, and the file holds four lines: `corpora_commit=<id>`, `patches=` with the output of `ls transcriber-app/fork/patches/*.patch | wc -l`, `swift=` with the output of `git -C transcriber-app ls-files '*.swift' | wc -l` and `markers=` with the number of keys of `transcriber-app/fork/markers.json`. Every later task of phases 013 to 026 that names a count of patches or of Swift files means the value in this file. Where a doc of these phases prints another number, the file wins and the doc is corrected before phase 014 starts. Observed 2026-12-06: corpora-ok, counts.txt holds b3cfd6e, patches=16, swift=715, markers=11.
- [x] T003 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Observed 2026-12-06: 1, codex-cli 0.174.0, vibe 3.2.1, opencode v2.4.5, 1.
- [x] T004 Seed the work copy from the tree (`$A`). Verify: `work_copy && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1. Observed 2026-12-06: tree-ok and 1.
- [x] T005 Record the gate baseline from the tree (`scratch/baseline.txt`). Verify: `gate "$(gate_list)"` prints `Test run with 771 tests in 37 suites passed` and then `gate exit=0`. Write the result line, the list and `grep -c 'warning:' "$C/gate-last.log"` into `scratch/baseline.txt`. Observed 2026-12-06: 771 tests in 37 suites passed, gate exit=0, 27 warnings.
- [x] T006 Record the inventory per later phase (`scratch/inventory.txt`). Verify: `git -C transcriber-app ls-files '*.swift' | wc -l` prints 715 and the file holds the file and line count of phases 016 to 020, which the plan gives as 170, 148, 106, 108 and 245 files. Observed 2026-12-06: 715, inventory.txt written.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T007 Write the conventions file from the rule table of `spec.md`, one section per language, with the kebab rule and its examples (`transcriber-app/fork/code-conventions.md`). Verify: `python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py transcriber-app/fork/code-conventions.md` reports no blocking error and `grep -c 'qwen3-asr-config' transcriber-app/fork/code-conventions.md` prints 1 or more. Observed 2026-12-06: VALID and 1.
- [x] T008 Write the exclusion list (`transcriber-app/fork/conversion/exclusions.txt`). Verify: `grep -vc '^#' transcriber-app/fork/conversion/exclusions.txt` prints 5. Observed 2026-12-06: 5.
- [x] T009 Build `logic_diff.py` to the Design Contract, with repository mode, `--path`, folder mode, its tests and the ten mutants (`transcriber-app/fork/conversion/logic_diff.py`). Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py' -k logic 2>&1 | tail -n 1` prints `OK`. Observed 2026-12-06: OK, 65 logic tests.
- [x] T010 Build `convention_check.py` with its tests (`transcriber-app/fork/conversion/convention_check.py`). Verify: `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app | tail -n 1` prints `violations=<n>` with n above 1,000, since no file has a header yet. Measured: 1,259, of which 779 are missing headers. Observed 2026-12-06: violations=1259.
- [x] T011 Build `apply_mechanical.py` with its tests (`transcriber-app/fork/conversion/apply_mechanical.py`). Verify: the test `second_run_changes_nothing` passes and the test `output_passes_logic_diff` passes. Observed 2026-12-06: both tests pass.
- [x] T012 Build `plan_slices.py` with its tests (`transcriber-app/fork/conversion/plan_slices.py`). Verify: `python3 -I transcriber-app/fork/conversion/plan_slices.py list "$A" 'native/TranscriberNative/Sources/TranscriberApp/M*.swift' | wc -l` prints 106. Observed 2026-12-06: 106.
- [x] T013 Build `kebab_names.py` with a test per rule line and the sixteen names of the Design Contract (`transcriber-app/fork/conversion/kebab_names.py`). Verify: `python3 -I transcriber-app/fork/conversion/kebab_names.py name Qwen3AsrConfig` prints `qwen3-asr-config` and `python3 -I transcriber-app/fork/conversion/kebab_names.py map transcriber-app > "$C/work/map.json" && python3 -I transcriber-app/fork/conversion/kebab_names.py check "$C/work/map.json" transcriber-app | tail -n 1` prints `renames=712 collisions=0 case-only=2`. Observed 2026-12-06: qwen3-asr-config and renames=712 collisions=0 case-only=2.
- [x] T014 Write the README of the tool folder in the code-folder shape (`transcriber-app/fork/conversion/README.md`). Verify: `python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py transcriber-app/fork/conversion/README.md` reports no blocking error. Observed 2026-12-06: VALID.
- [x] T015 Run the four suites that read source files and add each passing one to `TEST_FILTERS` (`scripts/fork.sh`). Verify: `gate 'ComputerUseSettingsTests|UpdateFailureGuidanceTests|FeedbackCaptureTranscriptTests|MeetingRecordingWriterTests'` prints a result line. A suite that fails stays out and is named in `scratch/baseline.txt`. Then `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing and `gate "$(gate_list)"` prints `gate exit=0`. Write the new result line into `scratch/baseline.txt`. Observed 2026-12-06: 135 tests in 6 suites passed alone, all four added, lint clean, 906 tests in 43 suites passed, gate exit=0.
- [x] T016 Record the full unfiltered baseline, by the operator's answer to question Q7 (`scratch/full-baseline.txt`). Verify: the file holds the last line of `swift test --package-path "$C/src/native/TranscriberNative" --scratch-path "$C/spm/test"` and the names of the failing tests. It is a record and never a gate. Observed 2026-12-06: exit 1, no result line, MLX metallib missing in the test process.
- [x] T017 Run the pilot: ten files of `TranscriberCore`, five each on `go` and `vibe`, through the mechanical layer, one dispatch each, `slice_check` and `slice_merge` (`$W`). Verify: both slices print `logic_changes=0` and `violations=0`, and `gate "$(gate_list)" "$A"` prints `gate exit=0`. Observed 2026-12-06: p1 and p2 logic_changes=0 violations=0, gate on the work copy 906 tests in 43 suites, gate exit=0.
- [x] T018 Run one edit canary on `devin` and one on `codex`, each a one-line edit of one file in a throwaway git folder outside every checkout, with the dispatch shapes of `plan.md` (`scratch/routes.txt`). Verify: for each folder `git diff --stat | tail -1` names 1 file changed, and `scratch/routes.txt` holds four lines, each `<route>=ok` or `<route>=out`. A route marked `out` joins no wave of a later phase and its share goes to the other routes. Observed 2026-12-06: 1 file changed on devin and on codex, routes.txt holds four lines.
- [x] T019 Run the merge spike in a scratch folder outside every checkout (`scratch/pilot.txt`). Verify: the file holds the count of spike files, the count with a conflict and the hunks, from the exit codes of `git merge-file -p --diff3`. Observed 2026-12-06: 8 pilot files: 2 conflict unconverted, 3 fully converted, 9 and 12 hunks.
- [x] T020 Record and discard the pilot and the spike (`scratch/pilot.txt`). Verify: the file holds both pilot outcomes, the minutes and the retries, then `rm -rf "$C/work" && git status --short -- transcriber-app/native transcriber-app/scripts | wc -l` prints 0. Observed 2026-12-06: pilot.txt complete, work copy gone, 0.
- [x] T021 Add the key file rows for `code-conventions.md` and `conversion/` and name the guard suites in the gate wording (`transcriber-app/fork/README.md`). Verify: `grep -c 'code-conventions.md' transcriber-app/fork/README.md` prints 1 or more. Observed 2026-12-06: 1.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T022 Run every tool test (`transcriber-app/fork/conversion`). Verify: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py' 2>&1 | tail -n 1` prints `OK`. Observed 2026-12-06: OK, 216 tests.
- [x] T023 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the result line that `scratch/baseline.txt` holds after the guard suites and then `gate exit=0`. Observed 2026-12-06: 906 tests in 43 suites passed, gate exit=0.
- [x] T024 Build and check the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and names `fork settings`. Observed 2026-12-06: ok line with fork settings, fork markers.
- [x] T025 Confirm the app tree is untouched (`transcriber-app`). Verify: `git status --short -- transcriber-app/native transcriber-app/scripts | wc -l` prints 0. Observed 2026-12-06: 0.
- [x] T026 Run the short deep review with two lineages of three iterations on the five tools and the conventions file (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Observed 2026-12-06: part 07, lineages go and vibe with three iterations each, verdict FAIL with P0 0, P1 4 and P2 28. The four P1 are confirmed and fixed: the checker now exits 2 on a missing or empty scope list, and two sentences of the conventions file now match the tools. 220 tool tests OK after the fix. The FAIL comes from the coverage gate of the review, which is open. Triaged 2026-12-06: of the 28 P2, 16 are fixed, 4 are duplicates, 2 were already fixed, 1 is false and 5 are left on purpose, each listed in `implementation-summary.md`. 235 tool tests OK after those fixes. The coverage gate stays failed and no further review part ran, so the review did not pass.
- [x] T027 Add a dated line for the conversion tools to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'code-conventions' references/history-and-open-items.md` prints 1 or more. Observed 2026-12-06: 1.
- [x] T028 Validate this folder (`specs/system/010-app-fork-improvements/013-code-conventions`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/013-code-conventions --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Observed 2026-12-06: RESULT: PASSED.
- [x] T029 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only `transcriber-app/fork/code-conventions.md`, `transcriber-app/fork/conversion/`, `transcriber-app/fork/README.md`, `scripts/fork.sh` and `references/history-and-open-items.md`. Suggested subject: `feat(transcriber-app): add the code conventions and the conversion tools`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Observed 2026-12-06: committed as `5b973c9` and pushed. The review triage fixes followed as commit `c5f9dd3`, also pushed. Both are on `origin/main`, which stands at `7170b88`, and `scratch/commit.txt` holds the full id of `5b973c9`. `git branch -r --contains 5b973c9 | wc -l` prints 2. The `git status` half was not recorded right after the push.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task is closed: commit `5b973c9` with follow-up `c5f9dd3`, both pushed
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
- [x] `transcriber-app/fork/conversion/logic_diff.py` exists and the tool tests end with `OK`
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/013-code-conventions/spec.md` prints 11
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/013-code-conventions/plan.md` prints 9 or more
- [x] CHK-003 [P1] The operator's answers are recorded: `grep -c '^- Answered, question Q[1-8]' specs/system/010-app-fork-improvements/spec.md` prints 8
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Every mutant of the Design Contract is caught by a test
- [x] CHK-011 [P0] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [x] CHK-012 [P1] The tools compile: `python3 -I -m py_compile transcriber-app/fork/conversion/*.py` prints nothing
- [x] CHK-013 [P1] No code comment names a spec path, a phase number or a requirement id: `grep -c 'REQ-\|specs/personal\|Phase 0' transcriber-app/fork/conversion/*.py | grep -vc ':0$'` prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints a result line that ends in `passed` and then `gate exit=0`
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a test in `test_logic_diff.py`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The tools read source files and write only the paths they are given. None opens a network connection: `grep -c 'urllib\|requests\|socket' transcriber-app/fork/conversion/*.py | grep -vc ':0$'` prints 0
- [x] CHK-031 [P0] No brief of the pilot holds private data
- [x] CHK-032 [P1] N/A for auth: the phase adds no credential
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `transcriber-app/fork/README.md` lists the conventions file and the tool folder
- [x] CHK-041 [P1] `transcriber-app/fork/conversion/README.md` names every file of its folder
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes live in `specs/system/010-app-fork-improvements/013-code-conventions/scratch/` only
- [x] CHK-051 [P1] The work copy and the pilot worktrees stay under `~/Library/Caches/transcriber-fork/` and are gone at the end: `ls "$C/work" 2>/dev/null | wc -l` prints 0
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
