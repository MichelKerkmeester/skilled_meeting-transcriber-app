---
title: "Implementation Plan: Phase 21: readmes-architecture"
description: "Let a swarm write one README per code folder from the files it holds, write the architecture document from the manifests and the READMEs, exclude the new files from the SwiftPM targets and validate every document."
trigger_phrases:
  - "readmes architecture plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 21: readmes-architecture

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Markdown in the sk-doc shapes, SwiftPM manifests, Python 3 for the validators |
| **Framework** | `validate_document.py` and `check_readme_references.py` of sk-doc, the four routes of `../spec.md` as executors |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | The sk-doc validators for the documents. The whole filter list of `scripts/fork.sh` and the release build for the manifests |

### Overview
The orchestrator lists the 19 folders and builds a file listing for each. Six workers write one README each from the template and the listing, in worktrees of the work copy. The orchestrator validates each one and checks every name in it. One worker then writes the architecture document from the two manifests, the build script and the READMEs, and a second one reads it against the manifests. The orchestrator adds the `exclude` entries, proves the build and lands the change in the tree.

### Carried Artifact
- **Artifact**: one commit on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Size estimate**: M. 20 new files and about 15 changed manifest lines
- **Built in**: the work copy `$A`. `land` applies its one diff to `muesli-app/`
- **Order in the stack**: after the comment phases. It reverts alone, since it adds files and manifest lines nothing else touches

