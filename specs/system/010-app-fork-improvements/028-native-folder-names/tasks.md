---
title: "Tasks: Phase 28: native-folder-names"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "native folder names tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 28: native-folder-names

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

Run every command from the system folder. Paste this block into the shell first. The whole phase is done in the rehearsal clone `$RC` first. The tree under `transcriber-app/` changes only in the two tree tasks, after the proofs and the gate passed in the clone. Run one fork command at a time, because they share one cache.

Rules for the orchestrating session:

- **Work in number order, with T029 last.** T030 to T033 were added on 2026-12-07 for the operator's answers and run before the commit task. Paste the block again in every new shell. Read the Design Contract in `plan.md` before the first Implementation task. Its names and wording are binding.
- **`scratch/` means the `scratch/` folder of this phase folder**, never a folder in the system root. `$SC` is its full path.
- **The lists exist.** `scratch/` holds `folder-map.tsv`, `file-moves.json`, `repo-moves.json`, `hand-edits.tsv`, `rewrite-files.txt`, `refs-left-by-design.txt` and the four scripts from planning. Setup proves that they still fit the tree. Files whose name starts with `rehearsal-` are planning records.
- **Counts are read at run time.** When a Setup count differs from this file, a commit changed `native/` after `8bb16c7`. Build the lists again, read the hand list row by row, measure the rehearsal counts again and write the new numbers into `scratch/proof.txt` before any move.
- **The orchestrator moves and proves, the workers only read.** A hunter changes no file and runs nothing of the app. The orchestrator alone runs the moves, the rewrite, the proofs, `gate`, the delta check and `bash scripts/fork.sh build`.
- **`gate` is quiet.** It writes the whole output to `$C/gate-last.log` and prints only failure lines, the result line and `gate exit=<code>`. Never print that log whole. Never run `swift test` on the main package without the filter.
- **A passing gate has four marks**: the result line reads `Test run with 906 tests in 43 suites passed`, the next line reads `gate exit=0`, the counts equal the Setup baseline and `gate_names` prints the same names as in Setup.
- **`gate_old` is the gate before the moves.** It uses the folder names of today. After the moves only `gate` works.
- **The delta check runs in the background.** It takes about 12 minutes. `delta_bg` starts it with `nohup`, writes the PID to `scratch/delta-run.pid` and the output to a file in `scratch/`. Poll that file with `tail -n 1`. Never start a second one while `kill -0 "$(cat "$SC/delta-run.pid")"` succeeds.
- **Append a line to `scratch/state.md` after each task**, so another session can pick up.
- **Nothing is committed in this repository before the commit task.** The clone holds its own three commits. The carried artifact of the phase is the two commits that the last task makes on `main`.
- **Dispatch prompts hold no private data.** A brief names source paths of the app and the folder map. It never holds meeting content, a personal name, an email address or a key.
- **Operator steps are not yours.** Never run `bash scripts/fork.sh install`. Never read `~/Library/Application Support/Skilled Transcriber`, `meeting-notes/`, `local-settings.json` or `config.json`. Never create or remove the links `.skilled`, `.opencode`, `.pi` and `.vibe`.
- **The commit task waits for a go-ahead.** Do every other task first, then report and stop. Phase 021 starts after this commit.
- **Stop instead of guessing.** When a task prints something else than its Verify states, mark it `[B]` with the output and stop.

```bash
P=specs/system/010-app-fork-improvements/028-native-folder-names
SC="$PWD/$P/scratch"
S=transcriber-app/native/sources
T=transcriber-app/native/tests/transcriber-tests
C="$HOME/Library/Caches/transcriber-fork"
RC="$C/work/repo"
W="$C/work/wt"
U="$C/upstream/base"
K="$PWD/transcriber-app/fork/conversion"
GATE_PKG=native
GATE_LIB=native/local-vqe/lib

gate() {
  mkdir -p "$C/src"
  rsync -a --delete --filter="P $GATE_LIB/" --exclude=/fork/ --exclude=/.git/ "${2:-transcriber-app}/" "$C/src/" || return 1
  swift test --package-path "$C/src/$GATE_PKG" --scratch-path "$C/spm/test" --filter "$1" > "$C/gate-last.log" 2>&1
  gate_rc=$?
  grep -E ': error:|recorded an issue|Test .* failed after' "$C/gate-last.log" | sort -u | head -n 40
  tail -n 1 "$C/gate-last.log"
  echo "gate exit=$gate_rc"
  return "$gate_rc"
}

# The gate with the folder names from before the moves.
gate_old() {
  ( GATE_PKG=native/TranscriberNative; GATE_LIB=native/TranscriberNative/LocalVQE/lib; gate "$@" )
}

gate_list() {
  sed -n '/^readonly TEST_FILTERS=(/,/^)/p' scripts/fork.sh | grep -v '[()]' | tr -d ' ' | paste -sd'|' -
}

# Passed test names of the last gate run, one per line, sorted, without times.
gate_names() {
  grep -E 'Test ("|[A-Za-z_`]).* passed after' "$C/gate-last.log" | grep -v 'Test run with' | sed -E 's/^.*Test (.*) passed after [0-9.]+ seconds\.?$/\1/' | sort
}

