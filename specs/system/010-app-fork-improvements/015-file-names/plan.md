---
title: "Implementation Plan: Phase 15: file-names"
description: "Build the rename map with the tool, move every file with `git mv` in one commit that changes no content, update the 262 references in a second commit and prove that nothing but names changed."
trigger_phrases:
  - "file names plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 15: file-names

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6 toolchain on macOS, SwiftPM package `transcriber-app/native/TranscriberNative`, git for the moves, Python 3 for `kebab_names.py` |
| **Framework** | `kebab_names.py`, `logic_diff.py` with `--renames`, `cli-mistral-vibe` and `cli-opencode` as readers |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | The whole filter list of `scripts/fork.sh`, with the four suites that read source files, and the release build |

### Overview
Build the map and check it. Rehearse everything in the work copy: move the files, rewrite the references, run the proof, the gate and the build inputs there. Then repeat the moves in the tree with `git mv` and stage them alone. Then land the reference changes on top. The last task makes two commits from that state: the moves first, the references second.

### Carried Artifact
- **Artifact**: two commits on `main`, made by the last task on the operator's go-ahead. No patch file is saved
- **Commit 1**: 710 renames, content identical, so git records each as `R100` and `git log --follow` reads through it
- **Commit 2**: reference updates in about 45 files, the rename map and two lines of the exclusion list
- **Order in the stack**: after phase 014 and before every comment phase. It is reverted after them, newest first

### Unknowns
- Whether a script builds a file name from parts, such as a folder plus a type name. The two read-only workers hunt for that.
- Whether the opt-in test list of `Package.swift` still resolves. It is checked by name on disk, because the gate does not turn that option on.
- Whether the incremental SwiftPM build takes 710 renamed files without a clean. The risk table holds the fallback.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `git merge-base --is-ancestor "$(cat specs/system/010-app-fork-improvements/014-fork-model-switch/scratch/commit.txt)" HEAD && echo prev-ok` prints `prev-ok`
- [ ] `python3 -c "import json; print(json.load(open('transcriber-app/fork/UPSTREAM.json'))['model'])"` prints `source-tree`
- [ ] `bash scripts/fork.sh repin latest; echo "exit=$?"` prints `exit=2`
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing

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
A map as the source, a rehearsal in a copy, then two commits: moves, then references

### Key Components
- **`kebab_names.py`**: names, maps, checks, finds references, rewrites them and moves the files.
- **`renames.json`**: old path to new path for 710 files. An upstream update reads it to find each file.
- **Work copy `$A`**: where the whole rename is rehearsed and gated before the tree changes.
- **Commit 1**: moves only. It is what keeps `git log --follow` and `git blame` readable.
- **Commit 2**: the references.

### Data Flow
Map, then collision check, then rehearsal in the work copy with gate, then `git mv` in the tree, then reference changes landed, then proof, then two commits.

### Design Contract

The names and the wording below are binding.

- **Kebab rule.** It works on the stem. The `.swift` ending stays.
  1. `main.swift` and `Package.swift` keep their names. The compiler treats `main.swift` as the entry point and SwiftPM looks for `Package.swift`.
  2. A `+` splits the stem into parts. Each part is converted alone and the `+` stays: `TranscriberController+DictationFormatting` becomes `transcriber-controller+dictation-formatting`.
  3. An underscore becomes a hyphen: `benchmark_dictation_startup` becomes `benchmark-dictation-startup`.
  4. A run of capitals is one word. When a lowercase letter follows the run, its last capital starts the next word: `TranscriberCLITests` becomes `transcriber-cli-tests`, `AIActivityRow` becomes `ai-activity-row`, `MedASRFrontend` becomes `med-asr-frontend` and `LLM` becomes `llm`.
  5. A capital after a lowercase letter or a digit starts a new word: `AppState` becomes `app-state` and `Qwen3AsrConfig` becomes `qwen3-asr-config`.
  6. A digit never starts a word. It stays with the letters before it: `Nemotron35ModelStore` becomes `nemotron35-model-store` and `TranscriberCleanupV2Prompt` becomes `transcriber-cleanup-v2-prompt`.
  7. Everything is lowercased. A stem of one word only changes case: `Models` becomes `models`.
  8. Six brand words stay whole. Before the stem is split, each is read as one word: `ICloud` as `icloud`, `ChatGPT` as `chatgpt`, `CoreML` as `coreml`, `OpenAI` as `openai`, `LiteRT` as `litert` and `RoPE` as `rope`. So `ICloudSyncCallbackDeadlineTests` becomes `icloud-sync-callback-deadline-tests`, `ChatGPTCodexTransportTests` becomes `chatgpt-codex-transport-tests`, `BodhanCoreML` becomes `bodhan-coreml`, `OpenAIAPISettings` becomes `openai-api-settings`, `Gemma4LiteRTBackend` becomes `gemma4-litert-backend` and `Qwen3RoPE` becomes `qwen3-rope`. The list is exact and matches by case. The operator chose a short list on 2026-12-06. These six are the words whose capitals split a name wrongly: without the list the results are `icloud`, `chatgpt`, `core-ml`, `open-aiapi`, `lite-rt` and `ro-pe`. A brand word that splits at its own word border, such as `OpenRouter` or `FluidAudio`, is not on the list. The list stands in `transcriber-app/fork/code-conventions.md` and in `kebab_names.py` as one constant, and a test holds the twelve file names it changes.
