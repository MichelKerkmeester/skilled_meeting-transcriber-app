---
title: "Feature Specification: Phase 25: upstream-update"
description: "Since phase 014 `fork.sh repin` refuses, so an upstream release can only be taken by hand into a tree whose 710 Swift files have other names than upstream's. This phase builds the merge tool and gives `repin` its new body."
trigger_phrases:
  - "upstream update"
  - "phase 25 upstream update"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 25: upstream-update

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P0 |
| **Status** | Superseded: replaced by 076-retire-upstream-repin, closed on 2026-12-18 |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 25 of 26 |
| **Predecessor** | 024-conversation-scenarios |
| **Successor** | 026-conversion-install |
| **Handoff Criteria** | `upstream_merge.py` and its tests are in the fork layer, the tests end with `OK`, `bash scripts/fork.sh repin v0.8.6` prints `Already at v0.8.6.` and exits 0, `shellcheck` prints nothing, the fork README holds the procedure and `bash scripts/fork.sh build` ends with its unchanged `ok` line |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 25** of the Skilled Transcriber app fork improvements specification. It gives the fork its way to take an upstream release again. The tree is the source, its Swift files are renamed and its comments are converted, so an update is a three-way merge per file through the rename map. This phase builds that as a tool and a command. Phase 026 runs it as a drill against upstream `main`.

**Scope Boundary**: One new tool and its test file in `transcriber-app/fork/conversion/`, the `cmd_repin` function and one helper of `scripts/fork.sh`, one line of `cmd_status` and the fork README. No file of the app tree changes, and no upstream release is taken.

**Dependencies**:
- Phase 013 for `logic_diff.py`, `kebab_names.py` and `apply_mechanical.py`
- Phase 014 for the source-tree model, `fork-delta.txt` and the refusing `repin`
- Phase 015 for `renames.json` with its 710 entries

**Deliverables**:
- `transcriber-app/fork/conversion/upstream_merge.py` and `test_upstream_merge.py`
- `scripts/fork.sh` with the new `cmd_repin`, `swap_tree` and the usage text
- `transcriber-app/fork/README.md` section 4 with the procedure, and section 6
- One line in `USER-GUIDE.md`
- No new Swift test suite, so `TEST_FILTERS` stays unchanged

**Swarm**: 4 workers at most: 1 on `go`, 1 on `vibe`, 1 on `devin` and 1 on `codex`. Work units: 3 scratch files. `codex` writes `upstream_merge.py`. `vibe` writes its tests from the contract alone. `go` writes `cmd_repin` in a scratch copy of the script. `devin` reads the script edit against the contract, read-only. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None of its own. It is the tool for every later overlap.

**Upstream update cost**: This phase turns the cost of an upstream update from hand work per file into one command plus the conflicts. The planning simulation of 2026-12-06 counted 39 conflicted Swift files of 201 against upstream `main`, where the fork has 14 today.

**User-visible check after install**: None. The app does not change.

**Worth doing**: Yes. The operator asked for the procedure, the tooling and an honest cost, and without this phase the fork could not follow upstream.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
A three-way merge needs three versions of each file: upstream at the base, upstream at the new release and the file here. Since phase 015 the file here has another name, since phases 016 to 020 its comments differ and new upstream files arrive under names the tree does not use. Doing that by hand for 240 modified, 78 added and 13 renamed files, the count on 2026-12-06, is not workable.

### Purpose
`fork.sh repin` takes an upstream release into the converted and renamed tree as a rehearsed three-way merge, names new files by the rule, proves that no upstream change was lost and leaves only real conflicts to a person.

