---
title: "Implementation Plan: Phase 13: code-conventions"
description: "Write the Swift conventions file, build the five conversion tools with their tests, record the baselines and run a pilot of ten files with a merge spike. The app tree does not change."
trigger_phrases:
  - "code conventions plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 13: code-conventions

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3 for the tools, Swift 6 toolchain on macOS for the gate, bash for `scripts/fork.sh` |
| **Framework** | `unittest` for the tool tests, the four routes of `../spec.md` as executors |
| **Storage** | None. The phase changes source text and docs only |
| **Testing** | `python3 -I -m unittest` for the tools. The whole filter list of `scripts/fork.sh` for the baseline, 764 tests in 35 suites on 2026-12-06 |

### Overview
Write the conventions file from the rule table. Build the five tools, each with tests that include a mutant per lexer case and a table of names for the kebab rule. Record the gate baseline and the full unfiltered baseline. Add the suites that read source files to the gate list. Run ten files through the whole slice flow on the routes, run the merge spike, record both and discard them.

### Carried Artifact
- **Artifact**: one commit on `main` with the fork-layer files and the gate list. No patch is saved
- **Carried as**: files of the fork layer, which the build copy leaves out
- **Model**: still the patch model. The app tree is not edited in this phase

### Unknowns
- Whether the four suites that read source files pass today. They are outside the gate list and were not run in planning.
- How long a full unfiltered `swift test` takes and whether it needs a model download.
- The minutes a worker needs per 1,000 lines. The pilot measures it.
- How many really converted files conflict in a three-way merge with upstream `main`. The spike measures it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [ ] `grep -c '^- Answered, question Q[1-8]' specs/system/010-app-fork-improvements/spec.md` prints 8
- [ ] `ls transcriber-app/fork/patches/*.patch | wc -l` prints the `patches=` value of `specs/system/010-app-fork-improvements/013-code-conventions/scratch/counts.txt`
- [ ] `git status --short -- transcriber-app scripts/fork.sh` prints nothing
- [ ] The commit of the dictionary corpora, whose id the operator's resume message gives, is an ancestor of `HEAD`

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'` ends with `OK`
- [ ] `gate "$(gate_list)"` passes and `bash scripts/fork.sh build` ends with a line that starts with `ok`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Rules, proof tool and baseline before the first converted file

### Key Components
- **`code-conventions.md`**: the one place the Swift form of each rule is written. Every brief inlines it.
- **`logic_diff.py`**: the proof that a change is comments and whitespace only.
- **`convention_check.py`**: the count of what is left to convert.
- **`apply_mechanical.py`**: the layer that needs no model and can run again at a repin.
- **`plan_slices.py`**: the file list, the slices and the check that no file sits in two slices.
- **`kebab_names.py`**: the one place the kebab rule is code. Phase 015 renames with it and an upstream update names new files with it.

### Data Flow
Rule table, then conventions file, then tools with tests, then baselines, then a pilot of ten files, then the merge spike, then a record.

### Design Contract

The names and the wording below are binding.

- **`logic_diff.py`.** `python3 -I logic_diff.py --repo <git folder> --base <rev> (--head <rev> | --worktree) [--renames <json>]`. It lists the files that differ between the base and the head or the working tree, compares each pair and prints one line per file that differs in logic. The last line is `logic_changes=<n> files_checked=<m>`. It exits 0 when n is 0, 1 when n is above 0 and 2 on a file it cannot read.
  - `.swift`, `.m`, `.h` and `.c`: both versions are split into tokens. Line comments, block comments with nesting and whitespace are dropped. A string literal is one token with its exact bytes, and that covers multi-line strings, raw strings with `#` and a string with interpolation as one opaque token. An extended regex literal `#/.../#` is one token. The token lists must be equal.
  - `.py`: `ast.dump` of both versions must be equal.
  - `.sh`: the old file must be a subsequence of the new one. Every inserted line is blank or starts with `#`, none sits inside a heredoc, none follows a line that ends with a backslash and line 1 is unchanged.
  - Any other file must be byte-identical.
  - `--renames` maps old paths to new ones. A renamed file is compared with its old path. A string literal, a comment, a shell line or a Python string that differs only by a mapped file name is accepted, in every language.
  - `--path <folder>` limits the compared files to that folder and may be given more than once. It lets the tool run on this repository with `--path transcriber-app/native --path transcriber-app/scripts`.
  - Folder mode: `--old-dir <folder> --new-dir <folder> [--renames <json>] [--write <file> | --expect <file>]`. It compares every code file of the old folder with its counterpart in the new one, found through the rename map, and ignores `fork/`, `.git/` and the paths of the `remove` list in `UPSTREAM.json`. It prints the old path of each file whose logic differs, `only-old <path>` and `only-new <path>`. `--write` saves that list. `--expect` compares it with a saved list and ends with `delta=same files=<n>` and exit 0, or `delta=changed` with the differing lines and exit 1.
