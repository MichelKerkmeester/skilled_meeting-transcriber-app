---
title: "Feature Specification: Phase 14: fork-model-switch"
description: "The tree under `transcriber-app/` is generated from an upstream tag and a stack of patches, so a direct edit is lost at the next repin. This phase makes the tree the source of the fork and deletes the patch folder, by the operator's answer to question Q1."
trigger_phrases:
  - "fork model switch"
  - "phase 14 fork model switch"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 14: fork-model-switch

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0 |
| **Status** | Complete |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 14 of 26 |
| **Predecessor** | 013-code-conventions |
| **Successor** | 015-file-names |
| **Handoff Criteria** | `UPSTREAM.json` holds `"model": "source-tree"`, `fork-delta.txt` is on file, `bash scripts/fork.sh repin latest` exits 2 and changes nothing, `bash scripts/fork.sh status` prints a `base` line and `bash scripts/fork.sh build` ends with its unchanged `ok` line, `transcriber-app/fork/patches/` is gone and nothing reads it |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 14** of the Skilled Transcriber app fork improvements specification. It is the phase that changes the fork model. Before it, `transcriber-app/` is upstream at the pin plus the patches and is never edited by hand. After it, `transcriber-app/` is edited directly, every change is a commit on `main` and the patch files are deleted and stay in git history. No file of the app tree changes in this phase.

**Scope Boundary**: `scripts/fork.sh`, `transcriber-app/fork/UPSTREAM.json`, `transcriber-app/fork/README.md`, two new files in `transcriber-app/fork/conversion/` and one row of `references/system-map.md`. The patch folder is deleted. `markers.json` is keyed by feature name and its literals stay unchanged. `settings.json` and the whole app tree stay byte-identical.

**Dependencies**:
- Phase 013 for `logic_diff.py` in folder mode and for the merge spike result
- The operator's answer to question Q1 of `../spec.md`: the tree becomes the source

**Deliverables**:
- `scripts/fork.sh` with the nine named changes
- `transcriber-app/fork/UPSTREAM.json` with the model, the date and the last generated commit
- `transcriber-app/fork/conversion/fork-delta.txt` and an empty `renames.json`
- `transcriber-app/fork/README.md` rewritten for the source-tree model, with the fork features listed in a table and a change table
- `scratch/provenance.txt` with the last proof that the tree equals the tag plus the patches
- `transcriber-app/fork/features.tsv`, `markers.json` keyed by feature name and no `transcriber-app/fork/patches/`

**Swarm**: 3 workers at most: 1 on `go`, 1 on `vibe`, 0 on `devin` and 1 on `codex`. Work units: 2 scratch files. `codex` makes the nine changes in a scratch copy of `fork.sh`. `go` reads that edit against the contract, read-only. `vibe` writes the README sections. Each works in a scratch git folder that holds one file. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None. Upstream ships no `fork/` folder and no `fork.sh`.

**Upstream update cost**: This phase ends the old repin. Between this phase and phase 025 an upstream release can only be taken by hand, with the procedure the README states. Phase 025 makes it a command again.

**User-visible check after install**: None. The built app is byte-for-byte the product of the same source, so nothing changes for the operator.

**Worth doing**: Yes. It is the operator's answer to question Q1, and every later phase edits the tree directly.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`fork.sh repin` rebuilds `transcriber-app/` from the upstream tag and the patch files and swaps the whole tree. The fork README says `Edit a patch, never the tree`. With that in place a renamed or converted file would be deleted by the next repin, and nothing but the patches says what the fork changes.

### Purpose
The tree is the source of the fork: nothing regenerates it, the build and the install work as before, the fork's delta against upstream is on file in a form that survives renames and the docs say how the fork works now.