### Rules Applied
- The parent goal's decision D2 as amended on 2026-12-06: `UPSTREAM.json` names the upstream base, and an upstream update is a three-way merge by `fork.sh repin`. `fork.sh` keeps its four commands.
- The operator's revision brief of 2026-12-06 asks for "the procedure, the tooling (for example the rename map driving a path-rewritten diff of upstream's changes), and an honest cost".
- The Python follows `.skilled/skills/sk-code/sk-code-skilled/assets/checklists/python-checklist.md` and the shell edit passes `bash -n` and `shellcheck`.
- "Test what changed": happy path plus one edge case per public surface (`sk-code` universal quality tiers). The tool's surface is its seven file kinds, each with a test.
- The old `repin` rehearsed outside the repository and changed nothing here on a conflict. The new one keeps both properties.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ git diff --name-status -M v0.8.6 main   # upstream, shallow clone in scratch, 2026-12-06
332 changed files: 240 modified (201 Swift, 39 other), 78 added (41 Swift), 13 renamed (11 Swift), 1 deleted
$ python3 -I scratchpad/v2/merge_sim.py   # git merge-file --diff3 per modified Swift file: tree, base, main
modified Swift files the tree holds: 201. Byte-identical to the base in the tree: 178
conflicts with the tree as it is today: 14 files, 34 hunks
conflicts with a simulated conversion (header, capital, trailing comment, numbered labels): 39 files, 67 hunks
of those 39 files: 26 with one hunk, 8 with two, 5 with three or more
most hunks: DictionaryView.swift 8, CustomWordDictionary.swift 7, TranscriberController.swift 4
not simulated: the judgement layer of the swarm, which rewrites and deletes comments
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Build `upstream_merge.py` to the Design Contract, with one test per file kind on synthetic repositories
- Write the new `cmd_repin` with its rehearsal, `--resume`, the fidelity check and the swap
- Put `swap_tree` back and change the one `cmd_status` line
- Write the procedure into section 4 of the fork README and one line into `USER-GUIDE.md`
- Show that a run to the current base is a no-op and that a run on a dirty tree refuses
- Make `fork.sh status` print its `upstream  unknown` line and exit 0 when upstream cannot be reached. Today it exits 1 with a git error, because listing upstream's tags fails under `set -euo pipefail`. The operator moved this item here from phase 014 on 2026-12-06
- Make `logic_diff.py` in folder mode find `UPSTREAM.json` under `fork/`, so it applies the remove list, and drop from `fork-delta.txt` the `only-old` line for the script under `skills/` that is there for that reason alone. The operator moved this item here from phase 014 on 2026-12-06
- Reword the stale comment in `verify_app` of `scripts/fork.sh`, at line 194 on 2026-12-06, that still says `or the patch did not land`. Phase 014 kept that function byte-identical, so the comment stayed. The operator moved this item here from phase 014 on 2026-12-06