- **Map.** `python3 -I "$K/kebab_names.py" map transcriber-app > "$K/renames.json"`. Paths are relative to `transcriber-app/`. `python3 -I "$K/kebab_names.py" check "$K/renames.json" transcriber-app | tail -n 1` must print `renames=710 collisions=0 case-only=2`. Another count stops the phase.
- **Collisions.** Three kinds are counted. Two files that would share a name in one folder, compared without case, because this disk does not tell case apart. Two files that would share a base name in one SwiftPM target, because the compiler refuses that. A new name that another tracked file already holds. Planning measured 0 of each. The two case-only renames are `LLM.swift` and `Models.swift`.
- **Rehearsal.** In the work copy: `python3 -I "$K/kebab_names.py" apply "$K/renames.json" "$A"`, commit as `moves`. Then `refs`, `rewrite` and a commit as `references`. Then the proof and `gate "$(gate_list)" "$A"`. The tree is untouched until this passes.
- **References.** `python3 -I "$K/kebab_names.py" refs "$K/renames.json" transcriber-app` lists every path and line with an old base name. Planning counted 262 in about 45 files. Two read-only workers each report further references the search cannot see. The union goes to `scratch/references.txt`. `rewrite` changes a name only as a whole word, so `Models.swift` never changes inside `ModelsTests.swift`.
- **What the rewrite touches by kind.** The `sources:` list of `Package.swift`. String literals in tests and scripts that open a file by name. Comments that name a file. Markdown, HTML and YAML that name a file. It never touches a type name: `TranscriberController` stays where no `.swift` follows it.
- **`#file` and `#filePath`.** 19 uses in 12 files. Each takes the folder of its file or reads its own file, and folders are not renamed, so none needs an edit. The four guard suites build paths to other source files by name, and those names are rewritten.
- **Moves in the tree.** `python3 -I "$K/kebab_names.py" apply "$K/renames.json" transcriber-app` runs `git mv` per entry and stages nothing else. Check: `git diff --cached -M100% --name-status | grep -c '^R100'` prints 710 and `git diff --cached -M100% --name-status | grep -vc '^R100'` prints 0.
- **Build copy.** Before the gate from the tree: `rm -rf "$C/src/native/TranscriberNative/Sources" "$C/src/native/TranscriberNative/Tests" "$C/src/native/AIElementsSwift" "$C/src/scripts"`, so the copy holds the new names in their exact case. The LocalVQE runtime sits in another folder and stays.
- **References in the tree.** The diff of the work copy's `references` commit is applied with `git apply --directory=transcriber-app`, not staged. `same_tree` prints `tree-ok`, and `git ls-files transcriber-app | sed 's#^transcriber-app/##' | grep -v '^fork/' | sort | diff - <(git -C "$A" ls-files | sort)` prints nothing, which compares the names by exact case.
- **Proof.** `python3 -I "$K/logic_diff.py" --repo "$A" --base HEAD~2 --head HEAD --renames "$K/renames.json" | tail -n 1` prints a line that starts with `logic_changes=0`. `delta_check | tail -n 1` prints `delta=same`, because the delta file holds upstream paths and the tool reads the map. `python3 -I "$K/kebab_names.py" dangling transcriber-app | tail -n 1` prints the count recorded in Setup.
- **Two commits.** The commit task commits the staged moves first, with nothing else in the commit, and the reference changes second. Both ids go into `scratch/commit.txt`, the second on the last line. Commit 1 does not build on its own, and the README change table says so.
- **Exclusion list.** The two file lines become `native/AIElementsSwift/Sources/AIElementsSwift/ai-icon.swift` and `native/TranscriberNative/Sources/TranscriberApp/whisper-preview-segment-seeker.swift`. The generator script that writes the icon file gets the new output name in the reference rewrite.
- **Rollback.** Before the commits: `git restore --staged --worktree -- transcriber-app` puts every file back under its old name. After the commits: on the operator's go-ahead `git revert --no-edit` of commit 2 and then of commit 1, then the gate and the build. Comment phases that landed later are reverted first.
- **No install.** The phase ends at the staged build.
- **Vendored and generated Swift files are renamed too.** The operator confirmed it on 2026-12-06: `Rename them as well`. Their names go to kebab-case like every other Swift file and their content stays untouched. The rename commit proves it for all files at once, since every line of it is `R100`.
- **Two commits, pushed together.** Confirmed by the operator on 2026-12-06. `Package.swift` keeps its name, also confirmed.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 1 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 1 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 1 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 0 |

