---
title: "Implementation Plan: Phase 25: upstream-update"
description: "Build `upstream_merge.py` with tests on synthetic repositories, write the new `cmd_repin` as a rehearsed three-way merge with a fidelity check and put the procedure into the fork README. The app tree does not change."
trigger_phrases:
  - "upstream update plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 25: upstream-update

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3 for the tool, bash for `scripts/fork.sh`, git for `merge-file` and the diff of upstream |
| **Framework** | `unittest` with temporary git folders, `shellcheck`, `cli-opencode` and `cli-mistral-vibe` as executors |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | `python3 -I -m unittest` for the tool. A scratch copy of this repository with its own cache folder for the `repin` paths. The whole filter list and the release build for the script edit |

### Overview
One worker writes the tool and another writes its tests from the contract alone, so the tests check the contract and not the code. A third writes the new `cmd_repin`. The orchestrator runs the tests, then runs `repin` three ways: to the current base, on a dirty tree and, in a scratch copy of the repository, against an older tag to reach the conflict path. Then the README gets the procedure.

### Carried Artifact
- **Artifact**: one commit on `main` with the tool, its tests, `scripts/fork.sh` and the docs. No patch is saved
- **Size estimate**: M. About 300 lines of Python, about 250 lines of tests and about 110 lines of shell
- **The app tree**: unchanged. `git status --short -- transcriber-app/native transcriber-app/scripts` prints nothing

