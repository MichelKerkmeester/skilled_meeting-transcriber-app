---
title: "Implementation Plan: Phase 28: native-folder-names"
description: "Build the folder map by script, rehearse the whole rename in a clone, move the 815 files in one commit that changes no content, update the references and the rename map in a second commit and prove that nothing but paths changed."
trigger_phrases:
  - "native folder names plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 28: native-folder-names

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6.3 toolchain on macOS, the SwiftPM packages `transcriber-app/native/TranscriberNative` and `transcriber-app/native/AIElementsSwift`, git for the moves, Python 3 for the scripts |
| **Framework** | `kebab_names.py`, `logic_diff.py` with `--renames`, `convention_check.py`, the four scripts in `scratch/`, `cli-opencode`, `cli-mistral-vibe` and `cli-devin` as read-only hunters |
| **Storage** | None. The phase changes paths in source text and docs only |
| **Testing** | The whole filter list of `scripts/fork.sh` with the suites that read source files, the 15 tests of the UI package, the tool tests and the release build |

### Overview
The map and the lists exist from planning. Setup builds them again and compares. A clone of this repository under the cache folder takes the whole phase first: the moves as one commit, the rewrite as a second, the tool and map changes as a third, then every proof and the gate. Only then the tree changes: the same moves, then the clone's diff on top. The last task makes two commits from that state: the moves first, everything else second.

### Carried Artifact
- **Artifact**: two commits on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Commit 1**: 815 renames, content identical, so git records each as `R100` and `git log --follow` reads through it
- **Commit 2**: the path updates in 63 files, the rename map, the delta file, the tool change with its tests, the folder rule, the README row and the timeline line. 69 files when the hunters add none. Planning counted 59 and 65. The answer to question 1 adds three `NOTICE` files and `ai-icon.swift`
- **Order in the stack**: after phase 020 and before phase 021. It is reverted after every later phase, newest first

### Unknowns
- Whether a script or a test builds a native path from parts that no search sees. Six read-only hunters look for that.
- Whether the SwiftPM caches under `~/Library/Caches/transcriber-fork` take a package folder with a new name without a clean. The risk table of `spec.md` holds the fallback.
- Whether `logic_diff.py --worktree` pairs a moved file that is not staged. The Design Contract holds the fallback.
- How many more conflicts an upstream update gets. Not measured here. The drill of phase 026 measures it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `git merge-base --is-ancestor 8bb16c7 HEAD && echo prev-ok` prints `prev-ok`
- [ ] `git status --short -- transcriber-app scripts/fork.sh references` prints nothing
- [ ] `python3 -I specs/system/010-app-fork-improvements/028-native-folder-names/scratch/native_folders.py "$PWD" "$(mktemp -d)"` prints `folders=36 files=815 case-only-paths=0 collisions=0`
- [x] The operator answered the eight questions of `spec.md` on 2026-12-07. Section 10 of `spec.md` holds each answer

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`, and the passed test names equal the baseline list
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork markers`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
A map as the source, a rehearsal in a clone, then two commits: moves, then references

### Key Components
- **`scratch/native_folders.py`**: reads the git index and writes `folder-map.tsv` with 36 rows and `file-moves.json` with 815 entries. It moves nothing.
- **`scratch/rewrite_refs.py`**: rewrites a native path by rule and a single folder name by the hand list, and proves afterwards that a file changed in no other way.
- **`scratch/hand-edits.tsv`**: 21 rows, one per file and text, each with its count. A row whose count does not match stops the run.
- **`scratch/update_rename_map.py`**: carries the moves into `renames.json`.
- **`renames.json`**: after the phase 857 entries. It maps every upstream path under `native/` to its path here, and every renamed folder to its new name.
- **Rehearsal clone `$RC`**: where the whole phase is done and gated before the tree changes.
- **Commit 1**: moves only. It is what keeps `git log --follow` and `git blame` readable.
- **Commit 2**: the references, the map, the delta file and the tool change.

### Data Flow
Map, then collision check, then the phase in the clone with proofs and gate, then the moves in the tree, then the clone's diff on top, then the checks from the tree, then two commits.

### Design Contract

The names and the wording below are binding.