### Unknowns
- Whether SwiftPM warns about a `README.md` in a target with an Objective-C or C source. The gate log answers it.
- How well a worker describes a folder of 363 files. The app README is the hardest one, so it goes first and is read before the others start.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/020-test-sources/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`
- [ ] `git status --short -- muesli-app scripts/fork.sh` prints nothing

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `gate "$(gate_list)"` prints the baseline result line and `gate exit=0`
- [ ] `bash scripts/fork.sh build` ends with a line that starts with `ok` and names `fork settings`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
One document per slice, written from a listing and checked against the disk

### Key Components
- **Folder listing**: per folder, the file names with their line counts and top-level types. It is the only source a worker may name files from.
- **`readme-code-template.md`**: the sk-doc scaffold a worker copies and trims.
- **Name check**: every backticked `*.swift`, `*.sh`, `*.py`, `*.m`, `*.h` and `*.c` name in a README must be a file of that folder.
- **`architecture-template.md`**: the eight fixed sections.

### Data Flow
Folder list, then listing per folder, then one README per worker, then validator and name check, then the architecture document, then manifests, then gate against the work copy, then `land`, then the delta file.

### Design Contract

The names and the wording below are binding.

- **Folders.** `scratch/folders.txt` holds these 19 paths, relative to `muesli-app/`: `native/ai-elements-swift/scripts`, `native/ai-elements-swift/sources/ai-elements-swift`, `native/ai-elements-swift/tests/ai-elements-swift-tests`, `native/cotypist-input-method`, `native/muesli-native`, `native/muesli-native/sources/audio-graph-exception-bridge`, `native/muesli-native/sources/local-vqe-bridge`, `native/muesli-native/sources/muesli-cli`, `native/muesli-native/sources/muesli-core`, `native/muesli-native/sources/muesli-core/qwen3-asr`, `native/muesli-native/sources/muesli-native-app`, `native/muesli-native/sources/muesli-native-app-shell`, `native/muesli-native/sources/muesli-native-app-shell/app-intents`, `native/muesli-native/tests/audio-graph-test-support`, `native/muesli-native/tests/gemma-audio-evaluation-tests`, `native/muesli-native/tests/muesli-tests`, `scripts`, `scripts/fixtures`, `scripts/indic_mel_parity`.
- **README shape.** The scaffold is `.skilled/skills/sk-doc/sk-create-readme/assets/readme-code-template.md`. Frontmatter with title, description and trigger phrases, then numbered ALL-CAPS H2 sections with `---` between them. A folder with subfolders has a fenced directory tree. A folder without one has a table that names every file. No table of contents and no blockquote tagline.
- **What a README may say.** Names from the folder listing, types and functions the worker read in those files and commands that this repository documents: `bash scripts/fork.sh build` and the `swift test` line of the gate. Nothing about plans, history, packet numbers or patches.
- **Architecture document.** `muesli-app/ARCHITECTURE.md`, with the eight sections of the template in order. Section 1 names the products of `Package.swift`: the `MuesliCore` library, the app target `MuesliNativeApp`, the executable shell `MuesliNativeAppShell` and `muesli-cli`. Section 2 shows the tree and the dependency direction read from the `dependencies:` lists. Section 3 follows a dictation and a recorded meeting from their entry files. Section 5 covers the meeting hook, the CLI and App Intents. Section 6 names the test targets, `scripts/fork.sh` and the conversion tools. Section 7 numbers its own rows and names no packet. It records that files past 500 lines are not split and why.
- **Manifests.** In `native/muesli-native/Package.swift`, each of `MuesliCore`, `MuesliNativeApp`, `MuesliNativeAppShell`, `MuesliCLI`, `AudioGraphExceptionBridge`, `LocalVQEBridge`, `AudioGraphTestSupport`, `GemmaAudioEvaluationTests` and `MuesliTests` gains `README.md` in its `exclude` list, with `qwen3-asr/README.md` and `app-intents/README.md` for the two nested folders. In `native/ai-elements-swift/Package.swift` both targets gain the same. A target that has no `exclude` argument gets one. Nothing else in a manifest changes.
- **Proof.** `git -C "$A" diff --cached --name-status HEAD | grep -vc '^A.*\.md$'` prints 2, the two manifests. `git -C "$A" diff --cached HEAD -- '*.swift' | grep -E '^[-+][^-+]' | grep -vc 'exclude'` prints 0. After the gate against the work copy, `grep -c 'unhandled' "$C/gate-last.log"` prints the baseline count before the phase, 2.
- **Delta file.** The two manifests now differ from the upstream base in their `exclude` lists. After `land`, `python3 -I "$K/logic_diff.py" --old-dir "$U" --new-dir muesli-app --renames "$K/renames.json" --write "$K/fork-delta.txt"` writes the list again, and `git diff -- muesli-app/fork/conversion/fork-delta.txt | grep -E '^[-+][^-+]'` shows at most the two `Package.swift` lines as added and nothing removed.
- **Bundle check.** After the build, `find "$C/stage/Muesli.app" -name README.md | wc -l` equals the count recorded before the phase.
- **Parallelism.** At most 18 workers at once, 6 per DeepSeek route, by the operator's word of 2026-12-07 to raise DeepSeek parallelism. Each writes exactly one new file in its worktree, so `slice_merge` gets a list of one path. `slice_check` is replaced here by the validator and the name check, because the slice holds no code.
- **File names.** Phase 015 gave every Swift file a kebab-case name. A README names the files as they are on disk now, and may add the main type in words.
- **README line.** One line in the change table of `muesli-app/fork/README.md`: the phase, the 20 documents and the `exclude` entries.
- **Rollback.** Before the commit: run `git restore --staged --worktree -- muesli-app` and remove the files that `git status --short -- muesli-app` still lists as untracked, then run the gate. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase.
- **No install.** The phase ends at the staged build. Install point E follows phase 026.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 7 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 6 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 6 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 1 |

**Which route does which slice.** One README per worker on the DeepSeek routes. `vibe` writes the architecture document and `codex` reads it against the two manifests, read-only. Work units: 20 documents, one wave after the first README.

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
5. The convention rules, named by path and inlined whole, because the worker sees only its slice worktree: `muesli-app/fork/code-conventions.md` for code, or the sk-doc template of the phase for documents.
6. The verify command the orchestrator will run on the handback, so the worker knows the bar: the `slice_check` line or the validator line of the phase. The worker does not run it.
7. The literal heading `BANNED OPERATIONS` with: shell commands, renames, new files outside the list, deleted files, moved declarations, changed code tokens, changed string literals, changed license or attribution lines, commits, pushes and network calls.
8. The return format: the list of files read, the list of files changed and the single word DONE. The brief holds no preferred conclusion and no private data.

**Short deep review.** Before the commit question the phase gets one fan-out review in `specs/system/013-phase-reviews`, as the earlier phases did: two lineages with three iterations each, in a new `review/013-phase-reviews-pt-<NN>` part. The lineages are `cli-opencode` on `opencode-go/deepseek-v4.1-flash` at max and `cli-mistral-vibe` on `deepseek-flash`. The config line is `{"executors":[{"kind":"cli-opencode","model":"opencode-go/deepseek-v4.1-flash","reasoningEffort":"max","iterations":3,"count":1,"label":"go"},{"kind":"cli-mistral-vibe","model":"deepseek-flash","iterations":3,"count":1,"label":"vibe"}],"concurrency":2}`. Earlier reviews ran `cli-pi` on the LLM Gateway as the first lineage. The operator ruled that route out for this work, so the first lineage moves to `cli-opencode`. The review reads the landed diff of the phase, `git diff HEAD -- muesli-app scripts/fork.sh` before the commit, and changes no file. Its focus is a logic change by accident, a lost license or attribution line, a comment that now says something the code does not do and a file a worker skipped. A diff of this size is reviewed by sample: every file the checker printed a warning for, every file with a license line and one file in ten picked with a fixed seed.

<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| The 19 code folders | Hold source files and no README | gain one `README.md` each | `validate_document.py` and the name check pass for each |
| `native/muesli-native/Package.swift` targets | Nine targets whose folders gain a README. Two other targets already exclude theirs | `exclude` entries added | `grep -c 'unhandled' "$C/gate-last.log"` prints the baseline count before the phase, 2 |
| `resources/` folders that SwiftPM copies with `.copy` | Ship in the app bundle | unchanged | `git -C "$A" diff --cached --name-only HEAD | grep -c '/resources/'` prints 0 |
| `native/muesli-xcode/project.yml` | Lists `sources/muesli-native-app-shell` as a source folder of the Xcode build path | unchanged | The fork builds with `MUESLI_USE_XCODE_BUILD=0`, so that path does not run |
| The READMEs upstream ships | `native/ai-elements-swift/README.md`, `sources/gemma-audio-evaluation/README.md` and `sources/muesli-llm/README.md` | unchanged | `git -C "$A" diff --cached --name-status HEAD | grep -c '^M.*README.md'` prints 0 |
| `muesli-app/fork/conversion/fork-delta.txt` | The code files whose logic differs from the upstream base | gains at most the two manifests | The diff of the file holds no removed line and only `Package.swift` lines |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup seeds the work copy and builds the folder listings. Implementation writes the READMEs and the architecture document, edits the two manifests and lands the change in the tree. Verification runs the validators, the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The documents are checked with the sk-doc validator and the name check. The manifests are checked with `gate "$(gate_list)"` and the release build.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Document | Structure of each README and of the architecture document | `validate_document.py` |
| Document | Every named file exists and every local link resolves | Name check, `check_readme_references.py` |
| Regression | The whole filter list from the tree | Swift Testing |
| Build | Release build with the new `exclude` entries, and the bundle check | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| sk-doc validators under `.skilled/skills/sk-doc/` | Internal | Green | The documents are checked by reading only |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| Network access to `github.com/Muesli-HQ/muesli` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The build warns or fails on a manifest, a README ships in the bundle or the review finds a document that misleads.
- **Procedure**: Before the commit: run `git restore --staged --worktree -- muesli-app` and remove the files that `git status --short -- muesli-app` still lists as untracked, then run the gate. Also run `git restore -- references` then. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`, then the gate and `bash scripts/fork.sh build`. Later phases that changed the same files are reverted first, newest first. Nothing was installed by this phase. This phase adds files and manifest lines that no other phase touches, so it reverts alone.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 020 for commit order and phase 015 for the final file names | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 022 |
<!-- /ANCHOR:phase-deps -->

---
