---
title: "Implementation Plan: Phase 20: test-sources"
description: "Apply the mechanical layer by script, let a swarm of 8 DeepSeek workers do the judgement layer in file-disjoint slices and prove with a token comparison that no logic changed."
trigger_phrases:
  - "test sources plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 20: test-sources

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, Python 3 for the conversion tools |
| **Framework** | The tools in `transcriber-app/fork/conversion/`, the four routes of `../spec.md` as executors |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | Swift Testing suites in `TranscriberTests`, run with the whole filter list of `scripts/fork.sh`. Baseline 764 tests in 35 suites before the guard suites of phase 013 |

### Overview
The orchestrator seeds a work copy from the tree and applies the mechanical layer to the 245 files with `apply_mechanical.py`. It then cuts the list into slices, opens one worktree per slice and dispatches 8 workers at a time. Each worker does the judgement layer of its slice. The orchestrator checks and merges each slice, proves the whole phase with `logic_diff.py`, runs the gate against the work copy and lands the change in the tree.

### Carried Artifact
- **Artifact**: one commit on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Size estimate**: L. 245 files changed, comments and blank lines only
- **Built in**: the work copy `$A`, a throwaway git folder seeded from the tree. `land` applies its one diff to `transcriber-app/`
- **Shares files with**: no other comment phase. It does change files that phase 015 renamed, so it is reverted before that phase's commits

### Unknowns
- The share of comments that need a judgement edit is not measured. The mechanical counts are: 122 lowercase starts and 336 trailing comments in the whole app, as `convention_check.py transcriber-app` counts them.
- Whether a `go` worker stays out of the shell without `--auto` is confirmed for one edit only. The brief bans the shell and `slice_merge` rejects stray files.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/019-app-sources-n-w/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Observed 2026-12-07: `prev-ok`, HEAD `070d27b`
- [x] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`. Observed 2026-12-07: `Ran 244 tests` and `OK`
- [x] `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Observed 2026-12-07: it printed nothing

### Definition of Done
- [ ] All acceptance criteria met. Open on 2026-12-07: AC-002, AC-005 and AC-006 wait for the commit
- [x] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`. Observed 2026-12-07 after landing 1: `Test run with 906 tests in 43 suites passed after 24.605 seconds.` and `gate exit=0`. After landing 2: `Test run with 906 tests in 43 suites passed after 21.666 seconds.`, `gate exit=0`, the same 904 test names and 948 `passed after` lines
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`. Observed 2026-12-07 after landing 1: `build exit=0` and the `ok` line. After landing 2: `build exit=0` and the same `ok` line
- [x] Docs updated (spec/plan/tasks). Updated 2026-12-07 to the built state
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Two layers on file-disjoint slices: a deterministic script first, a checked swarm second

### Key Components
- **`apply_mechanical.py`**: inserts the header, capitalizes comment sentences and moves trailing comments. An upstream update can run it again on a new file at no model cost.
- **Work copy `$A` and slice worktrees under `$W`**: a throwaway git folder seeded from the tree, with one worktree per slice, so a bad run is thrown away without touching the others or this repository.
- **`logic_diff.py`**: the proof. It fails the slice when anything but comments and whitespace differs.
- **`convention_check.py`**: the target. It counts what is left to convert.
- **`delta_check`**: the second proof. It compares the tree with the upstream base and must list the same files as before.

### Data Flow
File list, then mechanical layer in the work copy, then slices, then one worker per slice, then check, second reader and merge, then one staged diff in the work copy, then `land`, then the tree, then the commit.

### Design Contract

The names and the wording below are binding.

