---
title: "Feature Specification: Phase 26: conversion-install"
description: "Each conversion phase proves its own commit. Nothing yet proves the converted app as a whole, and the upstream update has only run on synthetic files. This phase proves the whole, drills an update against upstream `main` and reaches install point E."
trigger_phrases:
  - "conversion install"
  - "phase 26 conversion install"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 26: conversion-install

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the install at point E, the user check and the 46-scenario sample deferred to the operator |
| **Created** | 2026-12-06 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 26 of 26 |
| **Predecessor** | 029-app-intents-build |
| **Successor** | None |
| **Handoff Criteria** | `scratch/whole-app.txt` holds `delta=same`, `violations=0` and a `logic_changes` line that names only the two manifests, `scratch/repin-drill.txt` holds the measured conflicts and three timed fixes and install point E is recorded in `scratch/install-E.txt` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 26** of the Skilled Transcriber app fork improvements specification. It is the last of the eleven conversion phases. It changes no file of the app tree. It proves the whole conversion in one pass, measures on real upstream what an update costs and ends with the one install of this block.

**Scope Boundary**: Checks, one drill in a scratch copy, two documentation edits and the operator's install. No file of the app tree changes and no upstream release is taken.

**Dependencies**:
- Phases 013 to 022, each committed
- The operator, for the install

**Deliverables**:
- `scratch/whole-app.txt` with the proof lines
- `scratch/repin-drill.txt` with the drill's report, the conflict kinds and three timed fixes
- The measured cost in section 4 of `transcriber-app/fork/README.md`
- `scratch/install-E.txt` with the undo line of the install

**Swarm**: 3 workers at most: 1 on `go`, 1 on `vibe`, 1 on `devin` and 0 on `codex`. Work units: 3 drill files. One conflicted file per DeepSeek worker, in a scratch git folder. The counts follow the independent slices of this phase, one file in exactly one slice and one slice in one worktree, with a cap of 20. No route documents a rate limit, so the first wave starts half the workers.

**Upstream overlap**: None of its own. The drill measures the overlap of the whole converted tree with upstream `main`.

**Upstream update cost**: This phase is where the cost of an upstream update is measured on the real tree and written down. The planning simulation of 2026-12-06 is the number to beat or confirm: 39 conflicted Swift files with 67 hunks.

**User-visible check after install**: After install point E the app starts, one dictation types its text and one recorded meeting saves its transcript and notes, all as before the install. The conversion adds no feature, so nothing else is new. The operator also runs a sample by hand: 40 scenarios of the app's playbook and 6 conversation scenarios of the skill's playbook.

**Worth doing**: Yes. A harder upstream update is accepted, a broken one is not, and only a drill on real upstream tells the two apart.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Phases 015 to 021 each prove one step. Nobody has compared the tree at the end with the tree before the first rename in one pass, the full test suite has not run since phase 013 and the merge tool of phase 025 has only met synthetic files. The parent spec states a cost for an upstream update that comes from a simulation.

### Purpose
The whole conversion is proven in one pass, the upstream update is drilled against real upstream with its cost on file and the converted app is installed.

### Rules Applied
- "A command is evidence only once its output AND exit status are read" and "Baseline before no regressions: capture the starting numbers, rerun the WHOLE gate, report the delta" are the verification standards this phase applies. They come from the framework's verification section.
- sk-code: "Alignment drift is a verification gate." (`.skilled/skills/sk-code/sk-code-skilled/SKILL.md` section 4). Its Swift form here is `convention_check.py` over the whole tree.
- The operator's revision brief of 2026-12-06: "Keep a repin drill in the last phase that measures it."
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
$ ls transcriber-app/fork/patches | wc -l
14   # on 2026-12-06. The folder is deleted in phase 014
full unfiltered swift test: never run in this fork. Phase 013 records the first one
upstream_merge.py on real upstream: never run. Phase 025 tests it on synthetic repositories
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Compare the tree with the last generated commit over all conversion commits with `logic_diff.py` and the rename map
- Run `delta_check` and `convention_check.py` over the whole tree
- Run the full unfiltered `swift test` and compare it with the baseline of phase 013
- Drill `upstream_merge.py` against upstream `main` in a scratch copy, and time the fix of three conflicts
- Write the measured cost into the fork README and reach install point E

### Out of Scope
- A real upstream update - the base stays at `v0.8.6`. The drill's tree is thrown away
- Any new conversion - a gap found here goes back to the phase that owns the file
- Resolving all of the drill's conflicts - three are enough to time the kinds
- Upstream issues or pull requests

### Files to Change

