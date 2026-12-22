---
title: "Goal: Every Swift file named in kebab-case"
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
    packet_pointer: "system/010-app-fork-improvements/015-file-names"
    last_updated_at: "2026-12-07T12:00:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Logged commits 37f1289 and 737fbfe and the rulings of 2026-12-07"
    next_safe_action: "Nothing is left in this phase. Phase 016 may start"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-06"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Accept all four, 2026-12-07"
      - "Accept the proof, no review, 2026-12-07"
      - "Add iPhone and QoL, 2026-12-07"
---
# Goal: Every Swift file named in kebab-case

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Rename all Swift files of the forked app but `main.swift` and `Package.swift` to kebab-case with `git mv` in one commit that changes no content, update every reference in a second commit and keep a rename map, with no logic change.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The kebab rule is the one in `kebab_names.py`, with its list of brand words. The list had six words on 2026-12-06 and has eight since the operator's answer of 2026-12-07 `Add iPhone and QoL`. `main.swift` and `Package.swift` keep their names. No type, function, module or folder is renamed |
| D2 | Commit 1 holds the moves alone, so git records each as a pure rename. Commit 2 holds the reference updates. Both are pushed together |
| D3 | `transcriber-app/fork/conversion/renames.json` maps each old path to its new one, for the upstream update of phase 025 |
| D4 | The moves and the reference rewrite are made by script. Workers only hunt for references, read-only |
| D5 | The phase ends with its two commits and a push, which wait for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `git show -M100% --name-status --format= "$(tail -n 1 scratch/commit.txt)~1" | grep -vc '^R100'` prints 0 and the same command with `grep -c '^R100'` prints 712, with `scratch/commit.txt` of this phase. The planned count was 710
- [x] `git ls-files 'transcriber-app/*.swift' | sed 's#.*/##' | grep -vxE 'main\.swift|Package\.swift' | grep -c '[A-Z_]'` prints 0
- [x] `python3 -I transcriber-app/fork/conversion/logic_diff.py` over both commits on `transcriber-app/native` and `transcriber-app/scripts`, with the paths of `transcriber-app/fork/conversion/renames.json` prefixed by `transcriber-app/`, lists only the workflow `swift.yml` and `ForkQueryPlanTests.swift` and ends with `logic_changes=2`. The planned `logic_changes=0` was reworded by the operator's answer of 2026-12-07
- [x] `python3 -I transcriber-app/fork/conversion/kebab_names.py refs transcriber-app/fork/conversion/renames.json . | grep -vc 'fork/patches/\|history-and-open-items.md'` prints 1511, all in the 14 files of `scratch/old-names-left.txt` that hold old names by design. The planned 0 was reworded by the operator's answer of 2026-12-07
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with the baseline counts of phase 013 and `bash scripts/fork.sh build` ends with its `ok` line
- [x] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git branch -r --contains "$(tail -n 1 scratch/commit.txt)" | wc -l` prints 1 or more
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
| Rename built in the working tree | Done | 2026-12-06: `moved=712`, `tree-ok`, gate `Test run with 906 tests in 43 suites passed`, `build exit=0`, `delta=same files=54`. Nothing is staged |
| Two commits rehearsed in a clone | Done | 712 lines `R100` and 0 others in the first, 43 files in the second. The file name criterion prints 0 there |
| Commit and push | Done | 2026-12-07: `37f1289`, 712 lines `R100` and 0 others, and `737fbfe`, 46 files, both pushed. `git branch -r --contains 737fbfe \| wc -l` prints 2 and `git status --short -- transcriber-app scripts/fork.sh` prints nothing |
| Checks on the pushed state | Done | 2026-12-07: the file name criterion 0, `logic_changes=2 files_checked=722`, the old-name counts equal `scratch/old-names-left.txt`, `delta=same files=54`. `$C/gate-last.log` of 06:58 ends with `Test run with 906 tests in 43 suites passed`. The build log on file is of 2026-12-06, before the brand list change |
| Rulings | Done | 2026-12-07: `Accept all four`, `Accept the proof, no review` and `Add iPhone and QoL`, recorded as Q026, Q025 and Q024 in `../decision-record.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-06 to questions Q1 to Q8 of `../spec.md`: the tree becomes the source, every Swift file is renamed to kebab-case and Q3 to Q8 as recommended. The goal was written again that day for the new model |
| Four routes | The operator widened the executor pool on 2026-12-06 to four routes with up to 20 workers. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Count | 712 files were renamed, not 710. Two corpus test files landed before phase 013 |
| Criterion 3 | `logic_diff.py` prints `logic_changes=2` for the code folders: one workflow file, by the byte rule, and one test where a file name built from two strings changed. Reworded by the operator's answer of 2026-12-07 |
| Criterion 4 | The command prints 1511. The map, a test fixture, the delta file, rule examples and the library name `LLM.swift` hold old names by design. Reworded by the operator's answer of 2026-12-07 |
| Gate list | Five suite names joined `TEST_FILTERS`, because a filter no longer reaches a suite through its file name, and `CustomWordMatcherTests` left it. Accepted by the operator on 2026-12-07 |
| Review | The fan-out review did not run. The operator ruled on 2026-12-07 `Accept the proof, no review` |
| Moves | The files were not moved with `git mv`. The first commit is still a pure rename of 712 files |
| Staging | The run that built the phase may not stage. The files were moved on disk and the first commit comes from an index recipe |
<!-- /ANCHOR:log -->
