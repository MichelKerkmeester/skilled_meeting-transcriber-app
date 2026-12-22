---
title: "Implementation Plan: Phase 23: manual-testing-playbook"
description: "One scenario per catalog entry in about 26 slices on three DeepSeek routes, a scenario checker, sk-doc validation and one commit."
trigger_phrases:
  - "manual testing playbook plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 23: manual-testing-playbook

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown in the sk-doc shapes, Python 3 for the checkers |
| **Framework** | `validate-playbook-package.cjs` of sk-doc, `check_playbook_scenarios.py`, the four routes of `../spec.md` |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | The sk-doc validator and the scenario checker for the documents. `unittest` for the checker. The gate and the build for the tree. The operator's sample run happens in phase 026 |

### Overview
The orchestrator takes the catalog as the work list and cuts it into the same slices as phase 022. Each worker gets its catalog entries inlined, the snippet template, the field mapping and the fixtures, and writes one scenario per entry. The orchestrator checks each handback, writes the root file and the sample list, lands one diff and runs the checks.

### Carried Artifact
- **Artifact**: one commit on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Size estimate**: L in files, about 179 new files. No code line changes
- **Built in**: the work copy `$A`. `land` applies its one diff to `transcriber-app/`
- **Order in the stack**: after phase 022. It reverts alone

### Unknowns
- Whether the sk-doc validator runs outside a skill folder.
- How many scenarios the operator finds wrong at E. Each one is fixed in the scenario and recorded.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/022-feature-catalog/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`. Evidence: T001 records `prev-ok` at landing on 2026-12-08. The 2026-12-17 rewrite orphaned the old commit ids, so the command cannot re-run in this clone
- [x] `git status --short -- transcriber-app scripts/fork.sh` prints nothing. Evidence: T001 records a clean tree at landing. Packet 074 later moved `transcriber-app/` to `app/`
- [x] The catalog checker still ends with `violations=0`. Evidence: recorded at landing in `implementation-summary.md` (`entries=229 anchors=510 violations=0`). At the recB head the checker reports 148 pre-existing violations on the clean tree, outside this packet

### Definition of Done
- [x] All acceptance criteria met. Evidence: all nine rows of `acceptance-criteria.md` are `Met`, closure statement of 2026-12-18
- [x] `check_playbook_scenarios.py` ends with `violations=0`. Evidence: re-run on 2026-12-18 in the recB lane prints `scenarios=281 entries=281 violations=0`
- [ ] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`. Evidence at landing: T015 records `gate exit=0` on 2026-12-08. The recB lane gate runs of 2026-12-18 are recorded in `implementation-summary.md`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok`. Evidence at landing: T015 records `build ok` on 2026-12-08. Open at the recB head: the build aborts at the pre-existing stale screenshot index Head before compiling, outside this packet
- [x] Docs updated (spec/plan/tasks). Evidence: this closure of 2026-12-18 in the recB lane updates spec.md, plan.md, tasks.md, goal.md, acceptance-criteria.md and implementation-summary.md
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
The catalog is the work list. One entry, one scenario, one link.

### Key Components
- **Scenarios**: one file per catalog entry, written by a worker.
- **Root file**: index, fixtures and run rules, written by the orchestrator.
- **Checker**: `check_playbook_scenarios.py`.
- **Sample list**: `scratch/sample.txt`, chosen by the orchestrator by the rule of REQ-008.

### Data Flow
```text
catalog entries -> slices of 8 by category -> worker writes scenarios
     -> orchestrator: status, diff, checker, two full reads per slice
     -> merge -> root file and sample list -> land -> validator -> gate -> build -> review -> commit