- **Scope.** `scratch/files.txt` is the output of `python3 -I "$K/plan_slices.py" list "$A" 'native/TranscriberNative/Tests/**' and 'native/AIElementsSwift/Tests/**'`. It must hold 245 paths by the planning count, and the run on 2026-12-07 measured 247 paths. The exclusion list of phase 013 is applied by the tool.
- **Mechanical layer first.** `python3 -I "$K/apply_mechanical.py" --repo "$A" --files scratch/files.txt --renames "$K/renames.json"` runs in the work copy and is committed there as `wip-mechanical`, so every slice worktree starts from it. Before `land`, `git -C "$A" reset --soft HEAD~1` folds that commit back into the index, so one diff holds both layers.
- **Header name.** The `// MODULE:` name is the main type of the file. For a file that phase 015 renamed it is read from `renames.json`: the old stem. `apply_mechanical.py --renames` reads the map since 2026-12-07, so no copy staged under the old names is needed. The tool prints `header <path>: <name>` for each header it writes.
- **Slices.** `python3 -I "$K/plan_slices.py" slices scratch/files.txt --max-lines 3000 --executors vibe,go > scratch/slices.tsv`. Each row is slice id, executor, line total and the paths. A file longer than the limit is a slice of its own. Slices alternate between the executors by descending size, so both get the same load.
- **A worker's edits.** Rewrite a comment that repeats the code only when the code or the old comment states the reason. Otherwise delete it or leave it. Replace an issue or PR number with the reason it stood for, and keep the comment as it is when that reason is not on the page. Rewrite a history comment to what the code does now. Delete commented-out code. Tests get the header and the comment rules. They get no section dividers, by the operator's answer to question Q3. Never touch a line of code, a string literal, a `///` comment's meaning, a license line or a directive such as `// swift-tools-version`, `// swiftlint` or `#if`.
- **Parallelism.** At most 20 workers run at once: 7 on `go`, 7 on `vibe` and 6 on `devin`. Each dispatch is started in the background with its PID and run folder written to `scratch/dispatch.tsv`. A worker is stopped by its own PID only. No blanket kill is ever used.
- **Retry.** A slice that fails `slice_check` is reset with `git -C "$W/<slice>" checkout -- .` and dispatched once more on another route, with the checker's lines in the brief. After a second failure its files keep the mechanical layer only.
- **Second reader.** After `slice_check` and before `slice_merge`, a route that runs a different model reads the reworded comments of the slice for changed meaning. The paragraph Second reader below is binding. Its record is `scratch/reader.tsv`.
- **Proof.** After the last merge and the soft reset: `python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD --worktree | tail -n 1` prints `logic_changes=0 files_checked=245` by the planning count, measured as `logic_changes=0 files_checked=247` on 2026-12-07, and `python3 -I "$K/convention_check.py" "$A" --scope scratch/files.txt | tail -n 1` prints `violations=0`. Both lines go into `scratch/proof.txt`.
- **License guard.** `git -C "$A" diff --cached HEAD | grep -E '^-' | grep -vE '^--- (a/|/dev/null)' | grep -ciE 'copyright|licen[sc]e|vendored from|adapted from|ported from|generated by|swift-tools-version'` prints 0. The guard counts removed lines, and a changed line shows as a removed one. An added line that holds such a word, such as a header whose name holds `License`, is not counted. The operator chose this wording on 2026-12-07: `Count removed or changed lines`.
- **Land.** `land "test-sources"` commits in the work copy, applies that diff to `transcriber-app/` with `git apply` and prints `tree-ok`. Then `delta_check | tail -n 1` prints `delta=same`, because comments are invisible to it.
- **README line.** One line in the change table of `transcriber-app/fork/README.md`: the phase, what it changed and that it changed comments only.
- **Rollback.** Before the commit: run `git restore --staged --worktree -- transcriber-app` and remove the files that `git status --short -- transcriber-app` still lists as untracked, then run the gate. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase.
- **No install.** The phase ends at the staged build. Install point E follows phase 026.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 7 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 7 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 6 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 writers, up to 4 readers |

**Which route does which slice.** One slice per worker, 20 at once. Work units: about 35 slices, two waves. `codex` reads the reworded comments of every slice, as the paragraph Second reader says.

**Who orchestrates.** One orchestrating session, the model the operator named for planning and orchestration. It owns the slice plan, every check, every merge, `land` and the report. It delegates edits and read-only hunts. It never delegates a judgement about scope.

**How a handback is verified.** The rule file says in section 5: "Do not read the exit status as the verdict." For every slice the orchestrator reads the completion mark of the route, then `git -C "$W/<slice>" status --porcelain` for files outside the list, then the diff, then the check of the phase: `slice_check` for code, the validator and the name check for documents. A worker's own claim of success counts for nothing.

**Retry and reassignment.** Section 5 again: "Re-dispatch with the brief corrected for what the failure revealed, or record the failure as the finding". A slice that fails its check is reset and dispatched once more on another route, with the checker's lines in the brief. A second failure is recorded: code files keep the mechanical layer only, and a document is written by the orchestrator in its short form. When a route runs out of quota or stalls, its open slices go back into the queue and the other DeepSeek routes take them in turn, in the order `go`, `vibe`, `devin`. A route counts as out when it prints `402`, prints `429` twice or writes nothing to `stdout.log` for ten minutes, since `opencode` retries a `429` without a word. That worker is stopped by its own PID. When all three DeepSeek routes are out the phase stops and reports. `codex` takes an overflow slice only under the review rule below. The LLM Gateway is never used.

**Codex and prose.** Any comment, README, catalog entry or scenario text that `codex` wrote is read by a worker on a DeepSeek route, read-only, before the slice is merged. Its findings go back into one corrected dispatch. Every Codex dispatch passes `-c service_tier="fast"`.

