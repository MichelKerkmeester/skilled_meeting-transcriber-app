---
title: "Implementation Plan: Phase 14: fork-model-switch"
description: "Prove one last time that the tree equals the tag plus the patches, record the fork's logic delta, change `fork.sh` so nothing can regenerate the tree and rewrite the fork README for the new model."
trigger_phrases:
  - "fork model switch plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 14: fork-model-switch

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | bash for `scripts/fork.sh`, JSON for the pin file, Python 3 for `logic_diff.py`, Markdown for the README |
| **Framework** | `shellcheck`, `logic_diff.py` in folder mode, `cli-opencode` and `cli-mistral-vibe` as executors |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | `bash -n` and `shellcheck` for the script, a refusal run, a status run, the whole filter list and the release build |

### Overview
First prove where the fork stands: a fresh clone of the tag with the patches equals the tree. Record the commit. Write the fork's logic delta against the upstream base to a file. Then change `fork.sh` so that nothing regenerates the tree, add the model to the pin file and rewrite the README. Last, show that the build still passes with its `ok` line unchanged.

### Carried Artifact
- **Artifact**: one commit on `main` with `scripts/fork.sh`, the pin file, two fork-layer files and the docs. No patch is saved
- **Size estimate**: S. About 110 lines of shell removed, about 25 changed, one README rewritten
- **Model**: this commit is the switch. Before it the patch model holds. After it the tree is the source

### Unknowns
- Whether every file a patch names shows up in `fork-delta.txt`. A patch that changes only comments or only a document does not, and the cross-check lists such files.
- Whether upstream's `LocalVQE` build script writes into the tree copy in a way `delta_check` would see. It compares code files only and the build runs in the cache, so it should not.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/013-code-conventions/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`
- [ ] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing
- [ ] The merge spike of phase 013 was reported to the operator

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing
- [ ] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Prove the starting point, record what the old model knew, then remove the old path

### Key Components
- **Provenance check**: the last run of the patch model. It shows that the tree is exactly the tag plus the patches.
- **`fork-delta.txt`**: what the patches used to say, in a form that survives renames and comment edits.
- **`UPSTREAM.json`**: `tag` and `commit` now name the upstream base, the release the tree last took in. A later upstream update needs it as the base of every three-way merge.
- **`fork.sh`**: four commands as before. `repin` refuses until phase 025.
- **The patches**: deleted in phase 014 and kept in git history as the record of the feature changes against `v0.8.6`, with the names the files had then.

### Data Flow
Provenance check, then delta file, then `fork.sh`, then pin file, then README, then refusal run, then gate and build, then the commit.

### Design Contract

The names and the wording below are binding.

- **The model, in the words the README uses.** `transcriber-app/` is the source of the fork and is edited directly. Every change is a commit on `main`. `transcriber-app/fork/UPSTREAM.json` names the upstream release the tree last took in. The patches in `transcriber-app/fork/patches/` are deleted in phase 014 and kept in git history as the record of the feature changes made before the switch. Nothing applies them and nobody edits them.
- **Provenance check.** In a scratch folder under `$C`: clone the pinned tag, apply `transcriber-app/fork/patches/*.patch` in sorted order with `git apply --3way`, delete the paths of the `remove` list and compare with `diff -rq -x .git -x fork <clone> transcriber-app`. It must print nothing. `scratch/provenance.txt` records the output, the date and `git rev-parse HEAD` of this repository.
- **`UPSTREAM.json`.** Three keys are added: `"model": "source-tree"`, `"source_since": "<date of this phase>"` and `"last_generated_commit": "<the commit id from the provenance check>"`. `repository`, `tag`, `commit`, `pinned_on` and `remove` keep their values. `pin_get` reads keys by name, so the new ones break nothing.
- **`fork-delta.txt`.** `upstream_base && python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir transcriber-app --renames "$K/renames.json" --write "$K/fork-delta.txt"`. One upstream path per line, with `only-new` lines for the files the fork added. Cross-check: the code files in the `diff --git` lines of the patches and the files of the list must be the same set, and each exception is written into `scratch/provenance.txt` with its reason.
- **`renames.json`.** `{}` in this phase.
- **`scripts/fork.sh`, the changes this model forces.** Nothing else in the script changes.
  1. The header comment. `Edit a patch, never the tree` goes. The new text says that `transcriber-app/` is the source of the fork, that `UPSTREAM.json` names the upstream release it was last merged with and that the patch files were deleted and live in git history.
  2. `cmd_repin`. Its body is replaced by one refusal with exit 2: `the tree is the source of the fork. Rebuilding it from upstream and the patches would delete every change made since. To take an upstream release, see transcriber-app/fork/README.md section 4.` The old body would regenerate the tree and destroy the conversion, so it cannot stay. Phase 025 gives `repin` its new body, a three-way merge.
  3. `swap_tree`. Removed, because only the old `repin` called it. Phase 025 adds what the new one needs.
  4. `cmd_status`. The first line becomes `base      <tag> (<commit>), tree is the source, <n> fork feature marker(s), <m> removed path(s)`, where `<n>` is the number of keys of `markers.json`. The line for a newer release becomes `upstream  <tag> available: see transcriber-app/fork/README.md section 4`.
  5. `verify_markers`. The check is unchanged. Two messages change their wording from `patch` to `fork feature`: the empty-map message and the missing-marker message.
  6. The comment above `TEST_FILTERS` and the comment above `MARKERS_FILE` say `change` and `fork feature` where they said `patch`.
  7. The usage line and the exit code list in the header say what `repin` does now.
  8. `PATCH_DIR` and `patch_files` are removed. After changes 2 to 4 nothing calls them: the old `repin` and the old status line were their only readers.
  9. The comment inside `verify_markers` that says an entry counts `whether or not its patch sits in the folder` says that the built app is the evidence for each fork feature.
