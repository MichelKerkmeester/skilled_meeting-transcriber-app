---
title: "Goal: The tree becomes the source of the fork"
description: "The durable directive this packet executes against and the criteria that decide when it is done."
trigger_phrases:
  - "packet goal"
  - "durable directive"
  - "completion criteria"
  - "goal binding"
importance_tier: "important"
contextType: "planning"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/014-fork-model-switch"
    last_updated_at: "2026-12-06T23:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Recorded commit 7170b88, pushed, and checked the criteria the phase docs confirm"
    next_safe_action: "Start phase 015 015-file-names"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: The tree becomes the source of the fork

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make `transcriber-app/` the source of the fork: prove it equals the pinned tag plus the patches, record its logic delta against upstream, stop `fork.sh` from regenerating it and keep `fork.sh build` and `fork.sh install` working unchanged.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | From this phase on `transcriber-app/` is edited directly and every change is a commit on `main`. The patch folder is deleted here, after the last proof that reads it. The files stay in git history, and `UPSTREAM.json` names the commit |
| D2 | `UPSTREAM.json` keeps `tag` and `commit` as the upstream base of later three-way merges and gains `model`, `source_since` and `last_generated_commit` |
| D3 | `fork.sh` keeps its four commands. `repin` refuses with exit 2 until phase 025. The build, test, verify and install functions do not change by one byte |
| D4 | `fork-delta.txt` records which code files differ in logic from the upstream base, and `features.tsv` lists the fork features by name. `markers.json` is keyed by those names with its literals unchanged, so the marker check proves the same as before |
| D5 | The phase ends with a commit and push, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `scratch/provenance.txt` of this phase records that a fresh clone of `v0.8.6` with every patch file of that moment equals the tree, with the count and the commit id
- [x] `bash scripts/fork.sh repin latest; echo "exit=$?"` prints `exit=2` and `git status --short` is unchanged by it
- [x] `sed -n '/^cmd_repin() {/,/^}/p' scripts/fork.sh | grep -c 'swap_tree\|git archive\|apply --3way'` prints 0
- [x] `python3 -I transcriber-app/fork/conversion/logic_diff.py` in folder mode, from the upstream base to `transcriber-app` with `--expect transcriber-app/fork/conversion/fork-delta.txt`, ends with a line that starts with `delta=same`
- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and ends with `fork settings, fork markers`, and `swift test` over the whole filter list exits 0
- [x] `test ! -e transcriber-app/fork/patches` succeeds, `git grep -lE 'fork/patches|PATCH_DIR|patch_files' -- . ':!specs' ':!references/history-and-open-items.md'` prints `transcriber-app/fork/README.md` only and the literals of `markers.json` equal those of the commit before
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git branch -r --contains "$(cat scratch/commit.txt)" | wc -l` prints 1 or more
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-06 with operation `phase-add`, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Provenance | Done | 2026-12-06: 16 patches on a clone of `v0.8.6` equal the tree, `diff lines: 0`, at commit `c5f9dd3`. `scratch/provenance.txt` |
| Refusal | Done | `bash scripts/fork.sh repin latest; echo "exit=$?"` printed the refusal and `exit=2`, and `git status --short` was unchanged. The grep of `cmd_repin` printed 0 |
| Delta | Done | The folder comparison with `--expect` ended with `delta=same files=54` |
| Build and gate | Done | The build's last line starts with `ok` and ends with `fork settings, fork markers`. `swift test` over the filter list: 906 tests in 43 suites passed, exit 0 |
| Folder gone, no reader | Done | `test ! -e transcriber-app/fork/patches` succeeded, the `git grep` printed `transcriber-app/fork/README.md` only and the marker literals equal those of `HEAD`. `scratch/readers.txt` |
| Commit and push | Done | 2026-12-06: commit `7170b88`, pushed. `main` and `origin/main` are both at `7170b88` and `scratch/commit.txt` holds its full id. `git branch -r --contains 7170b88 \| wc -l` prints 2. The `git status` half of the last criterion is not confirmed: when this row was written it listed `transcriber-app/fork/conversion/renames.json` as changed, an edit made after this commit |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Files outside the plan's list | The build of 2026-12-06 changed `kebab_names.py`, its test file and the tool README, because the tool named the patch folder, and three cells of `scripts/README.md`, because the gate review asked for it. Both are named in `implementation-summary.md` and are questions for the operator |
| Review verdict | Part `013-phase-reviews-pt-08` ended with FAIL on the coverage gate of one lineage. P0 0, P1 2: one fixed, one answered because `HEAD` has the same defect |
| Open questions for the operator | Fix `status` offline in `fork.sh` with one line? Reword the three stale comments in `fork.sh`, one of them in a function that must stay byte-identical? Keep the tool edit and the `scripts/README.md` cells? Fix `logic_diff.py` so it finds the pin file under `fork/`? |
<!-- /ANCHOR:log -->