### Unknowns
- How many of the conflicts on real upstream are comment-only. The simulation suggests about 25 of 39 files. Phase 026 counts them.
- Whether `git diff -M` pairs every upstream rename. An unpaired rename shows as a deletion plus an addition, which the tool then treats as such, and the fidelity check still holds.
- Whether the rehearsal against an older tag, which runs the merge backwards, reaches a conflict. If it merges clean, the conflict path is shown by the unit test alone and the task says so.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Evidence: tasks.md T001 records `prev-ok` on 2026-12-09. The 2026-12-17 fresh-history rewrite orphaned the old commit ids, so the command cannot re-run in this clone
- [x] `python3 -c "import json; print(len(json.load(open('transcriber-app/fork/conversion/renames.json'))))"` prints 710. Evidence: tasks.md T003 records 857, not 710, because phase 028 added entries after this plan was written. 076-retire-upstream-repin later deleted renames.json
- [x] `delta_check | tail -n 1` prints a line that starts with `delta=same`. Evidence: tasks.md T003 records `delta=same files=71` on 2026-12-09. The tool was retired by 076-retire-upstream-repin
- [x] `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Evidence: tasks.md T001 records the tree clean at the start on 2026-12-09

### Definition of Done
- [x] All acceptance criteria met. Evidence: all eleven rows of acceptance-criteria.md are Met, closure statement of 2026-12-18
- [x] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`. Evidence: implementation-summary.md Verification records `Ran 318 tests`, `OK` on 2026-12-09. The tests were deleted by 076-retire-upstream-repin
- [x] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing. Evidence: implementation-summary.md Verification records no output on 2026-12-09
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`. Evidence: implementation-summary.md Verification records the `ok` line ending `fork settings, fork markers` on 2026-12-09
- [x] Docs updated (spec/plan/tasks). Evidence: this closure of 2026-12-18 in the recB lane updates spec.md, plan.md, tasks.md, goal.md, acceptance-criteria.md, decision-record.md and implementation-summary.md
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Rehearse outside, merge per file through the map, prove fidelity, then swap

### Key Components
- **`upstream_merge.py`**: the per-file merge and the naming of new files.
- **`renames.json`**: how the tool finds a file here from its upstream path.
- **Fidelity check**: `logic_diff.py` in folder mode between upstream at the target and the merged copy. It is the proof that the merge kept every upstream change.
- **`cmd_repin`**: the rehearsal, the resume, the checks and the swap.
- **`fork-delta.txt`**: the allowed differences. It is written again by every update.

### Data Flow
Contract, then tool and tests by separate workers, then `cmd_repin`, then three `repin` runs, then the README, then gate and build, then the commit.

### Design Contract

The names and the wording below are binding.

- **`upstream_merge.py`.** `python3 -I upstream_merge.py --upstream <git folder> --base <ref> --target <ref> --tree <folder> --renames <json> --report <file>`. It reads `git diff --name-status -M <base> <target>` in the upstream folder and treats each changed path by its status. It writes only inside `--tree`, the rename map and the report. Its last line is `merged=<n> conflicts=<n> added=<n> deleted=<n> renamed=<n> skipped=<n>`. It exits 0 with no conflict, 1 with one or more and 2 on a bad argument.
  - **Modified.** The file here is found through the rename map. `git merge-file --diff3 -L fork -L base -L upstream <here> <base version> <target version>` merges it in place. An exit code above 0 is that many conflicts, and the path goes into the report with the hunk count.
  - **Added.** A Swift file gets its kebab-case name from `kebab_names.py` and a new entry in the map. Any other file keeps its name. A file under `native/` takes its folder from the folder entries of the map, as the bullet on folders below says. A path that already exists here is a conflict of kind `exists`.
  - **Deleted.** The file here is deleted when `logic_diff.py` finds no logic difference between it and the base version. Otherwise it is a conflict of kind `changed-here`, because the fork changed a file that upstream dropped.
  - **Renamed.** The file here moves to the kebab-case form of upstream's new name, the map entry follows and the content is merged as for a modified file.
  - **Skipped.** Every path under `fork/` and every path of the `remove` list in `UPSTREAM.json`.
  - **Binary.** The target version is taken when the file here equals the base version byte for byte. Otherwise it is a conflict of kind `binary`.
  - **Second run.** With `--base` equal to `--target` it changes nothing and prints `merged=0 conflicts=0`.
- **Folders after phase 028.** Phase 028 runs before this phase. The folders under `native/` have kebab-case names here and capitals upstream. The rename map holds every tracked file under `native/` and 36 folder pairs, 857 entries in all. A modified file is found through its entry. An added file under `native/` takes the longest folder entry above its upstream path for its folder, the kebab rule for every new folder below that, and a new entry. A folder upstream adds gets a folder entry. A folder entry names a folder, so the check that every path of the map exists accepts one. The `remove` list keeps upstream paths and is applied before a path is mapped. A new upstream target needs a `path:` argument by hand. Upstream's lines that name a native path are rewritten by script, by the operator's answer of 2026-12-07 to question 5 of `../028-native-folder-names/spec.md`: `Rewrite by script`.
- **Native paths in upstream's lines.** Before a text file is merged, `upstream_merge.py` applies the path rule of phase 028 to upstream's base version and to its target version, in memory. The rule is the one of `../028-native-folder-names/scratch/rewrite_refs.py`: a path that starts at `native/`, a chain of two or more folder names of the tree, or a top folder behind `../` gets the kebab-case folders. The folder names come from the folder entries of `renames.json`, the same map that finds the file. Then `git merge-file` runs on the rewritten versions. So a line upstream did not change equals the line here, and a line upstream changed arrives with the folder names of this tree. An added text file is rewritten the same way before it is copied in. A single folder name is never rewritten by rule, because the same word is a module name, a product name or a label. Such a line conflicts or stays, and the report lists every file that still holds a capitalized folder name next to a slash. License files, `NOTICE` files, binary files and the paths of the `remove` list are never rewritten. One test holds each case: a path in a changed line, a path in an unchanged line, a single folder name that stays and a license file that stays.
- **Tests.** `test_upstream_merge.py` builds a small upstream repository and a small tree in a temporary folder and holds one test per bullet above, plus: a converted comment next to an untouched upstream line merges clean, a converted comment on a line upstream changed conflicts, the tool never writes outside the tree, and a path under `fork/` is never touched.
- **The new `cmd_repin`.** `fork.sh repin [latest|<tag>] [--no-test] [--resume]`. It keeps the old shape: a rehearsal outside the repository first, and this repository changes only after the rehearsal is clean.
  1. Refuse with exit 2 when `git status --porcelain -- transcriber-app` prints anything.
  2. Resolve the target. When it equals `tag` in `UPSTREAM.json`, print `Already at <tag>.` and return 0.
  3. Rehearsal folder `${CACHE}/repin-<target>`: a shallow clone of upstream at the target with the base tag fetched, and a copy of the whole tree, `fork/` included.
  4. Run `upstream_merge.py` on the copy. With conflicts: print the report, print `Nothing in this repo changed.` and the line `Resolve the markers in <copy>, then run: fork.sh repin <target> --resume`, and exit 1.
  5. With `--resume`: skip steps 3 and 4, and refuse when a file of the report still holds a line that starts with a conflict marker.
  6. Run `apply_mechanical.py` on the added Swift files, so each has its header, and `kebab_names.py rewrite` on the files upstream changed, so an upstream line that names a file by its upstream name gets the name it has here. The native folder paths in those lines were rewritten before the merge, as the bullet on native paths says.
  7. Fidelity check. `logic_diff.py --old-dir <upstream at the target> --new-dir <copy> --renames <new map> --write <rehearsal>/delta-after.txt`. Every line of that list must be in `fork-delta.txt` or be a file of the report. Any other line means an upstream change was lost or mangled, and the run dies with the path. Lines that left the list are printed: upstream took in what the fork had changed.
  8. In the copy: move `tag`, `commit` and `pinned_on` in `UPSTREAM.json`, save the new `renames.json` and save `delta-after.txt` as `fork-delta.txt`.
  9. Swap the copy into `transcriber-app/` with `swap_tree`, which comes back for this.
  10. Run the gate list unless `--no-test` was given. Print the next steps: `convention_check.py` for the count of new comment lines to convert, `fork.sh build`, `fork.sh install` with Skilled Transcriber closed, then commit.
- **What does not change in `fork.sh`.** `sync_build_src`, `run_tests`, `verify_app`, `verify_markers`, `cmd_build`, `cmd_install` and `cmd_status` but for one line: a newer release prints `fork.sh repin latest` again.
- **Three fixes moved here from phase 014, by the operator on 2026-12-06.** They are the exceptions to the bullet above. `status` prints the `upstream  unknown` line and exits 0 when upstream cannot be reached, where listing the tags fails under `set -euo pipefail` today. The comment in `verify_app` that says `or the patch did not land` is reworded, the one change in that function. `logic_diff.py` in folder mode finds `UPSTREAM.json` under `fork/`, and `fork-delta.txt` loses its `only-old` line for the script under `skills/`.
- **What the build proves after an update.** The marker check reads the built binary for the literal of each fork feature. After a merge it is the proof that no feature was merged away. The settings check does the same for the fork's settings.
- **The procedure, as the fork README states it in section 4.**
  1. Commit everything under `transcriber-app/`. Run `bash scripts/fork.sh repin latest`.
  2. On conflicts, open each file of the report in the rehearsal copy. A conflict in a comment or a header takes upstream's code and the converted comment. A conflict in a fork feature is solved as it was under the patch model: keep the feature, take upstream's change around it. The frozen patch of that feature shows what the feature changed.
  3. Run `bash scripts/fork.sh repin <tag> --resume`. It names the new files, rewrites file names in upstream's new lines, runs the fidelity check, moves the base and swaps the tree in.
  4. Convert the comments upstream brought: `convention_check.py` counts them, `apply_mechanical.py` does the mechanical layer and one swarm slice does the rest, proven by `logic_diff.py`.
  5. Write the READMEs of folders whose files changed again.
  6. `bash scripts/fork.sh build`, then quit Skilled Transcriber and `bash scripts/fork.sh install`, then commit.
- **What stays manual.** Resolving conflict hunks. Upstream documents and scripts that mention a file in a way the rewrite cannot see. A new upstream target in `Package.swift`, which needs its README and its `exclude` entry. An upstream change to a vendored file whose license line moved.
- **Three `repin` runs of this phase.** To the current base: `bash scripts/fork.sh repin v0.8.6` prints `Already at v0.8.6.` On a dirty tree: one byte appended to a file under `transcriber-app/` and restored afterwards, exit 2. In a scratch copy of this repository, with `TRANSCRIBER_FORK_CACHE` set to a scratch folder: `repin v0.8.5`, which merges backwards and is run only to see the rehearsal, the report and the exit code. The copy is deleted afterwards. The real tree never takes a merge in this phase.
- **Tool authorship.** Each file is written in a scratch git folder outside every checkout. The test writer gets the Design Contract and not the tool. The orchestrator copies the files in after the tests pass.
- **Rollback.** Before the commit: `git restore -- scripts/fork.sh transcriber-app/fork/README.md transcriber-app/fork/conversion/README.md USER-GUIDE.md references` and delete the two new files. After the commit: on the operator's go-ahead `git revert --no-edit "$(cat scratch/commit.txt)"`, which brings back the refusing `repin` of phase 014.
- **No install.** The phase ends at the staged build.
- **Catalog and playbook after an update.** The procedure ends with `python3 -I transcriber-app/fork/conversion/check_catalog_anchors.py --catalog transcriber-app/feature-catalog --root transcriber-app`. Each entry it names is repaired by a slice. A new upstream feature gets a catalog entry and a scenario, and `python3 -I transcriber-app/fork/conversion/check_playbook_scenarios.py` must end with `violations=0` again.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 1 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 1 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 1 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 1 |

**Which route does which slice.** `codex` writes `upstream_merge.py`. `vibe` writes its tests from the contract alone. `go` writes `cmd_repin` in a scratch copy of the script. `devin` reads the script edit against the contract, read-only. Work units: 3 scratch files.

**Who orchestrates.** One orchestrating session, the model the operator named for planning and orchestration. It owns the slice plan, every check, every merge, `land` and the report. It delegates edits and read-only hunts. It never delegates a judgement about scope.

**How a handback is verified.** The rule file says in section 5: "Do not read the exit status as the verdict." For every slice the orchestrator reads the completion mark of the route, then `git -C "$W/<slice>" status --porcelain` for files outside the list, then the diff, then the check of the phase: `slice_check` for code, the validator and the name check for documents. A worker's own claim of success counts for nothing.

**Retry and reassignment.** Section 5 again: "Re-dispatch with the brief corrected for what the failure revealed, or record the failure as the finding". A slice that fails its check is reset and dispatched once more on another route, with the checker's lines in the brief. A second failure is recorded: code files keep the mechanical layer only, and a document is written by the orchestrator in its short form. When a route runs out of quota or stalls, its open slices go back into the queue and the other DeepSeek routes take them in turn, in the order `go`, `vibe`, `devin`. A route counts as out when it prints `402`, prints `429` twice or writes nothing to `stdout.log` for ten minutes, since `opencode` retries a `429` without a word. That worker is stopped by its own PID. When all three DeepSeek routes are out the phase stops and reports. `codex` takes an overflow slice only under the review rule below. The LLM Gateway is never used.

**Codex and prose.** Any comment, README, catalog entry or scenario text that `codex` wrote is read by a worker on a DeepSeek route, read-only, before the slice is merged. Its findings go back into one corrected dispatch. Every Codex dispatch passes `-c service_tier="fast"`.

**Parallelism on this Mac.** Up to 20 workers may run at once, by the operator's word of 2026-12-06. Workers only read and edit text, so they are cheap here. The slice checks are Python and run up to 8 at once. A whole-list `swift test` and a release build are heavy and share `$C/src` and `$C/spm`, so exactly one of them runs at a time, always by the orchestrator, never while another fork command runs. No route has a documented rate limit, so the wave size is a starting value: the first wave of a phase starts half its workers, and the rest follow when no route reports a limit in the first five minutes.

**Never delegated.** Commits, pushes, installs, `bash scripts/fork.sh` in any form, `land`, the gate, the build, the delta check, the review verdict and every decision that is the operator's. Section 7 of the rule file: "The delegate inherits your frozen scope and cannot widen it." and "Widening scope is the operator's call, and delegating did not transfer that." 

**Dispatch shapes, one per route.** `$SLICE` is the slice id, `$PROMPT_FILE` holds the brief and `$RUN` is a fresh folder from `mktemp -d` outside every checkout. Every dispatch reads `</dev/null`, runs in the background and has its PID and run folder written to `scratch/dispatch.tsv`.

Route `go`, DeepSeek V4.1 Flash at max through `cli-opencode` on opencode-go:

```bash
cd "$W/$SLICE" && PWD="$W/$SLICE" SYSTEM_SPEC_GATE_ENFORCE=0 AI_SESSION_CHILD=1 opencode run --standalone -m 'opencode-go/deepseek-v4.1-flash#max' --format json "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `vibe`, the same model through `cli-mistral-vibe`:

```bash
R="$(dirname "$(cd .vibe && pwd -P)")"
mkdir -p "$RUN/.vibe-home" && cp "$R/.vibe/config.toml" "$RUN/.vibe-home/config.toml" && cd "$RUN" && node "$R/.vibe/plugins/repo-guards/render-home-hooks.cjs" "$RUN/.vibe-home" && MISTRAL_API_KEY="$(/usr/bin/security find-generic-password -s ai.mistral.vibe -a MISTRAL_API_KEY -w)" AI_SESSION_CHILD=1 VIBE_HOME="$RUN/.vibe-home" vibe -p "$(cat "$PROMPT_FILE")" --model deepseek-flash --add-dir "$W/$SLICE" --output-dir "$RUN/out" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `devin`, the same model through `cli-devin`:

```bash
cd "$W/$SLICE" && AI_SESSION_CHILD=1 SYSTEM_SPEC_GATE_ENFORCE=0 devin -p --model deepseek-v4-1-flash-1017-max --permission-mode accept-edits --respect-workspace-trust false -- "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

Route `codex`, `gpt-6-luna` at xhigh on the fast service tier through `cli-codex`:

```bash
codex exec --model gpt-6-luna -c model_reasoning_effort="xhigh" -c service_tier="fast" -c approval_policy=never --sandbox workspace-write -C "$W/$SLICE" --skip-git-repo-check --json -o "$RUN/last.txt" "$(cat "$PROMPT_FILE")" </dev/null > "$RUN/stdout.log" 2> "$RUN/stderr.log"
```

