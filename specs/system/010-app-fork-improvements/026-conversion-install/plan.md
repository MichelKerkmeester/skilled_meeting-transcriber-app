---
title: "Implementation Plan: Phase 26: conversion-install"
description: "Compare the converted tree with the last generated one in one pass, run the full test suite against its baseline, run the merge tool against upstream `main` in a scratch copy with three timed conflict fixes and hand the install to the operator."
trigger_phrases:
  - "conversion install plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 26: conversion-install

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, Python 3 for the tools, bash for `scripts/fork.sh`, git for the upstream clone |
| **Framework** | The tools of the fork layer, `upstream_merge.py` on a scratch copy for the drill |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | The whole filter list, the full unfiltered `swift test` against its baseline and the release build |

### Overview
Compare the tree with the last generated commit in one pass. Run the delta check and the convention check over everything. Run the full test suite and compare it with the baseline. Copy the tree to a scratch folder and run the merge tool against upstream `main` there. Sort the conflicts by kind and time the fix of three. Write the numbers down. Hand the install to the operator.

### Carried Artifact
- **Artifact**: one commit on `main` with the README and the timeline. No patch is saved
- **Checks**: every commit from phase 015 to phase 021 as one change
- **The app tree**: unchanged in this phase

### Unknowns
- How many conflicts the real conversion gives against upstream `main`. The simulation said 39 files and 67 hunks, without the swarm's comment rewrites.
- The minutes to fix a comment-only conflict and a feature conflict.
- Whether upstream `main` moved since 2026-12-06. The drill records the commit it ran against.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/025-upstream-update/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`, and phase 029 is committed: `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/029-app-intents-build/scratch/commit.txt)" HEAD && echo prev29-ok` prints `prev29-ok`. Evidence: tasks.md T001 records `prev-ok`, `prev29-ok` and 0 status lines on 2026-12-09. The 2026-12-17 fresh-history rewrite orphaned the old commit ids, so the command cannot re-run in this clone
- [x] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`. Evidence: implementation-summary.md Verification records 318 tool tests `OK` on 2026-12-09. The conversion tools were retired by 076-retire-upstream-repin, so the command cannot re-run at HEAD
- [x] `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Evidence: tasks.md T001 records 0 status lines on 2026-12-09

### Definition of Done
- [ ] All acceptance criteria met. Open at the recB head: AC-007 and AC-009 are Deferred to the operator (install point E, the user check, the 46-scenario sample). Every other row is Met or Superseded by ADR-001
- [x] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`. Evidence: tasks.md T014 records 906 tests in 43 suites passed, `gate exit=0` on 2026-12-09
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`. Evidence: tasks.md T015 records `build exit=0` and the `ok` line on 2026-12-09
- [x] Docs updated (spec/plan/tasks). Evidence: this closure of 2026-12-18 in the recB lane updates spec.md, plan.md, tasks.md, goal.md, acceptance-criteria.md and implementation-summary.md
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Prove the whole, drill the hard path on real input, then install

### Key Components
- **Whole-app comparison**: `logic_diff.py` in repository mode from `last_generated_commit` to `HEAD`, with the rename map.
- **`delta_check`**: the tree against the upstream base.
- **Drill**: `upstream_merge.py` on a scratch copy against upstream `main`, with three timed fixes.
- **Fork README section 4**: where the measured cost lives from now on.

### Data Flow
Whole-app comparison, then delta and convention checks, then full test delta, then drill, then README, then install.

### Design Contract

The names and the wording below are binding.