- **Mutants the tests must catch**, each as a case that prints a count above 0: a `//` removed so a comment becomes code, a code line turned into a comment, an edit inside a multi-line string, an edit inside a raw string, a `//` added inside a string literal, an edit inside an interpolation, a changed operator, two swapped declarations, a comment inserted into a shell heredoc and a changed Python docstring.
- **`convention_check.py`.** `python3 -I convention_check.py <root> [--scope <file list>]`. It prints one line per rule with a count and ends with `violations=<n>`. The rules are `header-missing`, `comment-lowercase`, `comment-trailing` and `comment-issue-id`. `comment-history` is printed as advice and is not counted. Paths in `exclusions.txt` are skipped. It exits 0 when n is 0 and 1 otherwise.
- **`apply_mechanical.py`.** `python3 -I apply_mechanical.py --repo <folder> --files <file list>`. It inserts the header with a name derived from the file name, capitalizes the first letter of a comment sentence unless the comment starts with an identifier, a directive or a URL, and moves a trailing comment to its own line above, at the same indent. It never touches a string. A second run changes nothing.
- **`kebab_names.py`.** `name <stem>` prints the kebab-case stem. `map <root>` prints a JSON object from old path to new path for every tracked Swift file but `main.swift` and `Package.swift`. `check <map> <root>` ends with `renames=<n> collisions=<n> case-only=<n>`. It counts two files that would share a name in one folder when case is ignored, two that would share a base name in one SwiftPM target and a new name that another tracked file holds. `refs <map> <root>` prints every path and line that holds an old base name outside `fork/patches`. `dangling <root>` ends with `dangling=<n>`, the Swift file names that a build file, a script or a test string mentions and that do not exist. `rewrite <map> <file list>` replaces each old base name with the new one as a whole word. `apply <map> <root>` runs `git mv` for each entry, in two steps for a rename that changes case only.
- **Kebab rule.** It works on the stem. The `.swift` ending stays.
  1. `main.swift` and `Package.swift` keep their names. The compiler treats `main.swift` as the entry point and SwiftPM looks for `Package.swift`.
  2. A `+` splits the stem into parts. Each part is converted alone and the `+` stays: `TranscriberController+DictationFormatting` becomes `transcriber-controller+dictation-formatting`.
  3. An underscore becomes a hyphen: `benchmark_dictation_startup` becomes `benchmark-dictation-startup`.
  4. A run of capitals is one word. When a lowercase letter follows the run, its last capital starts the next word: `TranscriberCLITests` becomes `transcriber-cli-tests`, `AIActivityRow` becomes `ai-activity-row`, `MedASRFrontend` becomes `med-asr-frontend` and `LLM` becomes `llm`.
  5. A capital after a lowercase letter or a digit starts a new word: `AppState` becomes `app-state` and `Qwen3AsrConfig` becomes `qwen3-asr-config`.
  6. A digit never starts a word. It stays with the letters before it: `Nemotron35ModelStore` becomes `nemotron35-model-store` and `TranscriberCleanupV2Prompt` becomes `transcriber-cleanup-v2-prompt`.
  7. Everything is lowercased. A stem of one word only changes case: `Models` becomes `models`.
  8. Six brand words stay whole. Before the stem is split, each is read as one word: `ICloud` as `icloud`, `ChatGPT` as `chatgpt`, `CoreML` as `coreml`, `OpenAI` as `openai`, `LiteRT` as `litert` and `RoPE` as `rope`. So `ICloudSyncCallbackDeadlineTests` becomes `icloud-sync-callback-deadline-tests`, `ChatGPTCodexTransportTests` becomes `chatgpt-codex-transport-tests`, `BodhanCoreML` becomes `bodhan-coreml`, `OpenAIAPISettings` becomes `openai-api-settings`, `Gemma4LiteRTBackend` becomes `gemma4-litert-backend` and `Qwen3RoPE` becomes `qwen3-rope`. The list is exact and matches by case. The operator chose a short list on 2026-12-06. These six are the words whose capitals split a name wrongly: without the list the results are `i-cloud`, `chat-gpt`, `core-ml`, `open-aiapi`, `lite-rt` and `ro-pe`. A brand word that splits at its own word border, such as `OpenRouter` or `FluidAudio`, is not on the list. The list stands in `transcriber-app/fork/code-conventions.md` and in `kebab_names.py` as one constant, and a test holds the twelve file names it changes.