What was run on 2026-12-06 and what was only read:

- `go` and `vibe`: a read-only canary and a one-line edit in a throwaway git folder each. Both finished.
- `devin`: `devin 3000.16.16`. A read-only canary with `--permission-mode auto` exited 0 and replied `CANARY-DEVIN-OK`. `devin models list` shows `deepseek-v4-1-flash-1017-max`. The max thinking tier is part of that id. The edit shape above, with `accept-edits`, was read from the skill and not run. The skill warns that this mode can exit 0 having written nothing.
- `codex`: `codex-cli 0.174.0`. A read-only canary exited 0 and replied `CANARY-CODEX-OK`, and its session record shows `gpt-6-luna`, effort `xhigh` and service tier `priority`, which is the fast tier. The CLI lists two models named Luna, `gpt-6-luna` and `gpt-5.6-luna`. The skill pins the first, and which one the operator means is question N1 of `../spec.md`. The `workspace-write` shape above was read and not run. Codex cannot be kept from the shell. Its sandbox limits where it writes.
- Before `devin` or `codex` joins a wave, phase 013 runs one edit canary on each in a throwaway git folder. A route that fails it stays out and its share goes to the others.

Completion marks: `go` exits 0 and the last `step_finish` event reads `reason` `stop`. `vibe` records `exit_code` 0 and `outcome` `finished` in `$RUN/out/export.json`. `devin` exits after one turn. `codex` exits and emits `turn.completed`. For every route the exit status is not the verdict: the orchestrator reads the diff of the slice.