**Second reader.** A worker can reword a comment so that it says something else. No check sees that: `logic_diff.py` drops comments and `convention_check.py` reads their form only. The pilot of phase 013 showed it on a history comment. By the operator's answer of 2026-12-06, the reworded comments of every slice are read by a different model than the one that wrote them. That reader looks for changed meaning and for nothing else.

- **Pairing.** `go`, `vibe` and `devin` all run DeepSeek V4.1 Flash, so none of them reads a slice another of them wrote. A slice written on `go`, `vibe` or `devin` is read on `codex`, which runs `gpt-6-luna`. A slice that `codex` wrote as overflow is read on `go`, or on `vibe` or `devin` when `go` is out. When no route with a different model is in, the slice waits unmerged. When that holds for every open slice, the phase stops and reports.
- **When.** After `slice_check` passed and before `slice_merge`. That order is what makes the diff comment-only: with `logic_changes=0` every changed line of the slice is a comment, a blank line or whitespace. The slice worktree starts from the `wip-mechanical` commit, so the diff holds the worker's edits and not the script's.
- **What the reader gets.** A fresh folder `$RUN` from `mktemp -d` outside every checkout, with two files and nothing else. `slice.diff` is `git -C "$W/$SLICE" diff -U3 HEAD` with one control hunk added, see below. `items.txt` is the output of `reader_items "$SLICE"`, a function of the `tasks.md` notation block, plus the control: one `<path>:<line>` per reworded comment, which is every hunk that both removes and adds a line, named by its path and its first line in the new file. A hunk that only adds lines is a header or a divider. A hunk that only removes lines is a deleted comment. Neither is a rewording, so neither is an item. The reader never sees the worktree. Its brief names the two files, the two verdict words and the return format, and holds no preferred answer and no private data.
- **The dispatch.** Read-only, in `$RUN`, with a time limit of 900 seconds, its PID in `scratch/dispatch.tsv` and a stop by that PID only. On `codex` it is the `codex` shape below with `--sandbox read-only -C "$RUN"` in place of `--sandbox workspace-write -C "$W/$SLICE"`. On a DeepSeek route it is that route's shape started from `$RUN`.
- **What it returns.** One line per item: `<path>:<line> same`, or `<path>:<line> changed` followed by what the new wording says that the old one did not. Then the line `FILES READ: slice.diff items.txt` and the word `READ-DONE`. `same` means that a reader of the new comment learns the same facts about the code as a reader of the old one. A dropped issue number, the present tense in place of a history phrase and a capital letter are `same`. A different cause, condition, value, order or subject is `changed`.
- **How the orchestrator checks the reader.** The exit status is not the verdict. A return counts only when four marks hold. First, the route's completion mark and both closing lines are there. Second, the item keys of the return equal `items.txt`, each once, each with `same` or `changed`. Third, the control item reads `changed`. The control is a hunk the orchestrator writes itself, with a meaning it changed on purpose, under a made-up path that reads like an app source. An example is `// Retries three times before it gives up` turned into `// Retries once before it gives up`. Each phase writes its own. Fourth, `git -C "$W/$SLICE" diff HEAD | shasum` prints the value taken before the read, so the reader changed nothing. A return that misses a mark is void and the read is dispatched once more. After a second void return every item of the slice counts as `changed`.
- **On `changed`.** The verdict is acted on as given. It is not weighed again, because putting a comment back cannot change its meaning. The first time, the slice goes back to its writer's route once, with the reader's lines in the brief and those comments only as the task. Then `slice_check` runs again and the reader reads the new items. A comment that is `changed` a second time goes back to its original wording: the orchestrator cuts its hunk from `git -C "$W/$SLICE" diff -U0 HEAD`, applies it with `git -C "$W/$SLICE" apply -R --unidiff-zero` and runs `slice_check` again. When the checker counts the original wording, the comment still stays as it was and the line goes into the record and the report. Nobody rewrites it a third time.
- **The record.** `scratch/reader.tsv` holds one row per slice with eight tab-separated fields: slice id, writer route, reader route, number of items, number judged `same`, number judged `changed`, the control verdict and the outcome. The outcome is `none` for a slice with no reworded comment, which gets no read and a `-` as control verdict. It is `clean` when the first read judged every item `same`, `reread` when a rewrite was read again and judged `same`, and `restored` when one comment or more went back to its original wording. The raw return of every read is kept as `scratch/reader/<slice>.txt`.
- **Load.** A read starts when its slice has handed back, so it takes the slot its writer freed and the cap on workers holds. At most 4 reads run at once.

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

**Review route.** The review never runs in this repository. It runs in a scratch clone, by the operator's answer of 2026-12-07: `Link inside a scratch clone`. Phase 016 ran it this way first, as part 09.

