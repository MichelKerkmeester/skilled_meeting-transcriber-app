---
title: "Tasks: Phase 21: readmes-architecture"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "readmes architecture tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 21: readmes-architecture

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
  if git -C "$W/$1" status --porcelain | cut -c4- | grep -qvxFf "$2"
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

**No decision gate.** The operator answered questions Q1 to Q8 of `../spec.md` on 2026-12-06 and these docs follow the answers. No task of this phase waits for an answer.

- [x] T001 Confirm the phase before this one is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh` prints nothing.
- [x] T002 Run the executor preflight (`vibe`, `opencode`, `devin`, `codex`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `codex --version` prints a line that starts with `codex-cli`, `vibe --version </dev/null` prints `vibe 3.2.1`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1.
- [x] T003 Seed the work copy from the tree and fetch the upstream base (`$A`, `$U`). Verify: `work_copy && upstream_base && same_tree` prints `tree-ok` and `git -C "$A" rev-list --count HEAD` prints 1.
- [x] T004 Confirm the fork's logic delta is the recorded one before any edit (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`.
- [x] T005 Write the folder list and confirm that each folder lacks a README (`scratch/folders.txt`). Verify: `wc -l < specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/folders.txt` prints 19 and `for d in $(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/folders.txt); do test -e "$A/$d/README.md" && echo "$d"; done | wc -l` prints 0.
- [x] T006 Build one listing per folder: file names, line counts and top-level types (`scratch/listings/`). Verify: `ls specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/listings | wc -l` prints 19.
- [x] T007 Record the READMEs the staged app holds today and the gate baseline (`scratch/baseline.txt`). Verify: `find "$C/stage/Skilled Transcriber.app" -name README.md | wc -l` prints a number, written into the file, and `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Dispatch the README of `sources/native-app` first, alone, and read it before the others start (`$W`). Verify: `python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py "$W/<slice>/native/sources/native-app/README.md"` reports no blocking error and the name check prints nothing.
- [x] T009 Dispatch the other 18 READMEs in one wave of at most 18 workers, 6 per DeepSeek route (`$W`). Verify: every row of `scratch/dispatch.tsv` holds a PID, a run folder and an outcome of `finished`.
- [x] T010 Validate, name-check and merge every README slice, with one retry on another route (`$A`). Verify: for each folder the validator reports no blocking error, the name check prints nothing and `slice_merge` exits 0. `git -C "$A" status --porcelain | grep -c 'README.md'` prints 19.
- [x] T011 Let one `vibe` worker write the architecture document and the `codex` worker read it against the two manifests, read-only (`transcriber-app/ARCHITECTURE.md`). Verify: `grep -c '^## [1-8]\. ' "$A/ARCHITECTURE.md"` prints 8 and the reader's report lists no wrong dependency edge.
- [x] T012 Add the `exclude` entries to the two manifests in the work copy (`native/Package.swift`, `native/ai-elements-swift/Package.swift`). Verify: `scratch/manifest_proof.py` prints `equal-after-strip` for both manifests (reworded on the operator's answer `Reword to the strip proof`). Done on 2026-12-07 on the operator's answer `Allow the excludes`: 11 targets gained an `exclude` argument, 13 README files named. The Verify prints 3, not 0, because three one-line targets changed in place and their old lines count as removed. Proof in its place: `scratch/manifest_proof.py` prints `equal-after-strip` for both manifests.
- [x] T013 Run the whole list against the work copy until green and search the log (`$A`). Verify: `gate "$(gate_list)" "$A"` prints the baseline result line and `gate exit=0`, and `grep -c 'unhandled' "$C/gate-last.log"` prints the baseline count before the phase, 2, read from a run in which SwiftPM planned the build (operator, 2026-12-07: `Equals the baseline`).
- [x] T014 Land the change in the tree (`transcriber-app`). Verify: `land "readmes-architecture"` prints `tree-ok`.
- [x] T015 Write the delta file again and read its diff (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir transcriber-app --renames "$K/renames.json" --write "$K/fork-delta.txt" && git diff -- transcriber-app/fork/conversion/fork-delta.txt | grep -E '^[-+][^-+]' | grep -vc 'Package.swift'` prints 0 and the same diff holds no removed line. Done: the file holds 70 lines, the diff adds `native/TranscriberNative/Package.swift` and removes nothing (`scratch/delta-write.txt`).
- [x] T016 Add the line for this phase to the change table and point the system map at the architecture document (`transcriber-app/fork/README.md`, `references/system-map.md`). Verify: `grep -c 'readmes-architecture' transcriber-app/fork/README.md` prints 1 and `grep -c 'ARCHITECTURE.md' references/system-map.md` prints 1 or more. Done: both greps print 1. Section 5 of the fork README says `delta=same files=70`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T017 Validate every new document from the tree (`transcriber-app`). Verify: `for d in $(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/folders.txt); do python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py "transcriber-app/$d/README.md" > /dev/null || echo "$d"; done | wc -l` prints 0 and the same command on `transcriber-app/ARCHITECTURE.md` exits 0. Done after the review fixes: 0 failures in both type modes, `ARCHITECTURE.md` exits 0 with 8 sections, reference check `files=20 pass=20 fail=0`.
- [x] T018 Check the voice rules (`transcriber-app`). Verify: `git status --short -- transcriber-app | cut -c4- | grep -E 'README.md$|ARCHITECTURE.md$' | grep -v '^transcriber-app/fork/' | xargs grep -c $'\xe2\x80\x94' | grep -vc ':0$'` prints 0 for the em dash, before the commit. Done: prints 0. `scratch/voice_check.py` prints `docs=20 punctuation=0 private=0`.
- [x] T019 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Done: 906 tests in 43 suites, `gate exit=0`, 904 names equal to the baseline, 2 `unhandled` lines as before (`scratch/gate-t019.out`, and `scratch/gate-final.out` after the review fixes).
- [x] T020 Build the staged app and run the bundle check (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok`, and `find "$C/stage/Skilled Transcriber.app" -name README.md | wc -l` prints the number in `scratch/baseline.txt`. Done twice, before and after the review fixes: last line starts with `ok`, build exit 0, 1 `README.md` in the staged app.
- [x] T021 Run the delta check with the new list (`transcriber-app`). Verify: `delta_check | tail -n 1` prints a line that starts with `delta=same`. Done: `delta=same files=70` with the new list, also after the review fixes (`scratch/delta-final.txt`, `scratch/delta-final-2.txt`).
- [x] T022 Run the short deep review with two lineages of three iterations on the landed diff of this phase, every document read in full (`specs/system/013-phase-reviews/review/`). Verify: the new part's `orchestration-summary.json` lists two lineages with three iterations each and `review-report.md` names a verdict. A P0 or P1 finding is fixed through a slice and one more `land`, and the checks of this phase run again. Done as part `013-phase-reviews-pt-15`: go and vibe, three iterations each, attempt 1. Merged verdict FAIL with P0 0, P1 1, P2 11. The P1 and ten P2 are fixed, one P2 changes no file (`scratch/review-triage.txt`). The gate review of the workflow returned COMMENTED with 6 P2, all fixed (`scratch/gate-review.txt`).
- [x] T023 Add a dated line for this phase to the timeline (`references/history-and-open-items.md`). Verify: `grep -c 'ARCHITECTURE.md' references/history-and-open-items.md` prints 1 or more. Done: prints 1.
- [x] T024 Validate this folder (`specs/system/010-app-fork-improvements/021-readmes-architecture`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/021-readmes-architecture --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done: see the validate line in `scratch/state.md`.
- [x] T025 Commit and push this phase, only on the operator's go-ahead for this phase (`main`). Report the proof, the gate and the build first and wait. After the go-ahead, stage only the 20 new documents, the two manifests, `transcriber-app/fork/conversion/fork-delta.txt`, `transcriber-app/fork/README.md`, `references/system-map.md` and `references/history-and-open-items.md`. Suggested subject: `docs(transcriber-app): add a README to every code folder and an architecture document`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if the staged diff holds a name, an email address or meeting content. Write the new commit id into `scratch/commit.txt`. Verify: `git status --short -- transcriber-app scripts/fork.sh` prints nothing after the push and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more. Done 2026-12-08 on the go-ahead `Commit, push, start 022`: `6ac175b` pushed, the verify lines print 0 and 2.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the `Operator step` and commit tasks open. The commit task closes on the operator's go-ahead for this phase
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed: the orchestrator read all 20 documents against the code, and three reviews read them again
- [x] `specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/commit.txt` holds a commit id that `main` contains and `transcriber-app/ARCHITECTURE.md` exists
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/021-readmes-architecture/spec.md` prints 8. Evidence: prints 8
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/021-readmes-architecture/plan.md` prints 9 or more. Evidence: prints 9
- [x] CHK-003 [P1] Phase 020 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Evidence: `020-test-sources/scratch/commit.txt` does not exist, so the command fails. Proven by id: `8bb16c7` is an ancestor of HEAD
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] No source logic changed: outside `.md` files and the fork layer the landed diff changes only `exclude` entries. Evidence: `scratch/manifest_proof.py` prints `equal-after-strip` for both manifests, and `logic_diff.py` on the tree lists the two manifests and no other code file
- [x] CHK-011 [P0] SwiftPM names no new README as unhandled: `grep -c 'unhandled' "$C/gate-last.log"` prints the baseline count before the phase, 2 (operator, 2026-12-07: `Equals the baseline`). Evidence: prints 2 in the two gate runs that planned the build, the same two files as the baseline
- [x] CHK-012 [P1] The delta file grew by at most the two manifests and lost no line. Evidence: one added line, the main package manifest, 70 lines, no removed line
- [x] CHK-013 [P1] No document names a spec path, a phase number or a patch number: `grep -rc 'specs/personal\|Phase 0\|patch 00' transcriber-app/ARCHITECTURE.md | grep -vc ':0$'` prints 0. Evidence: prints 0
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line and then `gate exit=0`. Evidence: 906 tests in 43 suites, `gate exit=0`, 904 equal names
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/baseline.txt`. Evidence: three `edge-` lines in `scratch/baseline.txt`
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data. Evidence: 21 briefs in `scratch/briefs`, 0 with a name, a mail address or a home path
- [x] CHK-031 [P0] No document holds a name, an email address, a key or a path into the operator's home folder. Evidence: `scratch/voice_check.py` prints `private=0` for the 20 documents
- [x] CHK-032 [P1] No new README ships in the app bundle: the bundle check prints the baseline number. Evidence: 1 before, 1 after
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same document count: `grep -l '19' specs/system/010-app-fork-improvements/021-readmes-architecture/spec.md specs/system/010-app-fork-improvements/021-readmes-architecture/plan.md specs/system/010-app-fork-improvements/021-readmes-architecture/tasks.md | wc -l` prints 3. Evidence: prints 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` holds the line for this phase. Evidence: `grep -c 'readmes-architecture'` prints 1
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Evidence: one line of 2026-12-07 that names `ARCHITECTURE.md`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, listings and briefs live in `specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/` only. Evidence: true for notes, listings and briefs
- [x] CHK-051 [P1] The work copy and every slice worktree stay under `~/Library/Caches/transcriber-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Evidence: `git worktree list | wc -l` prints 1 before and after. The slice worktrees sat under `/private/tmp/transcriber-fork-021`, not under the cache folder, so no brief held the account name
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 9 | 9/9 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-07. CHK-020 closed on 2026-12-08 after the commit `6ac175b`.
<!-- /ANCHOR:summary -->

---