**Which route does which slice.** Three read-only reference hunters, one per DeepSeek route. The moves and the rewrite are made by `kebab_names.py`, run by the orchestrator. Work units: no edit slice.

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
| 710 Swift files | Sources, tests and scripts with PascalCase or snake_case names | moved, content identical | `git show -M100% --name-status` lists `R100` for each |
| `native/TranscriberNative/Package.swift` `sources:` list | Names eleven test files for an opt-in evaluation run | names rewritten | Every name of the list exists: the check of the Design Contract |
| `ComputerUseSettingsTests`, `UpdateFailureGuidanceTests`, `FeedbackCaptureTranscriptTests`, `MeetingRecordingWriterTests` | Open source files by name and assert on their text | names rewritten in string literals | They are in the gate list and pass |
| `transcriber-app/scripts/*.sh` and `*.py` | Compile or read single Swift files by path | names rewritten | `bash -n` on each changed shell script prints nothing and `dangling` prints the baseline count |
| `transcriber-app/.github/workflows/ci.yml` and `native/AIElementsSwift/.github/workflows/swift.yml` | Name Swift files in CI steps. The fork does not run upstream's CI | names rewritten | `kebab_names.py refs` prints nothing for them |
| `#filePath` uses, 19 in 12 files | Take the folder of the file or read the file itself | unchanged | No edit. The suites that use them pass |
| `scripts/fork.sh` and `transcriber-app/fork/markers.json` | Name no Swift file. The markers are string literals of the binary | unchanged | `git diff --quiet HEAD -- scripts/fork.sh transcriber-app/fork/markers.json` exits 0 |
| `transcriber-app/fork/patches/` | Deleted in phase 014 | not present | `test ! -e transcriber-app/fork/patches && echo gone` prints `gone` |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup seeds the work copy and builds and checks the map. Implementation rehearses the rename in the work copy, moves the files in the tree with `git mv` and lands the reference changes. Verification runs the proof, the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with two commits and a push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The gate is `gate "$(gate_list)"`. A missed reference in the manifest or in Swift code fails the compile, and a missed file name in a test's string fails one of the four suites that read source files. `dangling` catches a script that names a file that is gone.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Proof | Moved files are identical and only mapped names changed | `git show -M100%`, `logic_diff.py --renames` |
| Proof | The tree against the upstream base, through the map | `delta_check` |
| Static | No old name left, no name that points nowhere | `kebab_names.py refs` and `dangling` |
| Regression | The whole filter list from the tree | Swift Testing |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Phase 013 `kebab_names.py` and phase 014 source-tree model | Internal | Planned | The phase cannot start |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| Network access to `github.com/the upstream project` for the upstream base in `$U` | External | Green | The delta check cannot run and the phase stops |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The gate or the build fails after the moves and cannot be fixed by a reference edit, or the operator wants the old names back.
- **Procedure**: Before the commits: `git restore --staged --worktree -- transcriber-app` and `git restore -- references`, then the gate. After the commits: on the operator's go-ahead revert commit 2 and then commit 1 with `git revert --no-edit`, newest first, then run the gate and `bash scripts/fork.sh build`. Comment phases that landed after this one are reverted before it. Nothing was installed by this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 014 for the source-tree model and phase 013 for the tool | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phases 016 to 021, which work on the new paths |
<!-- /ANCHOR:phase-deps -->

---