- **Folder rule.** A folder under `transcriber-app/native` whose name holds a capital gets the name `kebab_stem` of `kebab_names.py` gives it. A folder name without a capital stays. Results: `TranscriberNative` becomes `transcriber-native`, `AIElementsSwift` becomes `ai-elements-swift`, `CotypistInputMethod` becomes `cotypist-input-method`, `TranscriberXcode` becomes `xcode`, `Sources` becomes `sources`, `Tests` becomes `tests`, `Resources` becomes `resources`, `LocalVQE` becomes `local-vqe`, `TranscriberCLI` becomes `transcriber-cli`, `TranscriberLLM` becomes `transcriber-llm`, `Qwen3ASR` becomes `qwen3-asr` and `MedASR` becomes `med-asr`. No brand word of the file rule occurs in a folder name. The 36 rows of `scratch/folder-map.tsv` are the whole map.
- **No exception.** SwiftPM's own `Sources` and `Tests` are defaults only, and every target gets an explicit `path:`. The vendored UI package is renamed with its `Licenses` and `Upstream` folders, and the content of its files stays. `LocalVQE/lib` is not tracked. It sits under the renamed `local-vqe` and keeps its own lowercase name. No `.build` and no `.swiftpm` folder exists in the tree.
- **What keeps its name.** Every Swift module, target, product and package name: `TranscriberCore`, `TranscriberApp`, `TranscriberAppShell`, `TranscriberCLI`, `TranscriberLLM`, `AIElementsSwift` and the test targets. Every file name. The resource bundle names `TranscriberNative_TranscriberCore.bundle` and `AIElementsSwift_AIElementsSwift.bundle`. The binary `TranscriberApp`. Ten folders without a capital: `native`, three `include` folders, `models` and five skill folders.
- **Map.** `python3 -I scratch/native_folders.py "$PWD" <out dir>` must print `folders=36 files=815 case-only-paths=0 collisions=0`, and its two lists must equal the ones in `scratch/`. Another count means a commit changed `native/` after `8bb16c7`. Then the lists are built again, the hand list is checked row by row and the rehearsal counts of this plan are measured again before any move.
- **Case.** This disk does not tell case apart. No path of the map changes case only, because each of the four top folders gains a hyphen, so every file moves into a folder that does not exist yet. No two-step move is needed. `native_folders.py` exits 1 if that ever stops being true. `Sources` to `sources` would be a case-only rename if its parent kept its name.
- **Moves.** By file, not by folder. `python3 -I -c 'import json,os,sys; [os.makedirs(os.path.join(sys.argv[2], os.path.dirname(n)), exist_ok=True) for n in json.load(open(sys.argv[1])).values()]' scratch/file-moves.json <app root>` makes the new folders, since `git mv` fails without its target folder. `python3 -I "$K/kebab_names.py" apply scratch/file-moves.json <app root>` prints `applied=815`. `find <app root>/native -depth -type d -empty -delete` removes the 26 emptied old folders. Check: `LC_ALL=C find <app root>/native -type d -name '*[A-Z]*' | wc -l` prints 0.
- **Moves when the run may not stage.** `kebab_names.py apply` uses `git mv`, which stages. A build session that may not stage moves the files on disk with `python3 -I specs/system/010-app-fork-improvements/015-file-names/scratch/move_files.py scratch/file-moves.json transcriber-app`, which prints `moved=815`. The commit task then builds commit 1 from the index with `stage_moves.py` of the same folder.
- **Rehearsal clone.** `RC="$C/work/repo"`, made with `git clone -q --no-hardlinks "$PWD" "$RC"`. It holds tracked files only, so no meeting note and no local setting is in it. Three commits are made there: `moves`, `references` and `tools`. The tree is untouched until the proofs and the gate pass in the clone.
- **File list of the rewrite.** In the clone after the `moves` commit: `git grep -I -l -e '' -- . ':!specs' ':!references/history-and-open-items.md' ':!transcriber-app/fork/UPSTREAM.json' ':!transcriber-app/fork/conversion/renames.json' ':!transcriber-app/fork/conversion/fork-delta.txt' ':!transcriber-app/fork/conversion/testdata' ':!transcriber-app/fork/conversion/kebab_names.py' ':!transcriber-app/fork/conversion/test_kebab_names.py' ':!transcriber-app/native/sources/transcriber-llm' ':(exclude,glob)**/NOTICE' ':(exclude,glob)**/LICENSE*' ':(exclude,glob)**/*-LICENSE*' ':(exclude,glob)**/licenses/**'`. Planning counted 1007 files. By the operator's answer to question 1 three notice files are added to that list by name: `transcriber-app/NOTICE`, `transcriber-app/native/ai-elements-swift/NOTICE` and `transcriber-app/native/ai-elements-swift/sources/ai-elements-swift/resources/NOTICE`. So the list holds 1010 paths. Every `LICENSE` file and both `licenses/` folders stay excluded, so license text cannot change. The excluded files hold old paths by design: the map, the delta file, test fixtures, the tool with its examples, upstream paths in the pin file, the dated timeline, a vendored library and every license and notice file.
- **Rewrite rule.** `python3 -I scratch/rewrite_refs.py rewrite scratch/folder-map.tsv scratch/hand-edits.tsv "$RC" <list>` must print `rewritten=63 replacements=201 hand=50`, measured on 2026-12-07 with the notice lines. Planning measured `rewritten=59 replacements=197 hand=42` without them. A mention is rewritten by rule only when it cannot mean anything else: a path that starts at `native/`, a chain of two or more folder names of the tree, or a top folder behind `../`. A single folder name is never rewritten by rule, because the same word is a module name, a product name or a label.
- **Hand list.** 29 rows in `scratch/hand-edits.tsv`. Eight are for the notice lines: `Licenses/Lucide-LICENSE` in the two `NOTICE` files of the UI package, the two license links in its README, and the two header lines in `generate_icons.py` and in `ai-icon.swift`. The four lines of `transcriber-app/NOTICE` start at `native/` and change by rule. The 21 planned rows are kept as `scratch/hand-edits-planned.tsv`. They are the package identity, four `.copy("resources/` entries, the three manifest lines of the UI package, the four bundled folder literals, twelve path components in `update-failure-guidance-tests.swift`, the icon coverage path, three script and document mentions of the UI package, two documents, two comments and one tool test glob. A finding of a hunter becomes a new row only after the orchestrator has read the line.
- **Manifests.** In `native/Package.swift` every `path:` names the new folder, `.package(path: "../ai-elements-swift")` names the UI package and the product line reads `.product(name: "AIElementsSwift", package: "ai-elements-swift")`. SwiftPM takes the identity of a local package from its folder name. A scratch package pair showed the error `unknown package 'AIElementsSwift'` without that change. In `native/ai-elements-swift/Package.swift` the two targets get `path: "sources/ai-elements-swift"` and `path: "tests/ai-elements-swift-tests"`, since their folders no longer match the target names. The package name stays `AIElementsSwift`. In `native/xcode/project.yml` the two `path:` lines follow.
- **Bundled folders.** `.copy("resources/skills")` gives a folder `skills` in the bundle. The lookups follow: `subdirectory: "med-asr"` twice in `med-asr-license.swift`, `subdirectory: "skills/" + id` in `history-skill.swift` and `subdirectory: "fonts"` in `app-fonts.swift`. On this disk the old `Skills` still resolves, because the disk ignores case. `MedASR` does not. So a missed literal is found by a search, not by a test.
- **`#filePath`.** 19 uses in 12 files. Each takes a folder above its file or reads its own file. The depth of every folder stays, so none needs an edit for depth. Six tests build a path from folder names, and those are in the rewrite.
- **Path-only proof.** After the `references` commit in the clone: `python3 -I scratch/rewrite_refs.py verify scratch/folder-map.tsv scratch/hand-edits.tsv "$RC" HEAD~1 scratch/rewrite-files.txt` prints `path_only=ok files=63`. The three `NOTICE` files and `ai-icon.swift` are in that list, so each notice line is proven to differ by its folder path alone. It rewrites the version before the commit in memory and compares it with the file, so a file passes only when the rule and the hand list explain its whole change. Planning showed the control: with one hand row removed it prints `not-path-only` for that file and `path_only=failed`.
- **Tool change.** `kebab_names.py` gets two small changes, both rehearsed, and `scratch/kebab-names-rehearsed.diff` holds them. `_swiftpm_target` and `_is_test_source` compare the folder names `Sources`, `Tests` and `Test` without case, so the collision and test checks still find a target. `refs` and `rewrite` take only Swift files whose base name changes, through one helper `_renamed_swift_names`. Without it `rewrite` would turn the module name `TranscriberCore` into `transcriber-core`, because the map now holds folders. `test_kebab_names.py` gets one test per change. The tool README gets one paragraph. `check` and `apply` are for a fresh map of files and are not run on `renames.json` again.
- **Rename map.** `python3 -I scratch/update_rename_map.py "$RC/transcriber-app/fork/conversion/renames.json" scratch/file-moves.json scratch/folder-map.tsv` must print `entries=857 changed=706 files-added=109 folders-added=36`. 706 values get their new folder. 109 moved files the map did not hold get an entry, keyed by the path they had before, which is their upstream path. 36 folder pairs are added. So the map names every tracked file under `native/` and every renamed folder.
- **Why the folder pairs are in the map and not beside it.** `logic_diff.py` accepts a string, a comment or a shell line that differs only by a mapped base name. With the 36 pairs it accepts a path that differs only by folder names. Without them the delta file would grow by every code file that names a native path, about 25 files. With them it grows by one. A second map file would need a new flag in `logic_diff.py`, which the rename does not need.
- **Known limit.** With folder pairs in the map, `logic_diff.py` no longer sees a string that changes from a folder name to its kebab form, such as a label `"MedASR"` that became `"med-asr"`. For this phase the path-only proof covers that. The tool README says so.
- **Delta file.** `python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir "$RC/transcriber-app" --renames "$RC/transcriber-app/fork/conversion/renames.json" --write "$RC/transcriber-app/fork/conversion/fork-delta.txt"` writes 69 lines. Against the file of today the 38 upstream lines and the 15 `only-old` lines are unchanged, the 15 `only-new` lines hold the same file names in their new folders and one line is new: `native/AIElementsSwift/Package.swift`, because its two `path:` arguments are new tokens. Any other difference stops the phase. The check afterwards prints `delta=same files=69`.
- **The delta check is slow.** It takes about 12 minutes here, because the tool builds its name forms again for every string. Run it with `nohup` in the background, with its output in a file and its PID in `scratch/delta-run.pid`. Poll the file. Never start two at once.
- **Logic proof of the moves.** `scratch/repo-moves.json` holds the 815 file moves and the 36 folder pairs with the prefix `transcriber-app/`. `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~3 --head HEAD~2 --renames scratch/repo-moves.json | tail -n 1` prints `logic_changes=0 files_checked=815`. That is how a moved file is paired with its old path: through the map. Without the map the same command prints `logic_changes=1630 files_checked=1630`. In the tree, right after the moves and before the reference diff: `python3 -I "$K/logic_diff.py" --repo "$PWD" --base HEAD --worktree --path transcriber-app/native --renames scratch/repo-moves.json | tail -n 1` prints the same line. If the moves are not staged and the tool does not pair them, the proof in the clone and the byte comparison of the tree with the clone stand in its place, and the report says so.
- **Logic proof of the references.** `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~2 --head HEAD --renames "$RC/transcriber-app/fork/conversion/renames.json" | grep -E '\.(swift|m|h|c|py|sh)$'` lists three code files and no other: `transcriber-app/fork/conversion/kebab_names.py`, `transcriber-app/fork/conversion/test_kebab_names.py` and `transcriber-app/native/ai-elements-swift/Package.swift`. Every other listed file is a document, a YAML, JSON or text file, which the tool compares byte for byte. The rehearsal printed `logic_changes=26 files_checked=61` before the test file, the delta file, the tool README and the timeline line were part of the change. With them planning expected `logic_changes=30 files_checked=65`. With the notice lines the expected line is `logic_changes=33 files_checked=69`: the three `NOTICE` files fall under the byte rule, and `ai-icon.swift` changes in two comment lines, which is no logic change. The count is read at run time.
- **What is left.** `python3 -I scratch/find_refs.py "$RC" scratch/folder-map.tsv | grep -v -e 'conversion/renames.json' -e 'conversion/testdata/' -e 'test_kebab_names.py' -e 'fork-delta.txt'` must equal `scratch/refs-left-by-design.txt`. Planning listed 75 lines, kept as `scratch/refs-left-planned.txt`. The ten notice lines and the two generator lines leave the list, so it holds 63: app bundle paths such as `Contents/Resources`, system font paths, a web address, the path of an outside library, two tool docstrings and the `remove` list entry.
- **Build copy and caches.** Before the first gate on new paths: `mkdir -p "$C/src/native/local-vqe" && mv "$C/src/native/TranscriberNative/LocalVQE/lib" "$C/src/native/local-vqe/lib"`, so the built LocalVQE runtime is not rebuilt. The rsync of the gate then deletes the old folders of the copy. If the gate names a missing old path, delete `"$C/spm/test/arm64-apple-macosx"`, `"$C/spm/test/build.db"` and `"$C/spm/test/workspace-state.json"` once and run again, and do the same under `"$C/spm/release"` for the build. The checkouts of the dependencies stay.
- **Gate command after the phase.** From the repository root: `C="$HOME/Library/Caches/transcriber-fork"; F=$(awk '/^readonly TEST_FILTERS=\(/{f=1;next} f&&/^\)/{f=0} f{gsub(/ /,"");printf "%s|",$0}' scripts/fork.sh); F=${F%|}; rsync -a --delete --filter='P native/local-vqe/lib/' --exclude=/fork/ transcriber-app/ "$C/src/" && swift test --package-path "$C/src/native" --scratch-path "$C/spm/test" --filter "$F"`. It prints `Test run with 906 tests in 43 suites passed`. Never run it unfiltered. The fork README holds this line, and the rewrite updates it.
- **Same test names.** `gate_names` of the `tasks.md` block prints the passed test names of the last gate run. Phase 020 recorded 904 names for the 906 tests. The list after the phase must equal the list from Setup, line by line.
- **Moves in the tree.** The same three commands as in the clone, on `transcriber-app`. Then `git -C "$RC" diff --binary --full-index HEAD~2 HEAD > "$C/work/refs.diff"` and `git apply "$C/work/refs.diff"` in the tree. Then `git -C "$RC" ls-files | while read -r f; do cmp -s "$RC/$f" "$f" || echo "$f"; done | wc -l` prints 0. That compares tracked paths only and reads no ignored file.
- **Two commits.** The commit task commits the moves first, with nothing else in the commit, and everything else second. Both ids go into `scratch/commit.txt`, the second on the last line. One commit would hide the 16 moved files that also change: git would show them as renames below 100 percent, and the proof that 815 files moved unchanged would be gone. Commit 1 does not build on its own, and the README row says so. The operator ruled for phase 015 that a rename lands as two commits pushed together.
- **`fork.sh repin`.** It refuses with exit 2 until phase 025 and reads no native path. This phase does not change it.
- **Upstream update after this phase.** Upstream still spells the folders with capitals. A file upstream changed is found through its map entry, since the map holds every tracked file under `native/`. A file upstream adds takes the longest folder entry above it for its folder, the kebab rule for each new folder below that and for a Swift file name, and gets a map entry. A folder upstream adds gets a folder entry. A new upstream target needs a `path:` argument in the manifest. The `remove` list of `UPSTREAM.json` keeps upstream paths and is applied to upstream's side before any path is mapped. A line upstream changed in a manifest, a script or a document that names a native path conflicts with the rewritten line here and is resolved by hand, or by script if the operator answers question 5 that way. The fidelity check of phase 025 compares through the same map. A folder entry of the map is a folder, so the check of phase 025 that every path of the map exists must accept a folder.
- **Rollback.** Before the commits, on the operator's go-ahead: `git restore --staged --worktree -- transcriber-app scripts/fork.sh references`, then `find transcriber-app/native -depth -type d -empty -delete`, then move the LocalVQE runtime back in `$C/src`. If the moves were made on disk without staging, first move the files back with `move_files.py` and the inverted `file-moves.json`. After the commits, on the operator's go-ahead: `git revert --no-edit` of commit 2 and then of commit 1, then the gate with the old paths and the build. Phases that landed later are reverted first.
- **No install.** The phase ends at the staged build.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 2 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 2 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 2 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Which route does which slice.** No edit slice. Three read-only hunts, each given to two routes, so a miss of one worker is caught by another. Hunt A: Swift sources and tests that build a native path from parts, `#filePath` uses and bundled folder lookups. Hunt B: shell and Python scripts, the two manifests, `project.yml`, `.gitignore` and the root `.github/`. Hunt C: documents and HTML that write a native path in a form the rule does not match, such as a glob or a path split over two words. The pairs are A on `go` and `vibe`, B on `vibe` and `devin`, C on `devin` and `go`. The moves, the rewrite, the tool change and the map are made by the orchestrator.

