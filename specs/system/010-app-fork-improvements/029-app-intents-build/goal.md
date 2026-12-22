---
title: "Goal: The fork build carries the Shortcuts metadata"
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
    packet_pointer: "system/010-app-fork-improvements/029-app-intents-build"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 029 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs MUE-228 by hand and decides on the Metal Toolchain"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-08"
      parent_session_id: null
    completion_pct: 80
    open_questions: []
    answered_questions:
      - "Plan a phase for it, 2026-12-08"
      - "Before 026 (Recommended), 2026-12-08"
      - "Always xcodebuild (Recommended), 2026-12-08"
---
# Goal: The fork build carries the Shortcuts metadata

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Make `bash scripts/fork.sh build` use xcodebuild, so the staged app holds `Metadata.appintents` with the six Skilled Transcriber Shortcuts actions, and make the build fail when it does not.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `fork.sh build` always uses the xcodebuild path, by the operator's answer `Always xcodebuild (Recommended)`. There is no switch back, and rollback is a revert |
| D2 | Signing, identity, entitlements and the LocalVQE and feed settings stay as `cmd_build` sets them. DerivedData goes to `~/Library/Caches/transcriber-fork/xcodebuild/release` |
| D3 | `verify_app` fails when `Metadata.appintents` is missing or lacks one of the six actions, and its `ok` line names `Shortcuts metadata`. The six names come from a measured build, not from a guess |
| D4 | The phase runs after phase 025 and before phase 026, by the answer `Before 026 (Recommended)`. It installs nothing. It ends with a commit and push, which wait for the operator's go-ahead for this phase |
| D5 | The gate, `TEST_FILTERS`, `build_native_app.sh`, `project.yml` and every Swift file stay as they are. The phase changes build script logic, which D6 of `../goal.md` does not cover |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [x] `bash scripts/fork.sh build` ends with a line that starts with `ok` and ends with `Shortcuts metadata`, and `ls ~/Library/Caches/transcriber-fork/stage/Skilled Transcriber.app/Contents/Resources | grep -c appintents` prints 1. Evidence: tasks.md T023 records `fork-build-warm seconds=19 exit=0`, the `ok` line ending `Shortcuts metadata` and the appintents count 1 on 2026-12-09
- [x] `verify_shortcuts` exits 1 on a copy of the staged app without `Metadata.appintents` and on a copy that lacks one of the six actions, and `scratch/negative.txt` holds both messages. Evidence: tasks.md T021 records six doctored copies exit 1 with their messages and the staged app exit 0 on 2026-12-09
- [x] The designated requirement and the entitlements of the staged app equal those in `scratch/before.txt`, and `codesign --verify --deep --strict` of it exits 0. Evidence: tasks.md T024 records same, same, signed, complete on 2026-12-09
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with 906 tests in 43 suites, and `git diff --quiet HEAD -- transcriber-app/native transcriber-app/scripts` exits 0. Evidence: tasks.md T022 records 906 tests in 43 suites passed and T020 records `untouched` on 2026-12-09
- [ ] `scratch/build-time.txt` holds the four lines `before-warm`, `xcodebuild-cold`, `xcodebuild-warm` and `fork-build-warm`, and `scratch/lane-check.txt` holds a verdict for MUE-228. Open at the recB head: the build-time half was observed (T023 records the four labels) and the lane-check half is the operator's (T026). `scratch/` is gitignored (`.gitignore:41`)
- [ ] `scratch/commit.txt` holds a commit id that `main` contains. Open at the recB head: T029 records `scratch/commit.txt` holding 3aeba65 with two remote branches containing it on 2026-12-09, but the 2026-12-17 fresh-history rewrite (108) orphaned the id, so no commit id of this phase is contained in main now. The content survives in the tree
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
| Goal authored | Done | Written by hand on 2026-12-08 in the form of the sibling phases, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md. `create-goal-auto.yaml` was not run |
| Phase planned | Done | 2026-12-08: the sources were read and `xcodebuild -version`, `xcodegen --version` and the staged app were checked. Nothing was built. `spec.md` section 2 holds each line |
| Probe | Done | 2026-12-09: two failed cold runs, then `xcodebuild-cold seconds=688 exit=0`, warm 12. `scratch/probe.txt` |
| Build and checks | Done | 2026-12-09: `ok` line ends `Shortcuts metadata`, gate 906 tests in 43 suites with the same names, review part pt-20 triaged. Committed as 3aeba65 the same day under the operator's overnight instruction (T029) |
| Records closed | Done 2026-12-18 | recB lane: spec.md Status, the acceptance-criteria.md closure and deferred row, the plan.md, tasks.md and goal.md boxes and implementation-summary.md updated |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-08: `Plan a phase for it`, `Before 026 (Recommended)` and `Always xcodebuild (Recommended)` |
| D6 of the parent | D6 names phases 013 to 028 and covers comments, labels, names, paths and docs only. This phase changes the logic of `scripts/fork.sh`, so D5 here says so. The parent log records the gap |
| Probe failures | The xcodebuild path did not build this tree: two app shell READMEs collide and the Metal Toolchain is not installed. Both are handled in `scripts/fork.sh`. Section 10 of `spec.md` holds the decisions |
| Unconfirmed claims | The contents of `Metadata.appintents`, the place of the fork markers, the signature equality, the build time and whether the Shortcuts app lists the actions are tests in `plan.md` section 1, not tasks to build |
| Sample of phase 026 | `023-manual-testing-playbook/scratch/sample.txt` already lists MUE-228 on line 40, so phase 026 needs no change to run it |
<!-- /ANCHOR:log -->