- **The patch folder is deleted in this phase.** The operator answered on 2026-12-06: `Delete the old patches`. `git rm -r transcriber-app/fork/patches` runs after the provenance check and the cross-check of the delta file, since both read the patches one last time. The number of patch files is read at run time. It was 14 on 2026-12-06, and the dictionary corpora that land before phase 013 add more. The commit before this phase's commit is the last one that holds the files. Its id goes into `UPSTREAM.json` as `patches_last_commit`, and `git show <id>:transcriber-app/fork/patches/<name>` prints any of them.
- **`transcriber-app/fork/features.tsv`.** Written before the deletion, one row per patch file, in file order, with three tab-separated columns: `name`, `number` and `kind`. `name` is the patch file name without its number and without `.patch`, so `0003-harden-meeting-hook-runner.patch` gives `harden-meeting-hook-runner`. `number` is the old four-digit number, kept as a historical id. `kind` is `feature`, `docs` or `tests`. It is the list of what the fork carries. The fork README shows it as its feature table, and a change that lands after this phase adds its own row with `-` as number.
- **`markers.json` is keyed by feature name.** Each key loses its number and its `.patch` ending by the same rule, and each literal stays byte for byte. The rewrite is one `python3` command, and a second one proves that the list of literals is identical to the one of the commit before and that every key is a `name` of `features.tsv`. `verify_markers` reads a name and a literal from the file and never looked at the patch folder, so its code does not change: for every key it still requires the literal in a file of the built app's `Contents/MacOS/`, and the build still ends with `fork markers`. A patch that only adds tests or docs has no marker, as before.
- **What stays byte-identical in `fork.sh`.** `sync_build_src`, `run_tests`, `verify_app`, `cmd_build` and `cmd_install`, and the `ok` line of the build: `signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers`.
- **What the build's checks mean now.** Signature, bundle id, empty update feed, LocalVQE runtime and fork settings read the built app and never read a patch, so their meaning is unchanged. The marker check proved that each patch landed in the binary. It now proves that each fork feature is still in the binary, which is the same test on the same literals and matters most after an upstream merge. The keys of `markers.json` are feature names: the patch file name without its number and its ending. The literals are unchanged.
- **The equal check for what is lost.** Under the patch model the patches said what the fork changes. `transcriber-app/fork/conversion/fork-delta.txt` takes that place: the code files whose logic differs from the upstream base, written by `logic_diff.py` in folder mode. `delta_check` compares the tree with it at any time, through the rename map, and comments do not show in it.
- **README.** Section 1 states the model. Section 2 lists the pin file, the fork features as a table, `markers.json`, `settings.json`, `code-conventions.md` and the tool folder. A new change table follows it, one line per phase from this one on: the phase, what changed and the proof. Section 3 says what each command does now. Section 4 becomes `TAKING AN UPSTREAM RELEASE` and holds the hand procedure: for each file upstream changed between the base tag and the new tag, run `git merge-file` with the tree file, the base file and the new file, resolve what conflicts, run the gate and the build, then move `tag` and `commit` in the pin file. Section 6 drops the sentence that a path dropped by hand comes back.
- **Refusal run.** `bash scripts/fork.sh repin latest; echo "exit=$?"` prints the refusal and `exit=2`. `git status --short` prints the same lines before and after.
- **Byte check of the untouched functions.** For each of `sync_build_src`, `run_tests`, `verify_app`, `cmd_build` and `cmd_install`: the text of the function in the working file equals the text in `HEAD`, compared with `sed -n '/^<name>() {/,/^}/p'` on both.
- **Rollback.** Before the commit: `git restore -- scripts/fork.sh transcriber-app/fork/UPSTREAM.json transcriber-app/fork/README.md references/system-map.md` and delete the two new files. After the commit: on the operator's go-ahead `git revert --no-edit "$(cat scratch/commit.txt)"`. A revert brings the old `repin` back, which is safe only while no later phase has landed, because the tree then still equals the tag plus the patches.
- **No install.** The phase ends at the staged build.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 1 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 1 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 0 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 1 |