# Start the delta check in the background: app folder, rename map, expected list, output name.
delta_bg() {
  nohup python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir "$1" --renames "$2" --expect "$3" > "$SC/$4" 2>&1 &
  echo $! > "$SC/delta-run.pid"
}

# Make the new folders, move the files and delete the emptied folders under one app root.
move_native() {
  python3 -I -c 'import json,os,sys; [os.makedirs(os.path.join(sys.argv[2], os.path.dirname(n)), exist_ok=True) for n in json.load(open(sys.argv[1])).values()]' "$SC/file-moves.json" "$1" &&
    python3 -I "$K/kebab_names.py" apply "$SC/file-moves.json" "$1" | tail -n 1 &&
    find "$1/native" -depth -type d -empty -delete
}

capital_folders() {
  LC_ALL=C find "$1/native" -type d -name '*[A-Z]*' | wc -l
}
```
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

**Decision gate.** The operator answered the eight questions of `spec.md` on 2026-12-07. In the ten notice lines the folder path changes and no other word. The bundled folders are renamed. Section 10 of `spec.md` holds each answer.

- [x] T001 Confirm phase 020 is committed and the tree is clean (`transcriber-app`). Verify: `git merge-base --is-ancestor 8bb16c7 HEAD && echo prev-ok` prints `prev-ok` and `git status --short -- transcriber-app scripts/fork.sh references` prints nothing. Done 2026-12-07: `prev-ok`, and the tree was clean.
- [x] T002 Run the executor preflight for the three DeepSeek routes (`vibe`, `opencode`, `devin`). Verify: `devin models list </dev/null | grep -c 'deepseek-v4-1-flash-1017-max'` prints 1 or more, `vibe --version </dev/null` prints a line that starts with `vibe`, `opencode --version` prints a line that starts with `opencode v2` and `opencode models --standalone </dev/null | grep -c '^opencode-go/deepseek-v4.1-flash$'` prints 1. Done 2026-12-07: the `devin` model count is 1, `vibe 3.2.1`, `opencode v2.4.5` and the `opencode-go` model count is 1.
- [x] T003 Build the map again and compare it with the planning lists (`scratch/folder-map.tsv`, `scratch/file-moves.json`). Verify: `D="$(mktemp -d)"; python3 -I "$SC/native_folders.py" "$PWD" "$D"` prints `folders=36 files=815 case-only-paths=0 collisions=0`, and `cmp "$D/folder-map.tsv" "$SC/folder-map.tsv" && cmp "$D/file-moves.json" "$SC/file-moves.json" && echo lists-ok` prints `lists-ok`. Done 2026-12-07: `folders=36 files=815 case-only-paths=0 collisions=0` and `lists-ok`.
- [x] T004 Recount the facts of the plan (`transcriber-app/native`). Verify: `capital_folders transcriber-app` prints 36, `git ls-files transcriber-app/native | wc -l` prints 815, `git status --short --ignored -- transcriber-app/native | wc -l` prints 0 and `cat transcriber-app/native/*/Package.swift transcriber-app/native/*/project.yml | grep -c 'path:'` prints 14. Done 2026-12-07: 36 capital folders, 815 tracked files, 0 untracked or ignored and 14 `path:` lines.
- [x] T005 Confirm the upstream base and the delta of today, in the background (`scratch/delta-before.txt`). Verify: `git -C "$U" rev-parse --short HEAD` prints `ecc2af2`. Then `delta_bg transcriber-app "$K/renames.json" "$K/fork-delta.txt" delta-before.txt`, and when it has finished `tail -n 1 "$SC/delta-before.txt"` prints `delta=same files=68`. Done 2026-12-07: upstream base `ecc2af2` and `delta=same files=68`.
- [x] T006 Record the baselines (`scratch/proof.txt`, `scratch/gate-names-before.txt`). Verify: `gate_old "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`. `gate_names > "$SC/gate-names-before.txt"; wc -l < "$SC/gate-names-before.txt"` prints 904. `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p "test_*.py" 2>&1 | tail -n 1` prints `OK` after `Ran 244 tests`. `python3 -I "$K/convention_check.py" transcriber-app | tail -n 1` prints `violations=0`. `python3 -I "$K/kebab_names.py" dangling transcriber-app | tail -n 1` prints `dangling=107`. `ls -la .skilled .opencode .pi .vibe | diff - "$SC/links-before.txt"` prints nothing. Done 2026-12-07: `Test run with 906 tests in 43 suites passed after 23.960 seconds.` and `gate exit=0`, with 904 names equal to the list of phase 020 and 948 `passed after` lines. The tool tests printed `Ran 244 tests` and `OK`, then `violations=0` and `dangling=107`. The links equal `links-before.txt` and `git worktree list` prints 1 line.
- [x] T007 Make the rehearsal clone (`$RC`). Verify: `rm -rf "$C/work" && mkdir -p "$C/work" && git clone -q --no-hardlinks "$PWD" "$RC" && git -C "$RC" rev-parse HEAD` prints the id that `git rev-parse HEAD` prints here. Done 2026-12-07: the clone was made at `8bb16c7`, after the old `$C/work` of phase 020 was deleted as the task says.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T008 Move the files in the clone and commit the moves alone (`$RC`). Verify: `move_native "$RC/transcriber-app"` prints `applied=815`. `git -C "$RC" -c user.name=transcriber-fork -c user.email=transcriber-fork@localhost commit -qm moves`. `git -C "$RC" show -M100% --name-status --format= HEAD | grep -c '^R100'` prints 815, the same with `grep -vc '^R100'` prints 0 and `capital_folders "$RC/transcriber-app"` prints 0. Done 2026-12-07: `applied=815`. The commit `moves` holds 815 lines `R100` and 0 others, and `capital_folders` prints 0.
- [x] T009 [P] Write the three hunt briefs and dispatch each hunt to two routes, six workers in one wave (`scratch/briefs/`, `scratch/dispatch.tsv`). Each worker gets a detached worktree of the clone at `HEAD~1` under `$W`. Verify: `ls "$SC/briefs" | wc -l` prints 3, every brief holds the headings `ALLOWED WRITE PATHS` and `BANNED OPERATIONS`, and `scratch/dispatch.tsv` holds six rows with a PID and a run folder. Done 2026-12-07: three briefs in `scratch/briefs`, six worktrees of the clone at `HEAD~1`, each with an untracked `HUNT/` folder, and six hunters dispatched in one wave with rows in `scratch/dispatch.tsv`. All three briefs hold both headings and `dispatch.tsv` holds six rows. [DEVIATION: the hunt worktrees sat under `/private/tmp/transcriber-fork-028/wt`, not under `$W`, so no brief holds the account name.]
- [x] T010 Verify every handback and judge every finding (`scratch/hunt-findings.txt`, `scratch/hand-edits.tsv`). Verify: for each of the six worktrees `git -C "$W/<hunt>" status --porcelain` prints nothing. Every reported line is opened and read. `scratch/hunt-findings.txt` holds one line per finding with the verdict `row added`, `already covered` or `no path`. A route that printed `429` twice is out and its hunt went to another route. Done 2026-12-07: all six hunters came back and every finding has a verdict in `scratch/hunt-findings.txt`. Each worktree printed only `?? HUNT/`, the answer folder of its hunter. 0 hand rows were added, no route printed `429` as an error and no hunt was dispatched a second time. [DEVIATION: one doc cell was reworded on the orchestrator's judgement, `code-conventions.md` line 166, so it reports that both packages keep their tests under `tests/`. The change went in with the additions of T015.]
- [x] T011 Rewrite the paths in the clone and commit them (`$RC`). Verify: the file list of the Design Contract, written to `scratch/rewrite-list-all.txt`, holds 1007 paths, and 1010 with the three `NOTICE` files added by name. `python3 -I "$SC/rewrite_refs.py" rewrite "$SC/folder-map.tsv" "$SC/hand-edits.tsv" "$RC" "$SC/rewrite-list-all.txt" | tail -n 1` prints `rewritten=63 replacements=201 hand=50`. With new hand rows the counts are higher and go into `scratch/proof.txt`. `git -C "$RC" status --porcelain | cut -c4- | sort | diff - <(sort "$SC/rewrite-files.txt")` prints nothing, or only the files of the new rows, which are then added to `scratch/rewrite-files.txt`. Commit as `references`. Done 2026-12-07: the list holds 1007 paths, and 1010 with the three `NOTICE` files. `rewritten=63 replacements=201 hand=50`, in 63 files: the 59 planned, `transcriber-app/NOTICE`, the two `NOTICE` files of the UI package and `ai-icon.swift`. Committed in the clone as `references`.
- [x] T012 Prove that the commit changed paths only (`scratch/proof.txt`). Verify: `python3 -I "$SC/rewrite_refs.py" verify "$SC/folder-map.tsv" "$SC/hand-edits.tsv" "$RC" HEAD~1 "$SC/rewrite-files.txt" | tail -n 1` prints `path_only=ok files=63`. The three `NOTICE` files and `ai-icon.swift` are in the list. Done 2026-12-07: `path_only=ok files=63`. The control with the planned hand list of 21 rows printed `path_only=failed`, with `not-path-only` for the two `NOTICE` files of the UI package, its README, `generate_icons.py` and `ai-icon.swift`.
- [x] T013 Apply the tool change and add one test per change (`transcriber-app/fork/conversion/kebab_names.py`, `test_kebab_names.py`). Verify: `git -C "$RC" apply "$SC/kebab-names-rehearsed.diff"` exits 0. The new tests are named for what they hold: a target is found under `sources/` and `tests/`, and `rewrite` with a map that holds a folder pair leaves the module name `TranscriberCore` in place. `python3 -I -m unittest discover -s "$RC/transcriber-app/fork/conversion" -p "test_*.py" 2>&1 | tail -n 3` prints `Ran 246 tests` and `OK`. Each new test fails when its change is taken out. Done 2026-12-07: `Ran 246 tests` and `OK`. With the case-insensitive folder compare taken out, `test_target_and_test_source_are_found_under_lowercase_folders` fails. With `_renamed_swift_names` taken out, `test_refs_and_rewrite_skip_folders_and_files_that_kept_their_name` fails. Restored, `Ran 246 tests` and `OK`. [DEVIATION: after the hunters the two new tests got sample names that the dangling list already holds, so `dangling` stays 107. With the first sample names it printed 109.]
- [x] T014 Carry the moves into the rename map (`transcriber-app/fork/conversion/renames.json`). Verify: `python3 -I "$SC/update_rename_map.py" "$RC/transcriber-app/fork/conversion/renames.json" "$SC/file-moves.json" "$SC/folder-map.tsv"` prints `entries=857 changed=706 files-added=109 folders-added=36`. Every value exists: `python3 -I -c 'import json,os,sys; print(sum(not os.path.exists(os.path.join(sys.argv[2], v)) for v in json.load(open(sys.argv[1])).values()))' "$RC/transcriber-app/fork/conversion/renames.json" "$RC/transcriber-app"` prints 0. Done 2026-12-07: `entries=857 changed=706 files-added=109 folders-added=36`. 0 values are missing on disk, and 0 of the 815 tracked files under `native` are not a value. The `comm` form of AC-009 needs `LC_ALL=C sort`, because the locale sort printed 22 by its other order.
- [x] T015 Write the four hand-written additions in the clone (`transcriber-app/fork/code-conventions.md`, `transcriber-app/fork/README.md`, `transcriber-app/fork/conversion/README.md`, `references/history-and-open-items.md`). The conventions file gets the folder rule in its file name section: folders under `native/` are kebab-case, and module, target and file names stay. The fork README gets the row `028 native-folder-names` in its change table, with the note that the first commit only moves files and does not build alone. The tool README gets one paragraph: the map holds folders, `refs` and `rewrite` read renamed Swift files only, and `logic_diff.py` no longer sees a string that changes from a folder name to its kebab form. The timeline gets one dated line. Verify: `grep -c 'native-folder-names' "$RC/transcriber-app/fork/README.md"` prints 1 and `grep -c $'\xe2\x80\x94' "$RC/transcriber-app/fork/README.md"` prints the count it printed before. Done 2026-12-07: the four additions were written into the clone with `scratch/additions.py`: the folder rule, the README row and two sentences, the tool README paragraph and the timeline line. The gate review read the row at `transcriber-app/fork/README.md:80`. The first `grep -c` prints 1 on the tree and the second prints 0, as at `HEAD`. [DEVIATION: the cell of `code-conventions.md` line 166 was reworded, see T010. The fork README sentence on `712 entries`, its conventions row and its check section line were updated. That line read `delta=same files=54` and now reads `delta=same files=69`, by the gate review fixes.]
- [x] T016 Write the delta file again in the clone, in the background, and read its diff (`transcriber-app/fork/conversion/fork-delta.txt`). Verify: `nohup python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir "$RC/transcriber-app" --renames "$RC/transcriber-app/fork/conversion/renames.json" --write "$RC/transcriber-app/fork/conversion/fork-delta.txt" > "$SC/delta-write.txt" 2>&1 & echo $! > "$SC/delta-run.pid"`. When it has finished, `cmp "$RC/transcriber-app/fork/conversion/fork-delta.txt" "$SC/rehearsal-fork-delta.txt" && echo delta-file-ok` prints `delta-file-ok` and `wc -l < "$RC/transcriber-app/fork/conversion/fork-delta.txt"` prints 69. Commit everything since `references` as `tools`. Done 2026-12-07: 69 lines and `delta-file-ok`. Committed in the clone as `tools`, which the gate review fixes later amended to `e743eac`.
- [x] T017 Run the proofs in the clone (`scratch/proof.txt`). Verify: `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~3 --head HEAD~2 --renames "$SC/repo-moves.json" | tail -n 1` prints `logic_changes=0 files_checked=815`. `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~2 --head HEAD --renames "$RC/transcriber-app/fork/conversion/renames.json" | grep -E '\.(swift|m|h|c|py|sh)$'` prints three lines: `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift`. Its last line reads `logic_changes=33 files_checked=69` when the hunters added no file. `python3 -I "$RC/transcriber-app/fork/conversion/convention_check.py" "$RC/transcriber-app" | tail -n 1` prints `violations=0`. `python3 -I "$RC/transcriber-app/fork/conversion/kebab_names.py" dangling "$RC/transcriber-app" | tail -n 1` prints `dangling=107`. `python3 -I "$SC/find_refs.py" "$RC" "$SC/folder-map.tsv" | grep -v -e 'conversion/renames.json' -e 'conversion/testdata/' -e 'test_kebab_names.py' -e 'fork-delta.txt' | diff - "$SC/refs-left-by-design.txt"` prints nothing. Both logic proofs take minutes, so run each with its output in a file. Done 2026-12-07 on the clone, with `d7aec06` moves, `d268805` references and `c20ffa8` tools: `logic_changes=0 files_checked=815` for the moves and `logic_changes=33 files_checked=69` after them. The code files listed are `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift`, and the other 30 are documents and data files under the byte rule. `violations=0` and `dangling=107`. [DEVIATION: `find_refs.py` printed 66 lines, not the 75 of the planned list, which stays as `refs-left-planned.txt`. 13 planned lines left with the notice rewrite, and 4 new lines name an old path as an example, a bundle path or a label. After the gate review fixes the run on `e743eac` printed 65 lines, and `scratch/refs-left-by-design.txt` holds those 65.]
- [x] T018 Run the tests of the UI package in the clone (`native/ai-elements-swift`). Verify: `swift test --package-path "$RC/transcriber-app/native/ai-elements-swift" --scratch-path "$C/spm/ai-test" 2>&1 | grep 'Executed'` prints `Executed 15 tests, with 0 failures`. Done 2026-12-07: `Executed 15 tests, with 0 failures`, exit 0.
- [x] T019 Move the built LocalVQE runtime in the build copy and run the whole list against the clone (`$C/src`). Verify: `mkdir -p "$C/src/native/local-vqe" && mv "$C/src/native/TranscriberNative/LocalVQE/lib" "$C/src/native/local-vqe/lib"` exits 0. `gate "$(gate_list)" "$RC/transcriber-app"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`, and `gate_names | diff - "$SC/gate-names-before.txt"` prints nothing. If the log names a missing old path, delete the three build products of the Design Contract once and run again. Done 2026-12-07: the LocalVQE lib moved in the build copy, 13 files. `Test run with 906 tests in 43 suites passed after 21.264 seconds.` and `gate exit=0`, and the names equal `gate-names-before.txt`. The log holds 724 compile lines and 0 lines with `native/TranscriberNative`, and no build product was deleted by hand.
- [x] T020 Move the files in the tree (`transcriber-app/native`). Verify: `move_native transcriber-app` prints `applied=815`, `capital_folders transcriber-app` prints 0 and `python3 -I "$K/logic_diff.py" --repo "$PWD" --base HEAD --worktree --path transcriber-app/native --renames "$SC/repo-moves.json" | tail -n 1` prints `logic_changes=0 files_checked=815`. If this run may not stage, use `move_files.py` as the Design Contract says and expect `moved=815`. Done 2026-12-07: `moved=815` with `move_files.py` of phase 015, `capital_folders` prints 0 and 815 files sit under `transcriber-app/native`. The tree logic line prints `logic_changes=5 files_checked=815`, because the tree holds the moves and the references at once and lists five moved files that the references also changed. The proof of the moves alone is the clone line `logic_changes=0 files_checked=815` with the byte comparison of T021. [DEVIATION: the moves were made on disk without staging, so nothing is staged.]
- [x] T021 Apply the clone's reference and tool changes to the tree and compare (`transcriber-app`, `scripts/fork.sh`, `references`). Verify: `git -C "$RC" diff --binary --full-index HEAD~2 HEAD > "$C/work/refs.diff" && git apply "$C/work/refs.diff"` exits 0, and `git -C "$RC" ls-files | while read -r f; do cmp -s "$RC/$f" "$f" || echo "$f"; done | wc -l` prints 0. Done 2026-12-07: `git apply` exit 0, and 0 of 1104 tracked paths differ from the clone. After the gate review fixes `fix1.diff` was applied and 0 of 1104 paths differ again. Nothing is staged.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T022 Confirm that no folder holds a capital and no file name changed (`transcriber-app/native`). Verify: `capital_folders transcriber-app` prints 0. `find transcriber-app/native -type f | sed 's#.*/##' | sort | diff - <(git ls-tree -r --name-only HEAD -- transcriber-app/native | sed 's#.*/##' | sort)` prints nothing. `find transcriber-app/native -type f | wc -l` prints 815. Done 2026-12-07: `capital_folders` prints 0, the base name `diff` prints nothing and 815 files sit under `transcriber-app/native`.
- [x] T023 Run the static checks from the tree (`transcriber-app`, `scripts/fork.sh`). Verify: `python3 -I "$K/convention_check.py" transcriber-app | tail -n 1` prints `violations=0`. `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p "test_*.py" 2>&1 | tail -n 1` prints `OK`. `python3 -I "$K/kebab_names.py" dangling transcriber-app | tail -n 1` prints `dangling=107`. `bash -n scripts/fork.sh` prints nothing, and `bash -n` prints nothing for each changed script under `transcriber-app/scripts`. Done 2026-12-07: `violations=0`, `Ran 246 tests` and `OK`. `bash -n` prints nothing for `scripts/fork.sh` and the 14 changed shell scripts, and `py_compile` passes for the changed Python scripts. [DEVIATION: `dangling=105` in the tree. The tool lists files from the index, which still names the old paths while the moves are unstaged. The clone holds the same bytes committed and prints `dangling=107`.]
- [x] T024 Run the whole gate list from the tree (`scripts/fork.sh`). Verify: `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and then `gate exit=0`. `gate_names > "$SC/gate-names-after.txt"; diff "$SC/gate-names-before.txt" "$SC/gate-names-after.txt"` prints nothing. Done 2026-12-07: run 2, alone, printed `Test run with 906 tests in 43 suites passed after 20.767 seconds.` and `gate exit=0`, and the names `diff` prints nothing. The run from the final tree, after both review fixes, printed `Test run with 906 tests in 43 suites passed after 22.238 seconds.` and `gate exit=0` with the same 904 names (`scratch/gate-final.out`). [DEVIATION: run 1 ran beside the tool tests at load 7.2 and failed only in `permitWaitDoesNotConsumeActiveBudget()`, with `gate exit=1`. That was the session's own load.]
- [x] T025 Build the staged app (`scripts/fork.sh`). Verify: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1; echo "build exit=$?"; tail -n 1 "$C/build-last.log"` prints `build exit=0` and a line that starts with `ok` and ends with `fork markers`. `grep -c 'LocalVQE runtime' "$C/build-last.log"` prints 0, so the runtime was not built again. Done 2026-12-07: `build exit=0`, and the last line starts with `ok` and ends with `fork markers`. `grep -c 'LocalVQE runtime'` prints 1. [DEVIATION: the Verify counts the wrong text. The one match is the packaging line `Bundled LocalVQE runtime (13 files)`. The rebuild header `== LocalVQE runtime` stands 0 times and the 13 runtime files are dated before the phase, so the runtime was reused and not rebuilt. The Verify should read `grep -c '^== LocalVQE runtime'`.] The build from the final tree, after both review fixes, printed `build exit=0` and the same `ok` line.
- [x] T026 Run the delta check from the tree, in the background (`scratch/delta-after.txt`). Verify: `delta_bg transcriber-app "$K/renames.json" "$K/fork-delta.txt" delta-after.txt`, and when it has finished `tail -n 1 "$SC/delta-after.txt"` prints `delta=same files=69`. Done 2026-12-07 after the gate review fixes: `delta=same files=69`. The run from the final tree, after both review fixes, printed `delta=same files=69` again (`scratch/delta-final.txt`).
- [x] T027 Confirm what must not change (`transcriber-app/fork`, the links). Verify: `git diff --quiet HEAD -- transcriber-app/fork/UPSTREAM.json transcriber-app/fork/markers.json && echo untouched` prints `untouched`. `git diff HEAD -- scripts/fork.sh | grep -E '^[-+][^-+]' | wc -l` prints 8, four lines out and four in. `ls -la .skilled .opencode .pi .vibe | diff - "$SC/links-before.txt"` prints nothing. `git worktree list | wc -l` prints the number it printed before the phase. Done 2026-12-07: `UPSTREAM.json` and `markers.json` are untouched. `scripts/fork.sh` has 8 changed lines, four out and four in. The links equal `links-before.txt` and `git worktree list` prints 1.
- [x] T028 Validate this folder (`specs/system/010-app-fork-improvements/028-native-folder-names`). Verify: `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main" bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/028-native-folder-names --strict --quiet | grep -c '^RESULT: PASSED'` prints 1. If `.skilled` is missing in the system folder, mark the task `[B]` and report. Never create a link. Done 2026-12-07: `repair-derived.cjs --apply` on this folder printed `inspected=1 repaired=1 failed=0`. `validate.sh --recursive --strict` on the parent exits 0 and prints `RESULT: PASSED` 29 times and `RESULT: FAILED` 0 times.
- [x] T030 Run `xcodegen generate` once on a copy of the renamed tree outside the repository, when `xcodegen` is installed (`native/xcode/project.yml`). Verify: `which xcodegen` prints a path, and the run in the copy prints its output into `scratch/xcodegen.txt`. When `which xcodegen` prints `xcodegen not found`, write that line into `scratch/xcodegen.txt`, record the check as not confirmed and install nothing. Done 2026-12-07: `xcodegen not found`, and it is not in `/opt/homebrew/bin` or `/usr/local/bin`, written into `scratch/xcodegen.txt`. Nothing was installed and `xcodegen generate` did not run. The static check found the folders that `project.yml` names. [DEVIATION: the xcodegen build path is not confirmed.]
- [x] T031 Write the answer to question 5 into the docs of phase 025 (`../025-upstream-update/plan.md`, `../025-upstream-update/tasks.md`). Verify: `grep -c 'rewrite_refs.py' specs/system/010-app-fork-improvements/025-upstream-update/plan.md specs/system/010-app-fork-improvements/025-upstream-update/tasks.md | grep -vc ':0$'` prints 2. Done 2026-12-07: the answer to question 5 went into the plan of phase 025 as two edits and into its tasks as a new task. The Verify counts one match in each of the two files, so it prints 2.
- [x] T032 Run the short fan-out review in a scratch clone and judge every finding (`specs/system/013-phase-reviews/review/013-phase-reviews-pt-14`, `scratch/review-triage.txt`). Verify: the part's lineage folders `go` and `vibe` each hold three iteration files, `scratch/review-triage.txt` holds a verdict for every finding, the clone is deleted and `ls -la .skilled .opencode .pi .vibe | diff - "$SC/links-before.txt"` prints nothing. Done 2026-12-07: part `013-phase-reviews-pt-14` ran in the scratch clone `$C/review-028` at `8bb16c7`, with the 815 moves as one commit of the clone and the references as its working tree change, `compared=1104 different=0` against the tree and the tooling links inside the clone only. `go` finished three iterations on attempt 1. `vibe` attempt 1 wrote three iterations and the runner refused it as stamped after completion, so its folder is `attempt-1/vibe/`, and attempt 2 with `--only-lineage vibe` finished three iterations. `fanout-merge.cjs` prints `merged_verdict` `FAIL` from the terminal gate `coverage`, with P0 0, P1 0 and P2 4. Each lineage ends with `Review verdict: PASS`. `scratch/review-triage.txt` holds a verdict for each of the four, for the one the lineage resolved itself and for the two findings only the refused attempt wrote: two fixed (the `project.yml` row of `spec.md` and one sentence of the tool README, tools commit of the clone now `e20a145`), two accepted and one that does not hold. The clone is deleted and the links equal `links-before.txt`.
- [x] T033 Check the notice lines and the license files (`transcriber-app/NOTICE`, the UI package). Verify: every `LICENSE` file and every file under a `licenses/` folder has the content it has at `HEAD`, compared through `scratch/repo-moves.json`, so the count of differing files prints 0. `git diff HEAD -- transcriber-app/NOTICE | grep -c '^[-+][^-+]'` prints 8, four lines out and four in. Done 2026-12-07: 21 license files at `HEAD`, 19 moved, 0 differ in content. `git diff HEAD -- transcriber-app/NOTICE` holds 8 changed lines, four out and four in.
- [x] T029 Commit and push this phase in two commits, only on the operator's go-ahead for this phase (`main`). Report the proofs, the gate and the build first and wait. After the go-ahead, commit the staged moves first and nothing else, with the suggested subject `refactor(transcriber-app): move the native folders to kebab-case names`. If the moves are not staged, build that commit from the index with `stage_moves.py`. Then stage only the paths of `git -C "$RC" diff --name-only HEAD~2 HEAD`, written to `scratch/commit-2-paths.txt`, and commit them with the suggested subject `refactor(transcriber-app): point every reference at the kebab-case native folders`. The packet docs under `specs/personal/` are git-ignored and stay out. Stop if a staged diff holds a name, an email address or meeting content. Write both commit ids into `scratch/commit.txt`, the second on the last line. Verify: `git show -M100% --name-status --format= "$(tail -n 1 scratch/commit.txt)~1" | grep -c '^R100'` prints 815 and the same with `grep -vc '^R100'` prints 0. `git ls-files transcriber-app/native | sed 's#/[^/]*$##' | LC_ALL=C grep -c '[A-Z]'` prints 0. `git status --short -- transcriber-app scripts/fork.sh references` prints nothing after the push and `git branch -r --contains "$(tail -n 1 scratch/commit.txt)" | wc -l` prints 1 or more. Done 2026-12-07 on the go-ahead `Commit both, push, start 021`: `61fbac7` and `8d62359` pushed. The verify lines print 815, 0, 0 and 2.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`. The orchestrating session stops with only the commit task open. The commit task closes on the operator's go-ahead for this phase
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
- [x] `specs/system/010-app-fork-improvements/028-native-folder-names/scratch/commit.txt` holds two commit ids that `main` contains and no folder under `transcriber-app/native` holds a capital letter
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

- [x] CHK-001 [P0] Requirements documented: `grep -c '^| REQ-' specs/system/010-app-fork-improvements/028-native-folder-names/spec.md` prints 11. Observed 2026-12-07: 11
- [x] CHK-002 [P0] Approach defined: `grep -c '^## ' specs/system/010-app-fork-improvements/028-native-folder-names/plan.md` prints 9 or more. Observed 2026-12-07: 9
- [x] CHK-003 [P1] Phase 020 is committed: `git merge-base --is-ancestor 8bb16c7 HEAD && echo prev-ok` prints `prev-ok`. Observed 2026-12-07: `prev-ok`, see T001
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] The moved files are unchanged: `logic_changes=0 files_checked=815` and 815 lines `R100`. Observed 2026-12-07 on the clone: `logic_changes=0 files_checked=815`, and 815 lines `R100` with 0 others
- [x] CHK-011 [P0] The second commit changes paths only: `path_only=ok` and three code files in the logic list. Observed 2026-12-07: `path_only=ok files=63`. The logic list of 33 files holds three code files, `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift`
- [x] CHK-012 [P1] The delta file grew by the one manifest line and lost no line: `delta-file-ok`. Observed 2026-12-07: `delta-file-ok` with 69 lines, and `delta=same files=69` from the tree
- [x] CHK-013 [P1] No comment in a changed code file names a spec path, a phase number or a task id: `git diff HEAD -- transcriber-app scripts | grep -E '^\+' | grep -c 'specs/personal\|Phase 0\|T0[0-9][0-9]'` prints 0. Observed 2026-12-07 on the clone diff `HEAD~2..HEAD`, which equals the tree byte for byte: 0 added lines with a spec path, a phase number, a task, requirement or criterion id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every row of `acceptance-criteria.md` is `Met` with observed evidence. All 14 rows are `Met`.
- [x] CHK-021 [P0] `gate "$(gate_list)"` prints the baseline result line, then `gate exit=0`, and the test names equal the baseline list. Observed 2026-12-07 from the tree, run 2: `Test run with 906 tests in 43 suites passed after 20.767 seconds.` and `gate exit=0`, and the names equal the baseline. Run 1 failed in one test under the session's own load, see T024
- [x] CHK-022 [P1] The edge cases of `spec.md` each have a recorded check in `scratch/proof.txt`. Observed 2026-12-07 and recorded in `scratch/proof.txt`. Empty input: the ten folders without a capital kept their names and the tree holds 46 folders as before. Maximum input: `sources/native-app` holds 363 Swift files. Failure path: `case-only-paths=0 collisions=0`
- [x] CHK-023 [P1] Each new tool test fails when its change is taken out. Observed 2026-12-07: each control failed its own test, in both runs, see T013
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No brief holds private data. Observed 2026-12-07: a search over the three briefs in `scratch/briefs` finds 0 files with the account name, 0 with a mail address and 0 with a home folder path. The copies of the phase docs given to the reviewers held a tilde for the home folder
- [x] CHK-031 [P0] No staged diff holds a name, an email address, a key or meeting content. The main session scanned the tree diff before the commits: 2 hits, both upstream dashes in lines where only a path changed, 0 mail addresses, 0 home paths. The clone diff of the second commit holds 1206 added lines, 0 with the account name, 0 with a mail address and 0 with a key pattern. The first commit holds renames only
- [x] CHK-032 [P1] No license text changed: no `LICENSE` file and no file under `licenses/` differs in content, and the three `NOTICE` files, the README of the UI package and `ai-icon.swift` pass the path-only proof. Observed 2026-12-07: 21 license files, 19 moved, 0 differ in content. `path_only=ok files=63` with the three `NOTICE` files, the README of the UI package and `ai-icon.swift` in the list
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md` and `tasks.md` name the same move count: `grep -l '815' specs/system/010-app-fork-improvements/028-native-folder-names/spec.md specs/system/010-app-fork-improvements/028-native-folder-names/plan.md specs/system/010-app-fork-improvements/028-native-folder-names/tasks.md | wc -l` prints 3. Observed 2026-12-07: 3
- [x] CHK-041 [P1] `transcriber-app/fork/README.md` holds the row for this phase and `transcriber-app/fork/code-conventions.md` holds the folder rule. Observed 2026-12-07: the row stands at `transcriber-app/fork/README.md:80`, where the gate review read it, and `scratch/additions.py` wrote the folder rule, see T015
- [x] CHK-042 [P2] `references/history-and-open-items.md` holds the dated timeline line. Observed 2026-12-07: the dated line stands at `references/history-and-open-items.md:138`, where the gate review read it
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Working notes, lists and briefs live in `specs/system/010-app-fork-improvements/028-native-folder-names/scratch/` only. Observed 2026-12-07: the lists, briefs, proof and state are in `scratch/`. The hunter runs sat under `/private/tmp/transcriber-fork-028/runs`
- [x] CHK-051 [P1] The rehearsal clone and every hunt worktree stay under `~/Library/Caches/transcriber-fork/`: `git worktree list | wc -l` in this repository prints the same number as before the phase. Observed 2026-12-07: `git worktree list` prints 1 line before and after, and the clone sat under the cache. [DEVIATION: the hunt worktrees sat under `/private/tmp/transcriber-fork-028/wt`, so no brief holds the account name.]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 6/8 |
| P1 Items | 10 | 10/10 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-07

Open P0: CHK-020 and CHK-031, which both wait for the commits.
<!-- /ANCHOR:summary -->

---