```

### Design Contract

The names and the wording below are binding.

- **Location.** `transcriber-app/manual-testing-playbook/`, next to the catalog it links to, with the same 16 category folders and the same file names. The link from a scenario to its entry is `../../feature-catalog/<category>/<feature>.md`. The root `manual-testing-playbook/` stays the skill's playbook.
- **Ids.** `MUE-001` upward, in the order of the root catalog file. An id never changes once it is committed.
- **Scenario shape.** The five sk-doc sections in their order. `## 2. SCENARIO CONTRACT` opens with `Needs:` and the `Preconditions` list, then the nine fields. Exact Prompt holds the one sentence the operator is trying to do. Evidence names what to note: the verdict and one line of reason, never content.
- **Needs values.** `recording`, `calendar-event`, `network-backend`, `api-key`, `model-download`, `permission` or `none`. More than one value is separated by a comma. `permission` names the macOS permission in the preconditions.
- **Fixtures.** The root file holds one invented script of about 90 seconds for two voices, with invented people and an invented project, and one invented calendar event. A scenario that needs a recording says: record the fixture script through the app. No scenario uses an existing meeting.
- **Library rule.** A step is an action in the app or one `transcriber-cli` command. No step names `sqlite3`, `transcriber.db`, `config.json` or the support folder. A scenario that changes or deletes something does it to the fixture recording and ends with an undo step when one exists.
- **Run records.** The sk-doc rule asks for a saved outcome per run. Records go to `benchmark/reports/<dated-run-label>/` at the repository root, where the skill's playbook already keeps its own. A record holds the id, `PASS`, `FAIL` or `SKIP` and one line of reason. It holds no transcript, no note text and no name.
- **`check_playbook_scenarios.py`.** `python3 -I check_playbook_scenarios.py --playbook <folder> --catalog <folder>`. It reports a catalog entry with no scenario, a scenario with no entry, a broken link, a missing section or field, a missing or unknown `Needs:` value, a scenario with no `FAIL when` sentence, a duplicate or missing id, an address or key pattern and a banned word of the library rule in a step. Its last line is `scenarios=<n> entries=<n> violations=<n>`. It exits 0, 1 or 2 like the other checkers.
- **Sample for install point E.** 40 scenarios: every fork-added and every fork-changed feature and 20 upstream scenarios from all 16 groups, with one or more that needs a recording, a calendar event, a model download and the network backend. The list is `scratch/sample.txt`, one id per line.
- **Which upstream scenarios.** The operator chose 40 and 6 on 2026-12-06. The 40 hold every fork-added and every fork-changed feature, 20 by the planning count, and 20 upstream features spread over all 16 groups. If the inventory finds another number of fork features, all of them are in and the upstream ones fill the list to 40, never fewer than one per group. Inside a group the orchestrator takes the feature with the most source files first.

| Group | Upstream scenarios in the sample |
|-------|----------------------------------|
| Dictation | 1 |
| Transcription models | 2 |
| Meeting recording | 1 |
| Detection and calendar | 1 |
| Meetings library | 1 |
| Summaries and templates | 2 |
| Meeting chat | 1 |
| Dictionary | 1 |
| Transcript cleanup | 1 |
| Search and insights | 1 |
| Screen memory | 1 |
| Typing suggestions | 1 |
| Computer use | 1 |
| Export and hooks | 1 |
| `transcriber-cli` commands | 2 |
| App shell and settings | 2 |

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 7 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 7 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 6 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Which route does which slice.** One slice of at most eight scenario files per worker, grouped by category, each with the catalog entries of its features inlined. Work units: about 26 slices, two waves.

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
| `transcriber-app/manual-testing-playbook/` | Does not exist | created with the root file and 16 folders | The checker and the validator pass |
| `transcriber-app/fork/conversion/` | Holds the conversion tools | gains the checker and its tests | `python3 -I -m unittest` passes |
| `USER-GUIDE.md` | The operator's procedures | gains the run procedure | `grep -c 'manual-testing-playbook' USER-GUIDE.md` prints 1 or more |
| `benchmark/reports/` | Holds the skill playbook's run records | unchanged here, used in phase 026 | No file is added by this phase |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup reads the answers, tries the validator and cuts the slices. Implementation writes the checker, runs a pilot of two slices and then the waves. Verification runs the checker, the validator, the gate, the build and the review, and writes the sample list.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Shape is proven by the validator and the checker. Truth is proven in two steps: the review reads the scenarios against the catalog now, and the operator runs the sample in the installed app in phase 026.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Document | Shape of every scenario and of the root file | The validator named in `scratch/validator.txt` |
| Coverage and safety | One scenario per entry, needs, fail sentence, banned words | `check_playbook_scenarios.py` |
| Unit | The checker | `python3 -I -m unittest` |
| Manual | 40 scenarios in the installed app | The operator, in phase 026 |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| sk-doc playbook skill under `.skilled/skills/sk-doc/` | Internal | Green | Scenarios are checked by `validate_document.py` and the checker only |
| Routes `go`, `vibe` and `devin` | External | Green, canaries ran | Slices move to the routes that are left |
| Phase 022 commit | Internal | Pending | The phase cannot start |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The build fails with the playbook in the tree, or the review finds scenarios that mislead and cannot be repaired in one more slice.
- **Procedure**: Before the commit: run `git restore --staged --worktree -- transcriber-app` and remove the files that `git status --short -- transcriber-app` still lists as untracked, then run the gate. Also run `git restore -- USER-GUIDE.md` then. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 022 for commit order and phase 015 for the final file names | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 024 |
<!-- /ANCHOR:phase-deps -->

---