**Parallelism.** The operator said on 2026-12-07: `increase deepseek parallel`. In the build of this phase the DeepSeek routes `go`, `vibe` and `devin` may run up to 20 workers in all, with no smaller cap on `go`. This phase has six units of work, so six workers run, all in one wave. More would only wait. A route that prints `429` twice is out.

**Who orchestrates.** One orchestrating session, the model the operator named for planning and orchestration. It owns the map, every check, the rehearsal clone, the moves, the commits and the report. It delegates read-only hunts. It never delegates a judgement about scope.

**How a handback is verified.** The rule file says in section 5: "Do not read the exit status as the verdict." For every hunt the orchestrator reads the completion mark of the route, then `git -C "$W/<hunt>" status --porcelain`, which must print nothing, then the report. Each reported line is opened and read. A line becomes a hand row only when it names a folder of the map as a path. A worker's own claim counts for nothing.

**Retry and reassignment.** Section 5 again: "Re-dispatch with the brief corrected for what the failure revealed, or record the failure as the finding". A hunt that returns no report is dispatched once more on another route. A second failure is recorded, and the other worker of that hunt stands alone. When a route runs out of quota or stalls, its hunts go to the other DeepSeek routes in the order `go`, `vibe`, `devin`. A route counts as out when it prints `402`, prints `429` twice or writes nothing to `stdout.log` for ten minutes, since `opencode` retries a `429` without a word. That worker is stopped by its own PID. When all three DeepSeek routes are out the orchestrator does the three hunts itself with the searches of this plan and reports that. The LLM Gateway is never used.