- **Whole-app comparison.** The base is `last_generated_commit` of `UPSTREAM.json`, the commit at which the tree still equalled the tag plus the patches. `python3 -I "$K/logic_diff.py" --repo "$PWD" --base <that commit> --head HEAD --path transcriber-app/native --path transcriber-app/scripts --renames "$K/renames.json"` must name only the two manifests. The tool prints each under its path at the base, `native/TranscriberNative/Package.swift` and `native/AIElementsSwift/Package.swift`. In the tree they are `native/Package.swift` and `native/ai-elements-swift/Package.swift`. Their differing lines must be `exclude` entries, in the first the eleven test file names of the `sources:` list and in the second the two `path:` arguments that phase 028 adds. `scratch/whole-app.txt` holds the last line and the two file names.
- **Delta and coverage.** `delta_check | tail -n 1` prints `delta=same`. `python3 -I "$K/convention_check.py" transcriber-app | tail -n 1` prints `violations=0`. The file also lists every path that a phase left with the mechanical layer only, read from the `slices.tsv` of phases 016 to 020.
- **Names.** `git ls-files 'transcriber-app/*.swift' | sed 's#.*/##' | grep -vxE 'main\.swift|Package\.swift' | grep -c '[A-Z_]'` prints 0 and `python3 -I "$K/kebab_names.py" refs "$K/renames.json" . | grep -vc 'fork/patches/\|history-and-open-items.md'` prints 0.
- **Full test delta.** One `swift test` with no filter, as in phase 013. `scratch/whole-app.txt` holds its result line and the list of tests that fail here and passed there. That list must be empty.
- **Drill.** In a scratch folder from `mktemp -d`, outside every checkout: a shallow clone of upstream at the base tag with `main` fetched, and a copy of `transcriber-app/` made with `rsync`. Then `python3 -I "$K/upstream_merge.py" --upstream <clone> --base v0.8.6 --target FETCH_HEAD --tree <copy> --renames <a copy of the map> --report <scratch>/report.txt`. `scratch/repin-drill.txt` records the upstream commit, the tool's last line and the report.
- **Conflict kinds.** Each conflicted file is sorted into one of three kinds by reading its hunks: `comment`, where the fork side of every hunk differs from the base in comments only, `feature`, where a hunk touches a line of `fork-delta.txt` logic, and `other`. The counts go into the file, next to the simulation's 39 files and 67 hunks.
- **Three timed fixes.** One file of kind `comment`, one of kind `feature` and one test file. One worker each, in a scratch git folder that holds the conflicted file, the base version and upstream's version. The worker resolves the markers. The orchestrator checks that no marker line is left and that `logic_diff.py` finds no logic difference from upstream's version for the `comment` file. The minutes per file go into the record. The drill resolves no other conflict.
- **Cost text for the fork README.** The number of files upstream changed, the number the tool merged with no conflict, the conflicted files by kind, the minutes per kind and the estimate that follows for a whole update. It says plainly what the conversion and the renames add over the feature conflicts the fork had before.
- **Discard.** The scratch folder is deleted. `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git diff --quiet HEAD -- transcriber-app/fork/UPSTREAM.json transcriber-app/fork/conversion/renames.json transcriber-app/fork/conversion/fork-delta.txt` exits 0.
- **Install point E.** The operator quits Skilled Transcriber and runs `bash scripts/fork.sh install`. No agent runs it. The undo line returns to the state of install D, because the conversion adds no setting and no data.
- **Timeline.** One dated line with the measured cost.
- **Proof without patch files.** The whole-app task also runs `test ! -e transcriber-app/fork/patches` and the reader search of phase 014 again, so a later phase cannot have brought a reader back.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 1 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 1 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 1 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Which route does which slice.** One conflicted file per DeepSeek worker, in a scratch git folder. Work units: 3 drill files.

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
| `transcriber-app/` as a whole | The converted, renamed tree | unchanged, compared with the last generated commit | The whole-app comparison names two manifests only |
| `upstream_merge.py` | The merge tool of phase 025, tested on synthetic repositories | run on a scratch copy against upstream `main` | Its last line is in `scratch/repin-drill.txt` |
| `fork.sh repin` | Rehearses, merges, checks and swaps | not called by the drill | `git diff --quiet HEAD -- scripts/fork.sh` exits 0 |
| `transcriber-app/fork/README.md` section 4 | States the update procedure | gains the measured cost | `grep -c 'measured' transcriber-app/fork/README.md` prints 1 or more |
| `/Applications/Skilled Transcriber.app` | The installed fork build of install D | replaced by the operator at install E | `bash scripts/fork.sh status` prints `fork build` |
| `~/Library/Caches/transcriber-fork` | The shared cache of every fork command | not used by the drill | The drill works in a folder from `mktemp -d` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup confirms the commits of every phase before. Implementation runs the whole-app comparison, the full test delta and the drill and writes the cost down. Verification runs the whole list, `bash scripts/fork.sh build` and the short deep review, then the operator installs. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Three runs count: `gate "$(gate_list)"` from the tree, the full unfiltered `swift test` compared with its baseline and `bash scripts/fork.sh build`.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Proof | The whole conversion, the last generated commit against `HEAD` | `logic_diff.py` with `--renames` |
| Proof | The tree against the upstream base | `delta_check` |
| Regression | The whole filter list and the full unfiltered suite against its baseline | Swift Testing |
| Drill | The merge tool against upstream `main` and three timed fixes | `upstream_merge.py`, the three DeepSeek routes |
| Manual | Start, one dictation and one recorded meeting after install point E | Skilled Transcriber |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Skilled Transcriber closed for `fork.sh install` | Internal | Operator step | The install refuses with exit 2 and the user check waits |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| Network access to `github.com/the upstream project` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The installed app misbehaves, or the operator judges the measured cost of an upstream update too high.
- **Procedure**: For the install: the operator quits Skilled Transcriber and the session runs the undo line of `scratch/install-E.txt`, which restores the dated app backup and the config backup. For the conversion as a whole: on the operator's go-ahead revert the commits newest first with `git revert --no-edit`, from phase 021 down to the two commits of phase 015, then run the gate and `bash scripts/fork.sh build`. The ids are in each phase's `scratch/commit.txt`. The source-tree model of phase 014, the tools of phase 013 and the merge of phase 025 can stay.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 025 for the merge tool and every phase before it for its commit | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Install point E |
<!-- /ANCHOR:phase-deps -->

---