### Rules Applied
- Goal decision D1 said until now: `transcriber-app/` takes no hand edit. Goal decision D2 said: the pin stays and no new `fork.sh` command. The operator's answer to question Q1 on 2026-12-06 replaces both, and the parent goal was amended that day.
- `scripts/` was out of scope for the conversion. The operator ruled on 2026-12-06 that the `fork.sh` changes this model forces are in scope, and asked that they be named. The Design Contract names nine. The operator kept two more: a guarded marker count in `status` and the usage string in `main`.
- The shell rules of sk-code apply to the edit: `bash -n` and `shellcheck` print nothing, and no comment names a packet or a task (`.skilled/skills/sk-code/sk-code-skilled/references/shell/`).
- "Check before acting, act with a rollback, verify after acting" (`AGENTS.md` of this system, section Enforcement).
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ sed -n '8,10p' scripts/fork.sh   # 2026-12-06
# Edit a patch, never the tree: a repin rebuilds the tree from upstream plus
# the patches and carries only transcriber-app/fork/ across, so any other hand edit
# inside transcriber-app/ would be lost.
$ grep -n 'swap_tree\|patch_files' scripts/fork.sh | wc -l
5   # swap_tree: defined once, called once by cmd_repin. patch_files: defined once, used by status and repin
$ sed -n '/^cmd_repin() {/,/^}/p' scripts/fork.sh | wc -l
94   # the body that rebuilds the tree. swap_tree holds 17 more lines
$ python3 -c "import json; print(sorted(json.load(open('transcriber-app/fork/UPSTREAM.json'))))"
['commit', 'pinned_on', 'remove', 'repository', 'tag']
$ python3 -c "import json; print(len(json.load(open('transcriber-app/fork/markers.json'))))"
11   # one literal per patch from 0003 to 0014 except 0007. cmd_build reads the built binary for each
$ ls transcriber-app/fork/patches | wc -l
14
$ grep -c 'verify_app\|verify_markers' scripts/fork.sh
5   # both read the built app only. Neither reads a patch file
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Prove that the tree equals the pinned tag plus the patches, and record the commit
- Write `fork-delta.txt` from the upstream base and the tree, and an empty rename map
- Make the nine named changes to `scripts/fork.sh`
- Add the model fields to `UPSTREAM.json`
- Rewrite the fork README and the one row of the system map for the new model
- Write `features.tsv`, rekey `markers.json` by feature name, record the last commit that holds the patches and delete `transcriber-app/fork/patches/`
- Prove that nothing in the repository still reads the patch folder