**Heavy commands on this Mac.** A whole-list `swift test`, a release build and a delta check are heavy and share `$C/src` and `$C/spm`, so exactly one of them runs at a time, always by the orchestrator, never while another fork command runs.

**Never delegated.** Commits, pushes, installs, `bash scripts/fork.sh` in any form, the moves, the rewrite, the gate, the build, the delta check and every decision that is the operator's. Section 7 of the rule file: "The delegate inherits your frozen scope and cannot widen it." and "Widening scope is the operator's call, and delegating did not transfer that."

**Dispatch shapes, one per route.** `$HUNT` is the hunt id, `$PROMPT_FILE` holds the brief and `$RUN` is a fresh folder from `mktemp -d` outside every checkout. `$W/$HUNT` is a detached worktree of the rehearsal clone at its first commit. Every dispatch reads `</dev/null`, runs in the background and has its PID and run folder written to `scratch/dispatch.tsv`.

Route `go`, DeepSeek V4.1 Flash at max through `cli-opencode` on opencode-go:

```bash
cd "$W/$HUNT" && PWD="$W/$HUNT" SYSTEM_SPEC_GATE_ENFORCE=0 AI_SESSION_CHILD=1 opencode run --standalone -m 'opencode-go/deepseek-v4.1-flash#max' --format json "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `vibe`, the same model through `cli-mistral-vibe`:

```bash
R="$(dirname "$(cd .vibe && pwd -P)")"
mkdir -p "$RUN/.vibe-home" && cp "$R/.vibe/config.toml" "$RUN/.vibe-home/config.toml" && cd "$RUN" && node "$R/.vibe/plugins/repo-guards/render-home-hooks.cjs" "$RUN/.vibe-home" && MISTRAL_API_KEY="$(/usr/bin/security find-generic-password -s ai.mistral.vibe -a MISTRAL_API_KEY -w)" AI_SESSION_CHILD=1 VIBE_HOME="$RUN/.vibe-home" vibe -p "$(cat "$PROMPT_FILE")" --model deepseek-flash --add-dir "$W/$HUNT" --output-dir "$RUN/out" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `devin`, the same model through `cli-devin`, read-only:

```bash
cd "$W/$HUNT" && AI_SESSION_CHILD=1 SYSTEM_SPEC_GATE_ENFORCE=0 devin -p --model deepseek-v4-1-flash-1017-max --permission-mode auto --respect-workspace-trust false -- "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

These shapes ran in phases 015 to 020. The `SKILL.md` of each `cli-*` route is read again before the first dispatch, as the root rules ask.

Completion marks: `go` exits 0 and the last `step_finish` event reads `reason` `stop`. `vibe` records `exit_code` 0 and `outcome` `finished` in `$RUN/out/export.json`. `devin` exits after one turn. For every route the exit status is not the verdict: the orchestrator reads the report and the worktree status.

**The brief.** Every worker prompt has these parts in this order, as `.skilled/repo-rules/delegation-and-orchestration.md` section 3 asks: "the files and symbols to read, with paths", "the constraint that must hold" and "the format of the return".

1. The child preamble of `.skilled/skills/cli-external-orchestration/shared/references/child-dispatch-preamble.md`, with the hunt worktree as the repository root.
2. A role block. It says: you are a read-only reference hunter in a throwaway copy of a Swift app, you change no file, you run nothing of the app and you ignore the build instructions of that copy's own `AGENTS.md`. You hold no opinion in advance: there may be many findings or none.
3. The background: the 36 folder pairs of `folder-map.tsv`, the statement that module, target and file names stay, and the list of lines the script already found, which the worker need not find again.
4. The task of its hunt: the kinds of place to test, not to assume.
5. The literal heading `ALLOWED WRITE PATHS` with the single word `none`. Section 2.2 of the rule file: "Bind the write authority. Say where the delegate may write before it starts."
6. The literal heading `BANNED OPERATIONS` with: edits, new files, renames, shell commands that build or test, commits, pushes and network calls.
7. The return format: one line per finding as `<path>:<line>: <kind>: <the text>`, then the list of files read and the single word DONE. The brief holds no preferred conclusion and no private data.

**The short fan-out review.** The operator answered question 6 on 2026-12-07 with `Run a short review`. It runs after the tree holds the phase and before the commits, the way phases 016 to 020 ran theirs.

- **Where.** A scratch clone `$C/review-028`, made with `git clone -q --no-hardlinks`. The moves and the diff of the tree are applied there, and every path of the two commit lists is compared byte for byte with the tree. The links `.skilled`, `.opencode` and `.vibe` are created inside the clone only and listed in its `.git/info/exclude`. No link of this repository is created, changed or removed: `ls -la .skilled .opencode .pi .vibe` prints the lines of `scratch/links-before.txt` before and after.
- **Part.** `specs/system/013-phase-reviews/review/013-phase-reviews-pt-14`. It is built in the clone, copied into this repository when the run has ended, and the clone is deleted.
- **Lineages.** `go`, `cli-opencode` on `opencode-go/deepseek-v4.1-flash` at max, and `vibe`, `cli-mistral-vibe` on `deepseek-flash`. Three iterations each, stop policy `max-iterations`, concurrency 2, one hour per lineage and a time limit on the runner.
- **Scope.** The rewritten files, the two manifests, `project.yml`, the three `NOTICE` files, `kebab_names.py` with its test, the fork README, the conventions file and the docs of this phase. The 815 pure moves are proven by `R100` and are not read file by file.
- **Focus.** A path rewritten that should not be, such as a module name, a product name, a label, an app bundle path or a web address. A path missed. A changed license word. A logic change.
- **Triage.** Every finding is opened in this repository and gets a verdict in `scratch/review-triage.txt`: holds and fixed, holds and accepted, or does not hold with the reason. A fix goes through the clone `$RC` and lands like any other change, and every check of the phase runs again after it.
- **A refused lineage.** The runner may refuse a lineage that stamped an iteration after its process ended. Its folder is kept as `attempt-1/` and the lineage runs again with `--only-lineage`, three attempts at most.

**Phase 025, by the answer to question 5.** `../025-upstream-update/plan.md` and `tasks.md` say that the merge applies the path rule of `scratch/rewrite_refs.py` with the folder pairs of the map to upstream's base and target version of a file before it merges them. No tool is written in this phase.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| 815 tracked files under `transcriber-app/native` | Sources, tests, resources, manifests and scripts in capitalized folders | moved, content identical | `git show -M100% --name-status` lists `R100` for each |
| `native/TranscriberNative/Package.swift` | Names 11 target folders, the UI package folder and 8 resource paths | paths rewritten, product line names the package by its folder | The gate compiles it. `grep -c 'path:' transcriber-app/native/Package.swift` prints 12 |
| `native/AIElementsSwift/Package.swift` | Relies on the default folders `Sources/<target>` and `Tests/<target>` | two `path:` arguments added | `swift test` in that package prints `Executed 15 tests, with 0 failures` |
| `native/TranscriberXcode/project.yml` | Names the package and the app shell folder for the xcodegen build path | two `path:` lines rewritten | Each named folder exists. The fork builds with SwiftPM, so that path does not run |
| Bundled folders `MedASR`, `Skills`, `Fonts`, `Licenses`, `Resources` | Copied into the resource bundles and looked up by name | renamed, four lookups follow | A search for quoted folder names prints only the lines of `scratch/refs-left-by-design.txt` |
| Six test files that build a source path | Open source files and assert on their text | path strings rewritten | They are in the gate list and pass |
| `transcriber-app/scripts/*.sh` and `*.py` | Name the package folder, the LocalVQE folder and single source files | paths rewritten | `bash -n` on each changed shell script prints nothing, and `logic_diff.py` lists none of them |
| `scripts/fork.sh` | Holds the rsync filter, the package path of the gate and the LocalVQE folder of the build | four lines rewritten | `bash -n scripts/fork.sh` prints nothing and `bash scripts/fork.sh build` ends with its `ok` line |
| `transcriber-app/fork/conversion/renames.json` | Maps 712 upstream Swift paths to their names here | 857 entries | Every value exists and every tracked file under `native/` is a value |
| `transcriber-app/fork/conversion/fork-delta.txt` | The code files whose logic differs from the upstream base | written again, 69 lines | `delta_check` prints `delta=same files=69` |
| `transcriber-app/fork/UPSTREAM.json` | Its `remove` list names upstream paths | unchanged | `git diff --quiet HEAD -- transcriber-app/fork/UPSTREAM.json` exits 0 |
| `transcriber-app/fork/markers.json` and `TEST_FILTERS` | String literals of the binary and suite names | unchanged | `git diff --quiet HEAD -- transcriber-app/fork/markers.json` exits 0 and the `TEST_FILTERS` block of `scripts/fork.sh` is identical |
| The root `.github/`, `AGENTS.md`, `README.md`, `SKILL.md`, `USER-GUIDE.md`, `references/system-map.md` | Name no native path | unchanged | `find_refs.py` prints no line for them |
| License and notice lines | Ten lines name a renamed folder | the folder path changes, no other word | `path_only=ok` holds for the three `NOTICE` files, the README of the UI package and `ai-icon.swift`. `git diff --name-only HEAD` names no `LICENSE` file and no file under `licenses/` |
| `native/xcode/project.yml` through `xcodegen` | The xcodebuild path of shipped upstream builds | not run | `which xcodegen` prints `xcodegen not found`. Recorded as not confirmed |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup confirms the map, records the baselines and makes the rehearsal clone. Implementation does the whole phase in the clone, proves it there, then moves the files in the tree and applies the clone's diff. Verification runs the checks, the whole list and `bash scripts/fork.sh build` from the tree. The phase ends with two commits and a push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The gate is `gate "$(gate_list)"`. A wrong `path:` fails the compile. A missed path in a test's string fails one of the suites that read source files. The path-only proof catches a change that is no path. `find_refs.py` lists every folder mention that is left.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Proof | Moved files are identical | `git show -M100%`, `logic_diff.py --renames scratch/repo-moves.json` |
| Proof | Changed files changed in paths only | `rewrite_refs.py verify`, `logic_diff.py --renames` |
| Proof | The tree against the upstream base, through the map | `delta_check` |
| Static | No capitalized folder, no path left that should have changed, no comment rule broken | `find`, `find_refs.py`, `convention_check.py`, `kebab_names.py dangling` |
| Unit | The conversion tools with the two new tests | `python3 -I -m unittest discover` |
| Regression | The whole filter list from the tree, with the same test names | Swift Testing |
| Regression | The UI package under its new folders | `swift test` in `native/ai-elements-swift` |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 020 committed as `8bb16c7` | Internal | Green on 2026-12-07 | The phase cannot start |
| `vibe`, `opencode` with the opencode-go login and `devin` | External | Green in phase 020 | The hunts of that route move to the others, or the orchestrator hunts itself |
| The upstream base in `$U` | External | Present on 2026-12-07 at `ecc2af2` | The delta check cannot run and the phase stops |
| Network access for the SwiftPM dependencies if a cache is deleted | External | Green | The gate cannot rebuild and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The gate or the build fails after the moves and cannot be fixed by a path edit, or the operator wants the old folder names back.
- **Procedure**: Before the commits, on the operator's go-ahead: `git restore --staged --worktree -- transcriber-app scripts/fork.sh references`, then `find transcriber-app/native -depth -type d -empty -delete`, then `LC_ALL=C find transcriber-app/native -type d -name '*[A-Z]*' | wc -l` prints 36 again. Move the LocalVQE runtime back to `$C/src/native/TranscriberNative/LocalVQE/lib` and run the gate with the old paths. After the commits, on the operator's go-ahead: revert commit 2 and then commit 1 with `git revert --no-edit`, newest first, then run the gate with the old paths and `bash scripts/fork.sh build`. Phases that landed after this one are reverted before it. Nothing was installed by this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 020 for a clean tree, phases 013 to 015 for the tools and the map | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phases 021 to 026, which work on the new paths |
<!-- /ANCHOR:phase-deps -->

---