**The brief.** Every worker prompt has these parts in this order, as `.skilled/repo-rules/delegation-and-orchestration.md` section 3 asks: "the files and symbols to read, with paths", "the constraint that must hold" and "the format of the return".

1. The child preamble of `.skilled/skills/cli-external-orchestration/shared/references/child-dispatch-preamble.md`, with the slice worktree as the repository root.
2. A role block of six lines. It says: you work in a throwaway copy of a Swift app, you change no logic, you run no shell command and you ignore the build instructions of that copy's own `AGENTS.md`. This replaces the inlined agent persona. The reason is declared here as the skill asks: the task is a mechanical conversion in a throwaway copy outside this repository.
3. The task text: what to change and what a finished file looks like.
4. The file list of the slice under the literal heading `ALLOWED WRITE PATHS`. Section 2.2 of the rule file: "Bind the write authority. Say where the delegate may write before it starts."
5. The convention rules, named by path and inlined whole, because the worker sees only its slice worktree: `transcriber-app/fork/code-conventions.md` for code, or the sk-doc template of the phase for documents.
6. The verify command the orchestrator will run on the handback, so the worker knows the bar: the `slice_check` line or the validator line of the phase. The worker does not run it.
7. The literal heading `BANNED OPERATIONS` with: shell commands, renames, new files outside the list, deleted files, moved declarations, changed code tokens, changed string literals, changed license or attribution lines, commits, pushes and network calls.
8. The return format: the list of files read, the list of files changed and the single word DONE. The brief holds no preferred conclusion and no private data.