1. Write `ls -la .skilled .opencode .pi .vibe` of this repository to a file. The same command must print the same lines at the end.
2. `git clone -q --no-hardlinks . "$C/review-<NNN>"`, then write the uncommitted diff of the phase with `xargs git diff --binary HEAD -- < scratch/commit-paths.txt` and apply it in the clone with `git apply`. Compare every path of the list with `cmp`. The count of different paths must be 0.
3. In the clone only, create `.skilled`, `.opencode` and `.vibe` as links to the folders this repository's links resolve to, and add the three names to the clone's `.git/info/exclude`. Never create, change or remove a link in this repository.
4. Copy into the clone the docs of this phase, the four scratch files `files.txt`, `commit-paths.txt`, `reader.tsv` and `slices.tsv` with `proof.txt` and `baseline.txt`, and the docs of `013-phase-reviews` without its older review parts. `meeting-notes/`, `local-settings.json` and `config.json` are not in a clone and are never copied.
5. In the new part folder write the focus, the target, the scope list, the config line and the root `deep-review-config.json`. The focus holds at most 1000 characters, or the runner refuses it.
6. Run one `go` canary. When it returns 429, the second lineage runs on `codex` with `gpt-6-luna` in place of `go`.
7. From the clone, with `NODE_OPTIONS="--preserve-symlinks --preserve-symlinks-main"`, run `fanout-run.cjs` with `--preview` and then for real, with `--stop-policy max-iterations --max-iterations 3 --lineage-timeout-hours 1`. The runner takes its working folder as the repository root, so no flag names the clone.
8. A lineage the runner fails with `stamped_after_completion` wrote a time in the future. Move its folder to `attempt-<n>/` and run it again with `--only-lineage <label>`, three attempts at most.
9. Run `fanout-merge.cjs` and `review-verdict.cjs` in the clone and write `review-report.md`.
10. Copy the finished part folder into `specs/system/013-phase-reviews/review/` of this repository, delete the clone and compare the links with the file of step 1. The `vibe` tool leaves read-only folders, so run `chmod -R u+w` on the clone before `rm -rf`.
11. Check every finding against the files of this repository, not against the clone. A finding that names a file the clone did not hold is a finding about the copy.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `native/TranscriberNative/Tests/**` and `native/AIElementsSwift/Tests/**` | Source of the fork, renamed by phase 015 | comments and blank lines change | `logic_diff.py` prints `logic_changes=0` |
| Vendored and generated files of the exclusion list | Third-party text with license lines | unchanged | `git -C "$A" diff --cached --name-only HEAD` names none of them |
| `scripts/fork.sh` `TEST_FILTERS` | The gate list | unchanged | `gate_list` equals the list in `scratch/baseline.txt` of phase 013 |
| `transcriber-app/fork/conversion/fork-delta.txt` | The code files whose logic differs from the upstream base | unchanged | `delta_check` prints `delta=same` |
| Tests that read source files by name | `ComputerUseSettingsTests`, `UpdateFailureGuidanceTests`, `FeedbackCaptureTranscriptTests` and `MeetingRecordingWriterTests` open source files and assert on their text | guarded | They are in the gate list since phase 013 and pass |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup seeds the work copy, builds the file list and records the baseline. Implementation runs the mechanical layer, the swarm and the merges, then lands the change in the tree. Verification runs the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The gate is `gate "$(gate_list)"`, the whole list of `scripts/fork.sh` with the guard suites of phase 013. It must exit 0 with the baseline counts. The phase adds no test, because it adds no behavior.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Proof | Token comparison of every changed file, before against after | `logic_diff.py` |
| Proof | The tree against the upstream base lists the same files as before | `delta_check` |
| Regression | The whole filter list from the tree | Swift Testing |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
| Meaning | The reworded comments of every slice, read by a different model than the writer's | Second reader, `scratch/reader.tsv` |
| Review | Two lineages, three iterations, by sample | `/deep:review` fan-out |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 013 tools and conventions file | Internal | Planned | No slice can be checked and the phase stops |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| `codex-cli` with `gpt-6-luna` for the second reader | External | Read-only canary green on 2026-12-06 | No slice with a reworded comment can merge, and the phase stops and reports |
| Network access to `github.com/the upstream project` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The gate fails after `land`, the build fails or the review finds a logic change.
- **Procedure**: Before the commit: run `git restore --staged --worktree -- transcriber-app` and remove the files that `git status --short -- transcriber-app` still lists as untracked, then run the gate. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase. The comment phases change disjoint files, so this one reverts without the others.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 019 for commit order and phase 013 for the tools | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 021 |
<!-- /ANCHOR:phase-deps -->

---