**Which route does which slice.** `codex` makes the nine changes in a scratch copy of `fork.sh`. `go` reads that edit against the contract, read-only. `vibe` writes the README sections. Each works in a scratch git folder that holds one file. Work units: 2 scratch files.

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
| `fork.sh` `cmd_repin` and `swap_tree` | Rebuild the tree from the tag and the patches and swap it in | `cmd_repin` refuses with exit 2, `swap_tree` is removed | `sed -n '/^cmd_repin() {/,/^}/p' scripts/fork.sh | grep -c 'swap_tree\|git archive\|apply --3way'` prints 0 |
| `fork.sh` `cmd_status` | Prints the pin, the patch count, the newest release and the installed app | wording of two lines changes | `bash scripts/fork.sh status | head -n 1 | grep -c 'tree is the source'` prints 1 |
| `fork.sh` `cmd_build` and `verify_app` | Build to the staging folder and check signature, bundle id, update feed, LocalVQE, settings and markers | unchanged | The byte check of the Design Contract and the `ok` line |
| `fork.sh` `cmd_install` | Replaces the installed app after dated backups and adds the fork settings | unchanged | The byte check of the Design Contract. No agent runs it |
| `transcriber-app/fork/patches/` | The patch files, applied by the old `repin` | deleted after the last proof, kept in git history | `test ! -e transcriber-app/fork/patches` and the reader search of the tasks |
| The docs of phases 001 to 012 and packet 007 | Name patch files by path | unchanged, as history | `../spec.md` says the paths are historical and names the commit key `patches_last_commit` |
| `transcriber-app/fork/markers.json` | Maps a patch file name to a literal only that patch adds | keys become feature names, literals unchanged | The literal comparison prints nothing and the build ends with `fork markers` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup proves that the tree equals the tag plus the patches and records the gate baseline. Implementation writes the delta file, changes `fork.sh` and the pin file and rewrites the README. Verification runs the refusal, the status, the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The script is checked with `bash -n`, `shellcheck`, a refusal run and a status run. The app is checked with `gate "$(gate_list)"` and the release build, which must end with the unchanged `ok` line.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Provenance | The tree against a fresh clone with the patches | `git apply --3way`, `diff -rq` |
| Static | The edited script | `bash -n`, `shellcheck`, the byte check of five functions |
| Behavior | `repin` refuses and `status` prints the new first line | `bash scripts/fork.sh` |
| Regression | The whole filter list from the tree | Swift Testing |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 013 tools, `logic_diff.py` in folder mode | Internal | Planned | The delta file cannot be written and the phase stops |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| Network access to `github.com/the upstream project` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The provenance check prints a difference, the build fails after the edit or the review finds that `fork.sh` can still regenerate the tree.
- **Procedure**: Before the commit: `git restore -- scripts/fork.sh transcriber-app/fork/UPSTREAM.json transcriber-app/fork/README.md references/system-map.md references/history-and-open-items.md` and delete `transcriber-app/fork/conversion/fork-delta.txt` and `renames.json`. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then `bash scripts/fork.sh build`. The revert restores the patch model and its `repin`, and it is safe only while no later phase has landed. Nothing was installed by this phase. A revert brings the patch folder and the old marker keys back, since both are in the reverted commit.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 013 for the tools and the spike | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 015 and every phase after it |
<!-- /ANCHOR:phase-deps -->

---