**Short deep review.** Before the commit question the phase gets one fan-out review in `specs/system/013-phase-reviews`, as the earlier phases did: two lineages with three iterations each, in a new `review/013-phase-reviews-pt-<NN>` part. The lineages are `cli-opencode` on `opencode-go/deepseek-v4.1-flash` at max and `cli-mistral-vibe` on `deepseek-flash`. The config line is `{"executors":[{"kind":"cli-opencode","model":"opencode-go/deepseek-v4.1-flash","reasoningEffort":"max","iterations":3,"count":1,"label":"go"},{"kind":"cli-mistral-vibe","model":"deepseek-flash","iterations":3,"count":1,"label":"vibe"}],"concurrency":2}`. Earlier reviews ran `cli-pi` on the LLM Gateway as the first lineage. The operator ruled that route out for this work, so the first lineage moves to `cli-opencode`. The review reads the landed diff of the phase, `git diff HEAD -- transcriber-app scripts/fork.sh` before the commit, and changes no file. Its focus is a logic change by accident, a lost license or attribution line, a comment that now says something the code does not do and a file a worker skipped. A diff of this size is reviewed by sample: every file the checker printed a warning for, every file with a license line and one file in ten picked with a fixed seed.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `fork.sh` `cmd_repin` | Refuses with exit 2 since phase 014 | new body: rehearsed three-way merge | The three `repin` runs of the Design Contract |
| `fork.sh` `swap_tree` | Removed in phase 014 | back, as it was at commit `dce2325` | `diff <(git show dce2325:scripts/fork.sh | sed -n '/^swap_tree() {/,/^}/p') <(sed -n '/^swap_tree() {/,/^}/p' scripts/fork.sh)` prints nothing |
| `fork.sh` `cmd_build`, `verify_app`, `verify_markers`, `cmd_install` | Build, check and install | unchanged | The byte check against the commit before |
| `transcriber-app/fork/UPSTREAM.json` | Names the upstream base | unchanged in this phase. `repin` moves `tag` and `commit` at an update | `git diff --quiet HEAD -- transcriber-app/fork/UPSTREAM.json` exits 0 |
| `transcriber-app/fork/conversion/renames.json` and `fork-delta.txt` | The map and the allowed differences | read by the tool, unchanged in this phase | `git diff --quiet HEAD -- transcriber-app/fork/conversion/renames.json transcriber-app/fork/conversion/fork-delta.txt` exits 0 |
| The app tree | The source of the fork | unchanged | `git status --short -- transcriber-app/native transcriber-app/scripts | wc -l` prints 0 |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup confirms the map and the delta and records the gate baseline. Implementation builds the tool and its tests, writes the new `cmd_repin` and the README procedure. Verification runs the tests, the three `repin` runs, the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The tool is tested with `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` on synthetic repositories. The command is tested with three runs, one of them in a scratch copy of the repository. The script edit is covered by `shellcheck`, the gate and the release build.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | One test per file kind, the fidelity check and the write boundary | `unittest`, temporary git folders |
| Behavior | `repin` to the base, on a dirty tree and into a conflict in a scratch copy | `bash scripts/fork.sh` |
| Static | The edited script and six untouched functions | `bash -n`, `shellcheck`, the byte check |
| Regression | The whole filter list from the tree | Swift Testing |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phases 013 to 015: tools, model and rename map | Internal | Planned | The phase cannot start |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| Network access to `github.com/the upstream project` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: A test cannot be made to pass, a `repin` run changes a file it should not or the review finds a path that can damage the tree.
- **Procedure**: Before the commit: `git restore -- scripts/fork.sh transcriber-app/fork/README.md transcriber-app/fork/conversion/README.md USER-GUIDE.md references` and delete `upstream_merge.py` and `test_upstream_merge.py`. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then `bash scripts/fork.sh build`. The fork then has the refusing `repin` of phase 014 and the hand procedure again. Nothing was installed by this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 024 for commit order and phases 013 to 015 for the tools, the model and the map | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 026, which drills this tool |
<!-- /ANCHOR:phase-deps -->

---