### Out of Scope
- Taking an upstream release - the base stays at `v0.8.6`, and no newer release existed on 2026-12-06
- A run against upstream `main` on real files - phase 026 does that as a drill in a scratch copy
- Picking a single upstream commit or pull request into the tree - the tool merges from the recorded base to a target, nothing in between
- A fifth `fork.sh` command - `--resume` is a flag of `repin`
- Resolving conflicts by a model without review - a conflict in a fork feature is a person's call

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/fork/conversion/upstream_merge.py` | Create | Three-way merge of upstream's changes into the tree, through the rename map |
| `transcriber-app/fork/conversion/test_upstream_merge.py` | Create | One test per file kind on synthetic repositories |
| `transcriber-app/fork/conversion/README.md` | Modify | Two key file rows |
| `scripts/fork.sh` | Modify | New `cmd_repin`, `swap_tree` back, one `cmd_status` line, usage and exit codes. Also `status` with upstream unreachable and the stale comment in `verify_app`, both moved here from phase 014 by the operator on 2026-12-06 |
| `transcriber-app/fork/conversion/logic_diff.py` | Modify | Folder mode also finds `UPSTREAM.json` under `fork/`. Moved here from phase 014 by the operator on 2026-12-06 |
| `transcriber-app/fork/conversion/test_logic_diff.py` | Modify | One test for a pin file under `fork/`. Moved here from phase 014 by the operator on 2026-12-06 |
| `transcriber-app/fork/conversion/fork-delta.txt` | Modify | Loses the one `only-old` line for the script under `skills/`. Moved here from phase 014 by the operator on 2026-12-06 |
| `transcriber-app/fork/README.md` | Modify | Section 4 with the procedure, section 3 and section 6, one line in the change table |
| `USER-GUIDE.md` | Modify | One line: how an upstream release is taken now |
| `references/history-and-open-items.md` | Modify | One dated timeline line |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `upstream_merge.py` handles a modified, an added, a deleted, a renamed, a skipped and a binary file as the Design Contract states, each proven by a test on a synthetic repository. |
| REQ-002 | The tool writes only inside `--tree`, the rename map and the report, and never touches a path under `fork/` or of the `remove` list. |
| REQ-003 | `bash scripts/fork.sh repin v0.8.6` prints `Already at v0.8.6.` and exits 0, and `repin` on a tree with an uncommitted change under `transcriber-app/` exits 2. Neither changes a file. |
| REQ-004 | A rehearsal with a conflict exits 1, prints `Nothing in this repo changed.` and leaves `git status --short` as it was. This is shown in a scratch copy of this repository with its own cache folder. |
| REQ-005 | The fidelity check fails a merge result in which an upstream change is missing, shown by a test that drops one merged hunk. |
| REQ-006 | `sync_build_src`, `run_tests`, `verify_app`, `verify_markers`, `cmd_build` and `cmd_install` are byte-identical to the commit before, and `bash scripts/fork.sh build` ends with the unchanged `ok` line. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-007 | Section 4 of the fork README states the six steps of the procedure and what stays manual, and `USER-GUIDE.md` points to it. |
| REQ-008 | The short deep review ran with two lineages of three iterations, and each P0 or P1 finding is fixed or answered. |
| REQ-009 | When upstream cannot be reached, `bash scripts/fork.sh status` prints its `upstream  unknown` line and exits 0, where it exited 1 with a git error. The operator moved this item here from phase 014 on 2026-12-06. |
| REQ-010 | `logic_diff.py` in folder mode finds `UPSTREAM.json` under `fork/` of a compared folder and applies its remove list, a test holds it to that, `fork-delta.txt` no longer holds the `only-old` line for the script under `skills/` and `delta_check` still prints `delta=same`. The operator moved this item here from phase 014 on 2026-12-06. |
| REQ-011 | The comment in `verify_app` that says `or the patch did not land` says what the settings check proves now. It is the one change in `verify_app`, so for that function the byte check of REQ-006 allows this one comment line and nothing else. The operator moved this item here from phase 014 on 2026-12-06. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `python3 -I -m unittest discover -s transcriber-app/fork/conversion -p 'test_*.py' 2>&1 | tail -n 1` prints `OK`.
- **SC-002**: `bash scripts/fork.sh repin v0.8.6; echo "exit=$?"` prints `Already at v0.8.6.` and `exit=0`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The merge silently drops or doubles an upstream change | High | The fidelity check compares the merged tree with upstream at the target and allows a logic difference only in the files of `fork-delta.txt` and of the report. A test drops a hunk and expects the failure |
| Risk | The new `repin` damages the tree on a failure half way | High | Everything up to the swap happens in a copy under the cache. `swap_tree` moves the old tree aside and puts it back when the move fails, as the old script did |
| Risk | A file is merged under the wrong name because the rename map is stale | High | The tool refuses when a path of the map does not exist in the tree. Every added and renamed file updates the map in the same run |
| Risk | The tool is tested on synthetic repositories only and meets something else on real upstream | Medium | Phase 026 runs it against upstream `main` in a scratch copy and records the result before the block is closed |
| Risk | `git merge-file` reports a conflict where two edits are next to each other, so comment conversions conflict more than they must | Medium | Measured in planning: 25 more files than today. The procedure says how to resolve a comment conflict in a minute. A smarter merge is not built |
| Dependency | Network access to `github.com/the upstream project` | A rehearsal cannot clone | `repin` dies before it changes a file, as today |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The tool merges 240 modified files in under 2 minutes on this Mac. The simulation of 2026-12-06 ran 402 such merges in one command.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: A run that stops for any reason leaves this repository as it was. Only step 9, the swap, changes it.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: a target equal to the base merges nothing and prints `Already at <tag>.`
- Maximum input: the upstream diff of 2026-12-06 holds 332 changed files. The compare view of the hosting site caps at 300, which is why the tool reads git and not that view.
- Failure path: a conflict exits 1 with the report and the two lines of step 4, and `--resume` refuses while a marker line is left.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 16/25 | One tool of about 300 lines with tests, and about 110 lines of shell |
| Risk | 22/25 | It writes the whole tree at step 9 and decides what an upstream update keeps |
| Research | 14/20 | The merge was simulated in planning. The fidelity check is new |
| **Total** | **52/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- None open. The two questions of planning are the first two decisions below.

### Decisions taken during the build

- `repin` accepts release tags only, `latest` or `vX.Y.Z`. A branch or commit target is not built. Taken as recommended under the operator's overnight instruction.
- Every conflict is left to a person, comment-only ones too. The trial run measured 108 of 145 hunks where the fork side differs from the base only in comments and blank lines, which is the case a later tool could take. Taken as recommended under the operator's overnight instruction.
- The fidelity check is a mode of `upstream_merge.py`, not a second script. Taken as recommended under the operator's overnight instruction.
- Mentions of `LLM.swift` are not rewritten, because it is also an outside library's name. Taken as recommended under the operator's overnight instruction.
- A conflict that leaves no marker does not block `--resume`, since keeping the file can be the right answer. `repin` names each one at the stop and again on `--resume`. Taken as recommended under the operator's overnight instruction.
- An earlier rehearsal of the same tag is numbered and never deleted. The plan kept one. The review showed that a second retry deleted hand work. Taken as recommended under the operator's overnight instruction.
- `--resume` refuses when `transcriber-app/` changed since the rehearsal, or when a state file is missing. Taken as recommended under the operator's overnight instruction.
- The swap and the gate inside `repin` run in a subshell that keeps errexit, so `swap_tree` and `run_tests` stay as the plan requires and a failed step still stops the run. Taken as recommended under the operator's overnight instruction.
- `fork-delta.txt` loses 15 `only-old` lines, not 1, because all of them are in the remove list. Taken as recommended under the operator's overnight instruction.
- The runs of T013 to T015 are made in a scratch clone with the phase files committed there. Taken as recommended under the operator's overnight instruction.
- `logic_diff.py` also memoizes its rename matcher. The merge of the trial pair went from 200 to 33 seconds and the delta check from about 12 minutes to 13 seconds, with identical output. Taken as recommended under the operator's overnight instruction.
<!-- /ANCHOR:questions -->

---
