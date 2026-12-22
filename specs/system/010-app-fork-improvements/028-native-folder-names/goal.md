---
title: "Goal: No capital letter in a folder name under native"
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
    packet_pointer: "system/010-app-fork-improvements/028-native-folder-names"
    last_updated_at: "2026-12-07T19:10:00Z"
    last_updated_by: "build-session"
    recent_action: "Logged the built phase of 2026-12-07 in the working tree, unstaged"
    next_safe_action: "Wait for the operator's go-ahead, then make the two commits from the lists in scratch"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-07"
      parent_session_id: null
    completion_pct: 85
    open_questions:
      - "None"
    answered_questions:
      - "Rename all, new phase, 2026-12-07"
      - "028, run before 021, 2026-12-07"
      - "Questions 1 to 8 of spec.md section 10, 2026-12-07"
---
# Goal: No capital letter in a folder name under native

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Rename every folder under `transcriber-app/native` that holds a capital letter to kebab-case, in one commit that only moves files and a second that updates every reference and the rename map, with no logic change and no renamed module, target or file.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | All 36 capitalized folders are renamed by the kebab rule of `kebab_names.py`, with no exception. Swift module, target, product and package names stay, and so does every file name. The manifests name each folder with `path:` |
| D2 | Commit 1 holds the 815 moves alone, so git records each as a pure rename. Commit 2 holds everything else. Both are pushed together |
| D3 | `transcriber-app/fork/conversion/renames.json` maps every upstream path under `native/` and every renamed folder to its name here, for the upstream update of phase 025 |
| D4 | The moves and the rewrite are made by script and rehearsed in a clone first. Workers only hunt for references, read-only. A short review of two lineages runs in a scratch clone before the commits |
| D5 | In the ten license and notice lines that name a renamed folder only the folder path changes. License text stays byte for byte |
| D6 | The phase runs after phase 020 and before phase 021, and ends with its two commits and a push, which wait for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `git show -M100% --name-status --format= "$(tail -n 1 scratch/commit.txt)~1" | grep -vc '^R100'` prints 0 and the same command with `grep -c '^R100'` prints 815, with `scratch/commit.txt` of this phase
- [x] `LC_ALL=C find transcriber-app/native -type d -name '*[A-Z]*' | wc -l` prints 0
- [x] `scratch/proof.txt` holds `logic_changes=0 files_checked=815` for the moves and `path_only=ok` for the references
- [x] `swift test` over the whole filter list of `scripts/fork.sh` exits 0 with 906 tests in 43 suites and the test names of `scratch/gate-names-before.txt`, and `bash scripts/fork.sh build` ends with its `ok` line
- [x] `scratch/delta-after.txt` ends with `delta=same files=69`
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh references` prints nothing and `git branch -r --contains "$(tail -n 1 scratch/commit.txt)" | wc -l` prints 1 or more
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
| Goal authored | Done | Written by hand on 2026-12-07 in the form of the sibling phases, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Phase planned | Done | 2026-12-07: the map, the moves, the rewrite, the rename map and the delta file were rehearsed in a throwaway copy. `scratch/state.md` holds each output line |
| Build | Done 2026-12-07 | 815 files moved on disk and 63 files rewritten, unstaged. Gate `gate exit=0` with the same 904 names, `build exit=0`, `delta=same files=69` |
| Gate review | Done | One Opus worker, read-only: `COMMENTED`, P0 0, P1 0, P2 5. All five real and fixed through the clone, tools commit now `e743eac` |
| Fan-out review | Done | Part `013-phase-reviews-pt-14`: `go` and `vibe`, three iterations each, P0 0, P1 0, P2 4. Two fixed, two accepted (`scratch/review-triage.txt`) |

### Deviations and findings

| Item | Note |
|------|------|
| Operator answers | The decisions follow the operator's answers of 2026-12-07: `Rename all, new phase` and `028, run before 021` |
| Parallelism | The operator said on 2026-12-07 `increase deepseek parallel`. The DeepSeek routes may run up to 20 workers in all, with no smaller cap on `go`. The worker split of this phase stands in the orchestration and delegation section of `plan.md` |
| Folder count | The brief counted 46 capitalized folders. 46 is every folder under `native/`, because the locale lets `[A-Z]` match lowercase letters. With `LC_ALL=C` the count is 36 |
| Delta file | The delta file grows from 68 to 69 lines. The new line is the manifest of the UI package, which needs two `path:` arguments |
| Goal amended | On 2026-12-07 for the operator's answers to the eight questions: D5 said the notice lines stay until question 1 is answered and now says that only the folder path changes, by the answer `Change path words only`. D4 gained the short review, by the answer `Run a short review` |
| Moves unstaged | The moves were made on disk with `move_files.py`, without staging |
| Hunt worktrees | Under `/private/tmp/transcriber-fork-028/wt`, so no brief holds the account name |
| Test sample names | Changed so `dangling` stays 107. The first names printed 109 |
| Dangling in the tree | `dangling=105` while the moves are unstaged. The clone prints 107 |
| Conventions cell | One cell of `code-conventions.md` reworded after two hunters misread it |
| Kept-by-design list | 65 lines. First run 66, planned 75 |
| First gate run | Failed only in `permitWaitDoesNotConsumeActiveBudget()` under the session's own load. Run 2 alone passed |
| LocalVQE count | The Verify of T025 counts the packaging line. The runtime was reused, not rebuilt |
| Fork README | The `712 entries` sentence, the conventions row and the check line updated. The check line now reads `delta=same files=69` |
| Tree logic line | `logic_changes=5 files_checked=815`. The clone line is the proof of the moves alone |
| xcodegen | Confirmed after the build by the main session on the operator's answer `Install via Homebrew and check`: xcodegen 2.49.0, `xcodegen generate` on a copy of the renamed tree printed `Created project`, the project names the new folders 11 times and the old ones 0 times, and a control with a missing folder fails with `missing source directory` |
<!-- /ANCHOR:log -->
