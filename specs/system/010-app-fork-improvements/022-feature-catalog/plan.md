---
title: "Implementation Plan: Phase 22: feature-catalog"
description: "Inventory from code, a file and line checker, about 26 slices of catalog entries on three DeepSeek routes, sk-doc validation and one commit."
trigger_phrases:
  - "feature catalog plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 22: feature-catalog

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown in the sk-doc shapes, Python 3 for the checkers |
| **Framework** | `validate_catalog_package.py` or `validate_document.py` of sk-doc, `check_catalog_anchors.py`, the four routes of `../spec.md` |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | The sk-doc validator and the anchor checker for the documents. `unittest` for the checker. The gate and the release build for the tree |

### Overview
The orchestrator has three workers read the code for features, one per DeepSeek route, and reconciles their lists into one inventory. `codex` writes the checker and a DeepSeek worker writes its tests from the contract alone. The orchestrator cuts the inventory into slices of at most eight entries by category. Each worker writes its entries from the code in its worktree. The orchestrator checks each handback, merges, writes the root file from the entries, lands one diff and runs the gate and the build.

### Carried Artifact
- **Artifact**: one commit on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Size estimate**: L in files, about 179 new files. No code line changes
- **Built in**: the work copy `$A`. `land` applies its one diff to `transcriber-app/`
- **Order in the stack**: after phase 021. It reverts alone, since it adds files nothing else touches

### Unknowns
- The exact feature count. The estimate was about 175. The measured inventory holds 229 entries.
- Whether the sk-doc package validator runs outside a skill folder.
- How many entries need a second pass. The pilot of two slices measures it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/021-readmes-architecture/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `check_catalog_anchors.py` ends with `violations=0`
- [ ] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Inventory first, then fan out by category, then prove every anchor by machine.

### Key Components
- **Inventory**: `scratch/inventory.tsv` with the columns `id`, `category`, `name`, `origin`, `fork_feature`, `anchor_file`.
- **Entries**: one file per row, written by a worker from the code.
- **Root file**: written by the orchestrator from the entries, never by a worker, so no two workers share a file.
- **Checker**: `check_catalog_anchors.py`.

### Data Flow
```text
code -> three readings -> inventory.tsv -> slices of 8 by category
     -> worker writes entries -> orchestrator: status, diff, checker, validator
     -> merge -> root file -> land -> gate -> build -> review -> commit
```

### Design Contract

The names and the wording below are binding.

- **Location.** `transcriber-app/feature-catalog/`. The catalog describes app code, so it lives with that code, moves with it in a merge and is checked against it by a relative path. The root `feature-catalog/` stays the skill's catalog.
- **Category folders.** `dictation`, `transcription-models`, `meeting-recording`, `meeting-detection`, `meetings-library`, `summaries-and-templates`, `meeting-chat`, `dictionary`, `transcript-cleanup`, `search-and-insights`, `screen-memory`, `typing-suggestions`, `computer-use`, `export-and-hooks`, `command-line` and `app-shell`.
- **Anchor rule.** In `## 3. SOURCE FILES` the implementation table has the columns `File | Layer | Role`. The File cell is a path relative to `transcriber-app/`. In one row or more the Role cell starts with `line N: <symbol>`, and `<symbol>` is a token that stands on line N of that file.
- **Origin rule.** `## 4. SOURCE METADATA` holds one line `Origin: upstream`, `Origin: fork-added (<feature name>)` or `Origin: fork-changed (<feature name>)`.
- **Fork index.** The root file ends with a section that links every entry whose origin is not `upstream`.
- **`check_catalog_anchors.py`.** `python3 -I check_catalog_anchors.py --catalog <folder> --root <folder> [--inventory <tsv>] [--features <tsv>]`. It reads every per-feature file. It reports an entry with no anchored row, a File cell that is not a file, a line out of range, a symbol that is not on its line, a missing or malformed origin line, a path segment with an underscore or a capital, an entry with no H3 in the root file and, with `--inventory`, a row with no file or a file with no row. One line per finding as `<file>: <reason>`. Its last line is `entries=<n> anchors=<n> violations=<n>`. It exits 0 with no violation, 1 with one or more and 2 on a bad argument.
- **Validator choice.** The first task runs `python3 -I .skilled/skills/sk-doc/sk-create-feature-catalog/scripts/validate_catalog_package.py --skills-root . --package transcriber-app --report-only`. If it reads the catalog, it is the validator of this phase and a pass prints `PASS: 0 violations (all enforced catalog checks).`. If it does not, the validator is `python3 -I .skilled/skills/sk-doc/shared/scripts/validate_document.py` on each file. The choice is written to `scratch/validator.txt`.
- **Content rule.** Examples use invented people and invented meetings. No entry copies upstream's README wording.
- **Fork features by name.** The patch files are gone since phase 014. An origin line names a fork feature by its `name` in `transcriber-app/fork/features.tsv`. The checker takes `--features <tsv>` and reports an origin name that is not in that file and a row of kind `feature` that no entry names. Rows of kind `tests` or `docs` need no entry.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 7 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 7 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 6 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Which route does which slice.** One slice of at most eight catalog entries per worker, grouped by category. `codex` stays out of the slices and checks a sample of anchors against the code, read-only. Work units: about 26 slices, two waves.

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
| `transcriber-app/feature-catalog/` | Does not exist | created with the root file and 16 folders | The checker and the validator pass |
| `transcriber-app/fork/conversion/` | Holds the conversion tools | gains the checker and its tests | `python3 -I -m unittest` passes |
| `transcriber-app/fork/README.md` and `references/system-map.md` | Name the fork layer and the tree | gain one line each | `grep -c 'feature-catalog'` prints 1 or more |
| The SwiftPM package | Builds the app | unchanged, the catalog is outside `native` | The gate and the build pass |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup reads the answers, tries the validator and builds the inventory. Implementation writes the checker, runs a pilot of two slices and then the waves. Verification runs the checker, the validator, the gate, the build and the review.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The documents are proven by two machines and one reader: the sk-doc validator for shape, the anchor checker for truth of the pointers and the review for truth of the prose.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Document | Shape of every entry and of the root file | The validator named in `scratch/validator.txt` |
| Anchor | Every `line N: <symbol>` row | `check_catalog_anchors.py` |
| Unit | The checker | `python3 -I -m unittest` |
| Regression | The tree still builds and passes | `gate`, `bash scripts/fork.sh build`, `delta_check` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| sk-doc catalog skill under `.skilled/skills/sk-doc/` | Internal | Green | Entries are checked by `validate_document.py` only |
| Routes `go`, `vibe` and `devin` | External | Green, canaries ran | Slices move to the routes that are left |
| Phase 021 commit | Internal | Pending | The phase cannot start |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The build fails with the catalog in the tree, or the review finds entries that mislead and cannot be repaired in one more slice.
- **Procedure**: Before the commit: run `git restore --staged --worktree -- transcriber-app` and remove the files that `git status --short -- transcriber-app` still lists as untracked, then run the gate. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 021 for commit order and phase 015 for the final file names | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 023 |
<!-- /ANCHOR:phase-deps -->

---