Source paths are relative to the system folder. `$S` is `transcriber-app/native/sources` and `$T` is `transcriber-app/native/tests/transcriber-tests`. Counts were measured on 2026-12-06 at commit `dce2325`, with patches 0001 to 0014 applied.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/fork/README.md` | Modify | Section 4 gains the measured cost of the drill. One line in the change table |
| `references/history-and-open-items.md` | Modify | One dated timeline line with the measured cost, and the open items the block settles |
| `specs/system/010-app-fork-improvements/026-conversion-install/scratch/whole-app.txt` | Create | The proof lines of the whole conversion |
| `specs/system/010-app-fork-improvements/026-conversion-install/scratch/repin-drill.txt` | Create | The drill's report and the timed fixes |
| `specs/system/010-app-fork-improvements/026-conversion-install/scratch/install-E.txt` | Create | The undo line of the install |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables. A new requirement takes the highest REQ id plus one. validate.sh does not link ids between files.

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | `logic_diff.py` from the last generated commit to `HEAD`, over `transcriber-app/native` and `transcriber-app/scripts` with the rename map, reports a logic difference only in the two `Package.swift` files, whose changed lines are `exclude` entries and test file names. |
| REQ-002 | `delta_check` prints `delta=same` and `convention_check.py` over the whole tree prints `violations=0`. Every file that kept only the mechanical layer is named in `scratch/whole-app.txt`. |
| REQ-003 | The whole filter list passes from the tree, `bash scripts/fork.sh build` ends with its `ok` line and the full unfiltered `swift test` fails no test that passed in the baseline of phase 013. |
| REQ-005 | The drill ran in a scratch copy with its own cache. The tree, the map, the delta file and the pin file of this repository are unchanged by it. |
| REQ-009 | The operator ran the sample of 40 app scenarios and 6 conversations by hand at install point E, and no result is `FAIL`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | `scratch/repin-drill.txt` holds the last line of `upstream_merge.py` against upstream `main`, the conflicted files by kind and three timed fixes, each ending with a merged file that has no marker line. |
| REQ-006 | Section 4 of the fork README states the measured cost: the conflicted files, the share that is comment-only and the minutes per kind. |
| REQ-007 | Install point E is reached by the operator: `scratch/install-E.txt` holds a `To undo:` line and the user check is recorded. |
| REQ-008 | The short deep review of the whole conversion ran with two lineages of three iterations, and each P0 or P1 finding is fixed or answered. |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `delta_check | tail -n 1` prints a line that starts with `delta=same`.
- **SC-002**: `bash scripts/fork.sh status` prints an `installed` line with `fork build` after install point E.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The whole-app comparison finds a logic change that a phase's own proof missed | High | The file goes back to the phase that owns it and is fixed by one more commit there. This phase does not close until the comparison is clean |
| Risk | The full unfiltered run fails tests for reasons of this Mac, such as locale or a missing model | Medium | It is compared with the baseline of phase 013 test by test. Only a test that passed there and fails here counts |
| Risk | The drill shows far more conflicts than the simulation | High | That is the cost the operator accepted, now as a number. The README states it plainly, and the open question below asks whether it is acceptable |
| Risk | The drill writes into this repository or the shared cache | Medium | It runs the tool on a copy made with `rsync` in a scratch folder and never calls `fork.sh repin` |
| Dependency | The operator, to quit Skilled Transcriber and run the install | Install point E stays open | Every other task is done first and the phase reports what is left |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:nfr -->
## L2: NON-FUNCTIONAL REQUIREMENTS
<!-- /ANCHOR:nfr -->

### Performance
- **NFR-P01**: The whole-app `logic_diff.py` run finishes in under 2 minutes.

### Security
- **NFR-S01**: No dispatch brief holds meeting content, a personal name, an email address or a key. A brief names upstream source paths and convention rules only.

### Reliability
- **NFR-R01**: The drill never touches `transcriber-app/`, `scripts/fork.sh` or `~/Library/Caches/transcriber-fork`.

---

<!-- ANCHOR:edge-cases -->
## L2: EDGE CASES

- Empty input: if upstream `main` equals the base, the drill reports `merged=0` and the three fixes are taken from the unit tests' conflict case.
- Maximum input: the full unfiltered run covers all 238 test files of `TranscriberTests`.
- Failure path: a logic change found here blocks the phase. The file goes back to the phase that owns it.
<!-- /ANCHOR:edge-cases -->

---

<!-- ANCHOR:complexity -->
## L2: COMPLEXITY ASSESSMENT

| Dimension | Score | Notes |
|-----------|-------|-------|
| Scope | 10/25 | Checks, one drill and two documentation edits |
| Risk | 16/25 | The last gate before an install |
| Research | 12/20 | The cost of an update is measured on real upstream for the first time |
| **Total** | **38/70** | **Level 2** |
<!-- /ANCHOR:complexity -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered on 2026-12-06, question Q5: one install, at point E after this phase.
- Open after the drill: is the measured cost of an upstream update acceptable? If the operator says no, the conversion commits can be reverted newest first, down to and including the renames of phase 015. The source-tree model of phase 014 can stay either way. Measured on 2026-12-09: 49 conflicted files against 16 without the conversion, about 1 to 2 hours of conflict work for an update of that size, about half an hour of it from the conversion.

Decisions of 2026-12-09, each taken as recommended under the operator's overnight instruction. The operator may reverse any of them.

- The measured cost is treated as acceptable for this phase: the work goes on to install point E. The question above stays the operator's to answer.
- AC-001 is superseded by AC-010 (ADR-001 of `decision-record.md`): the comparison also names later approved changes.
- The comparison ran on a scratch clone of the two `transcriber-app` trees, because the command as written maps no rename from the system folder.
- The full suite was also compared with the tree of the baseline, skipping the suites that end the test process, because the baseline holds no passed test.
- The `go` review lineage ran on `cli-pi`, the operator's `go` route, where the plan names `cli-opencode`.
- `devin` was not used: its weekly quota is spent.
<!-- /ANCHOR:questions -->

---