- **`plan_slices.py`.** `list <root> <glob>...` prints the in-scope paths without the excluded ones. `slices <file list> --max-lines <n> --executors vibe,go` prints one row per slice: id, executor, line total, paths. `verify <slices> <file list>` prints `slices-ok` when every file sits in exactly one slice.
- **`exclusions.txt`.** `native/TranscriberNative/Sources/TranscriberCore/Qwen3ASR/`, `native/TranscriberNative/Sources/TranscriberLLM/`, `native/TranscriberNative/Sources/GemmaAudioEvaluation/`, `native/AIElementsSwift/Sources/AIElementsSwift/AIIcon.swift` and `native/TranscriberNative/Sources/TranscriberApp/WhisperPreviewSegmentSeeker.swift`. That is 12 Swift files with 5,335 lines: vendored or ported code with license lines, and one generated file that upstream's CI diffs against its generator.
- **Guard suites.** `ComputerUseSettingsTests|UpdateFailureGuidanceTests|FeedbackCaptureTranscriptTests|MeetingRecordingWriterTests`. Each opens source files by name and asserts on their text, so a converted comment can break it. Each is added to `TEST_FILTERS` only when it passes at the baseline.
- **Baselines.** `scratch/baseline.txt` holds the result line of `gate "$(gate_list)"` before and after the guard suites, the list itself and the warning count of the build log. `scratch/full-baseline.txt` holds the result line and the failing tests of one `swift test` with no filter, by the operator's answer to question Q7. It is a record and never a gate.
- **Pilot.** Ten files of 150 to 600 lines from `TranscriberCore`, five each on `go` and `vibe`, in a work copy from `work_copy`: `apply_mechanical.py`, `slice_open`, one dispatch each, `slice_check` and `slice_merge`. Then the gate against the work copy. `scratch/pilot.txt` records the two outcomes, the minutes and any retry.
- **Merge spike.** In a scratch folder outside every checkout: a shallow clone of upstream at the base tag with `main` fetched. For each of the ten pilot files that upstream changed since the base, and for ten more converted with the mechanical layer only, `git merge-file -p --diff3 <converted> <base> <main>` is run and its exit code counted. `scratch/pilot.txt` records the files with a conflict and the hunks. The planning simulation of 2026-12-06 is the comparison: 39 of 201 files with a simulated conversion and 14 without.
- **Discard.** `rm -rf "$C/work"` and the scratch folder. The tree is untouched: `git status --short -- transcriber-app/native transcriber-app/scripts` prints nothing.
- **Tool authorship.** Each tool is written by one worker in a scratch git folder outside every checkout and read by a worker of another route. The orchestrator copies it into the fork layer after its tests pass. The Python follows `.skilled/skills/sk-code/sk-code-skilled/assets/checklists/python-checklist.md`.
- **Route canaries.** `go` and `vibe` proved a read and an edit in planning. `devin` and `codex` proved a read only. This phase runs one edit canary on each and writes `scratch/routes.txt`. Later phases read that file in their preflight task and leave out every route marked `out`.
- **Counts are read at run time.** The numbers in these docs were measured on 2026-12-06 at commit `dce2325`: 14 patches, 713 Swift files, 710 renames and 262 references. The dictionary corpora land before this phase and change them. That day the working tree held two more patch files and two more test files, which gives 16 and 715 if they land as they are. The baseline, the inventory and the kebab measurement of this phase all run after that commit, and `scratch/counts.txt` holds what they find.
- **Brand words.** `kebab_names.py` holds the six brand words of rule line 8 as one constant, `BRAND_WORDS`, in the order `ICloud`, `ChatGPT`, `CoreML`, `OpenAI`, `LiteRT`, `RoPE`. Its tests hold the twelve file names the list changes and one name per word that must not change, such as `OpenRouterAuthManager` to `open-router-auth-manager`. `kebab_names.py map` is run with the list after the corpora commit and must report 0 collisions again.