### Out of Scope
- Any file of the app tree - phases 015 to 021 edit it
- The new `repin`, a three-way merge - phase 025 builds it, with its tool and tests
- Editing the docs of phases 001 to 012 - their patch paths are historical, and `../spec.md` says in which commit the files live
- `settings.json` - it stays as it is
- The literals of `markers.json` - only its keys change
- A new `fork.sh` command - the four commands stay

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/TranscriberNative/Sources` and `$T` is `transcriber-app/native/TranscriberNative/Tests/TranscriberTests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `scripts/fork.sh` | Modify | Header text, `cmd_repin` refuses, `swap_tree`, `PATCH_DIR` and `patch_files` removed, `cmd_status` wording, two marker messages, three comments, usage and exit codes |
| `transcriber-app/fork/UPSTREAM.json` | Modify | New keys `model`, `source_since`, `last_generated_commit` and `patches_last_commit`. `tag`, `commit` and `remove` stay |
| `transcriber-app/fork/conversion/fork-delta.txt` | Create | The code files whose logic differs from the upstream base, by upstream path |
| `transcriber-app/fork/conversion/renames.json` | Create | An empty map, `{}`. Phase 015 fills it |
| `transcriber-app/fork/README.md` | Modify | Sections 1, 2, 3, 4 and 6 for the source-tree model, the fork feature table in place of the patch rows, the line that says where the patch files live in history and a change table |
| `references/system-map.md` | Modify | The Build row: the tree is the source. The patch folder is no longer named as a live path |
| `references/history-and-open-items.md` | Modify | One dated timeline line and the settled decision |
| `transcriber-app/fork/features.tsv` | Create | One row per fork feature: name, historical patch number and kind |
| `transcriber-app/fork/markers.json` | Modify | Keys become feature names. Every literal stays byte for byte |
| `transcriber-app/fork/patches/` | Delete | Every patch file, the count read at run time. The content stays in git history |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Before any edit, a fresh clone of the pinned tag with the patches applied and the `remove` paths dropped equals the tree, and `scratch/provenance.txt` records that with the commit id of this repository. |
| REQ-002 | `bash scripts/fork.sh repin latest` and `bash scripts/fork.sh repin v0.8.5` exit 2, print the refusal and leave `git status --short` unchanged. |
| REQ-003 | `bash scripts/fork.sh build` ends with the same `ok` line as before, and `verify_app`, `cmd_build`, `cmd_install`, `sync_build_src` and `run_tests` are byte-identical to the commit before. |
| REQ-004 | `transcriber-app/fork/conversion/fork-delta.txt` lists the code files whose logic differs from the upstream base, every listed file is named in a patch and `delta_check` prints `delta=same`. |
| REQ-008 | No file under `transcriber-app/native` or `transcriber-app/scripts` changes, `settings.json` is byte-identical, and the literals of `markers.json` are the same list as in the commit before. |
| REQ-010 | `transcriber-app/fork/patches/` is gone, `features.tsv` holds one row per patch file that existed, `UPSTREAM.json` names the last commit that holds them, and `git show` of that commit prints every patch file. |
| REQ-011 | Nothing still reads the patch folder: no tracked file outside the specs and the timeline names it but the one README line, `fork.sh` holds no `PATCH_DIR` and no `patch_files`, and status, the gate and the build pass without it. |
| REQ-012 | Every key of `markers.json` is a `name` of `features.tsv`, and the build's marker check passes on those keys. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | `bash scripts/fork.sh status` exits 0 with no patch folder, and its first line starts with `base` and holds `tree is the source` and `fork feature marker(s)`. |
| REQ-006 | `UPSTREAM.json` parses, keeps `tag`, `commit`, `repository` and `remove` unchanged and holds `model`, `source_since` and `last_generated_commit`. |
| REQ-007 | The fork README no longer says `never the tree`, states the model in its overview, shows the fork features in one table from `features.tsv`, holds exactly one line that names `fork/patches`, with the commit that holds the files, and tells how to take an upstream release by hand until phase 025. |
| REQ-009 | The short deep review ran with two lineages of three iterations, and each P0 or P1 finding is fixed or answered. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `bash scripts/fork.sh repin latest; echo "exit=$?"` prints the refusal and `exit=2`.
- **SC-002**: `bash scripts/fork.sh build > "$C/build-last.log" 2>&1 && tail -n 1 "$C/build-last.log"` prints a line that starts with `ok` and ends with `fork settings, fork markers`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The old `repin` body stays reachable and regenerates the tree after a later phase, which would delete the conversion | High | The refusal is the first statement of `cmd_repin` and the old body is deleted, not skipped. A check greps the function for `swap_tree` and `git archive` and must print 0 |
| Risk | The tree already differs from the tag plus the patches, so the model starts from an unknown state | High | The provenance check runs first. A difference stops the phase before any edit |
| Risk | An edit to `fork.sh` changes the build or the install by accident | High | The five functions that build, test, verify and install are compared byte for byte with the commit before. The build runs after the edit |
| Risk | The operator wants the patch model back after later phases landed | Medium | Possible only by going back to the commit in `last_generated_commit`, which loses every later change to the tree. The README says so |
| Risk | `fork-delta.txt` misses a file, so a later logic change in it would look like a known difference | Medium | The list is cross-checked against the `diff --git` lines of the patches in both directions, and each mismatch is explained in `scratch/provenance.txt` |
| Dependency | The merge spike of phase 013 | A far worse conflict rate than the simulation makes the operator's choice worth a second look | The result is reported with phase 013, before this phase starts |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: `delta_check` over the whole tree finishes in under 2 minutes.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: `fork.sh` refuses a repin before it reads the network, creates a folder or touches a file.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: `bash scripts/fork.sh repin` with no argument refuses the same way, with exit 2.
- Maximum input: `delta_check` compares all 789 code files of the tree with the upstream base.
- Failure path: a tree that differs from the tag plus the patches prints the differing paths from `diff -rq`, and the phase stops with the task marked `[B]`.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 10/25 | One script, one JSON file, two new small files and one README |
| Risk | 20/25 | It changes how the fork is kept, and a mistake in `fork.sh` can delete the tree or break the install |
| Research | 10/20 | The script and its callers were read in planning |
| **Total** | **40/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, question Q1: the tree becomes the source.
- Answered on 2026-12-06: `Delete the old patches`. The folder is removed in this phase, after the provenance check. The plan first kept the files in place.
- Settled by that answer: the keys of `markers.json` become feature names. The literals do not change.
- Not known until run time: how many patch files exist. 14 on 2026-12-06, more after the dictionary corpora.
<!-- /ANCHOR:questions -->

---