### Orchestration and Delegation

**Orchestration and delegation.** This section applies `.skilled/repo-rules/delegation-and-orchestration.md`.

| Route | CLI and model | Workers here |
|-------|---------------|--------------|
| `go` | `cli-opencode`, `opencode-go/deepseek-v4.1-flash#max` | 1 |
| `vibe` | `cli-mistral-vibe`, `deepseek-flash` | 1 |
| `devin` | `cli-devin`, `deepseek-v4-1-flash-1017-max` | 1 |
| `codex` | `cli-codex`, `gpt-6-luna` at xhigh, fast tier | 1 |

**Which route does which slice.** `codex` writes `logic_diff.py` and reads the other tools. `go` writes `convention_check.py` and `kebab_names.py`. `vibe` writes `apply_mechanical.py`, `plan_slices.py` and the conventions file. The pilot runs on `go` and `vibe`, five files each. `devin` and `codex` each run one edit canary in a throwaway git folder. Work units: 2 pilot slices and 5 tool files.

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
| `transcriber-app/fork/` | The fork layer: pin, patches, markers, settings and README | gains one doc and one tool folder | `ls transcriber-app/fork/conversion | wc -l` prints 8 |
| `scripts/fork.sh` `TEST_FILTERS` | The gate list, 33 names today | gains up to four guard suites | `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing |
| `scripts/fork.sh` `sync_build_src` | Copies the tree to the build copy without `fork/` | unchanged | The tools never reach the build copy: `ls "$C/src/fork" 2>/dev/null | wc -l` prints 0 |
| `scripts/fork.sh` `cmd_repin` | Rebuilds the tree from the tag and the patches | unchanged in this phase | Phase 014 changes it. Here `git diff HEAD -- scripts/fork.sh` shows only `TEST_FILTERS` lines |
| The app tree under `transcriber-app/native` and `transcriber-app/scripts` | Upstream source with the patches | unchanged | `git status --short -- transcriber-app/native transcriber-app/scripts` prints nothing at the end |
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.

Setup confirms the operator's answers, seeds a work copy and records the baselines. Implementation writes the conventions file and the tools, adds the guard suites and runs the pilot and the spike. Verification runs the tool tests, the whole list, `bash scripts/fork.sh build` and the short deep review. The phase ends with a commit and push on the operator's go-ahead.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

The tools are tested with `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py'`. The app is tested with `gate "$(gate_list)"`, which must pass before and after the guard suites join the list.

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The four tools, with one mutant per lexer case | `unittest` |
| Pilot | Ten real files through the whole slice flow | Both executors, `logic_diff.py` |
| Spike | Three-way merge of converted files with upstream `main` | `git merge-file` |
| Regression | The whole filter list from the tree, before and after the guard suites | Swift Testing |
| Build | Release build, signature, settings and markers | `bash scripts/fork.sh build` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| The operator's answers to Q1 to Q8 | Internal | Green, given on 2026-12-06 | None |
| `vibe` 3.2.1 with the sign-in key and `opencode` 2 with the opencode-go login | External | Green on 2026-12-06 | The slices of that executor move to the other one |
| "Apple Development" signing identity for `fork.sh build` | Internal | Green | The build refuses with exit 2 |
| Network access to `github.com/the upstream project` for the merge spike | External | Green | The spike is skipped and reported as not run |

<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: The tools cannot be made to catch a mutant, or a guard suite turns flaky in the gate list.
- **Procedure**: Before the commit: delete `transcriber-app/fork/code-conventions.md` and `transcriber-app/fork/conversion/` and run `git restore -- scripts/fork.sh transcriber-app/fork/README.md`. After the commit: on the operator's go-ahead run `git revert --no-edit "$(cat scratch/commit.txt)"`. The app tree did not change, so nothing else needs undoing.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | Phase 012 for the commit of patch 0014 and the operator's answers | Implementation |
| Implementation | Setup | Verification |
| Verification | Implementation | Phase 014 |
<!-- /ANCHOR:phase-deps -->

---
