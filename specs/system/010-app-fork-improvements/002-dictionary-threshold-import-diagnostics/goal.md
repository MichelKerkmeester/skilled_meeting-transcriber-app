---
title: "Goal: Dictionary threshold range and import diagnostics"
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
    packet_pointer: "system/010-app-fork-improvements/002-dictionary-threshold-import-diagnostics"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "fixa-lane"
    recent_action: "Closed in the fixA lane on 2026-12-18"
    next_safe_action: "Operator: install, in-app check, commit go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
# Goal: Dictionary threshold range and import diagnostics

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Make the dictionary threshold slider, text field and model share one 70 to 95 percent range, and make a dictionary import report how many thresholds it adjusted and why a file could not be read, as fork patch 0004.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The control is made honest and the model limit stays 0.95. Nothing raises the model to 0.99 |
| D2 | `CustomWord.thresholdRange` is the only place the range is written. Matching quality (upstream #772 and #792) and applying the dictionary to meetings (upstream #414) are not touched |
| D3 | `TranscribeCommand.swift` stays unchanged and keeps calling the same `decode` |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'CustomWordDictionaryTests|CustomWordMatcherTests|DictionaryFileOperationsTests'` exits 0 with a `passed` line, and the existing codec tests pass unchanged
- [x] `grep -c '0.99' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/DictionaryView.swift` prints 0 and test `thresholdRangeIsSeventyToNinetyFive` passes, so the slider ends at 95 percent with the end label 95%
- [x] Tests `decodeReportsNotJSON`, `decodeReportsWrongShape` and `decodeReportsEntryIndex` pass: three different messages, and a file whose third entry has no `word` names entry 3
- [x] Test `importReportsAdjustedThresholds` passes: importing a file with one threshold of 0.99 reports that 1 threshold was adjusted to the 70 to 95 percent range
- [x] `grep -c 'TranscribeCommand.swift' transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch` prints 0 and `bash scripts/fork.sh build` ends with its `ok` line
- [ ] Install point A is reached once the operator has quit Skilled Transcriber: `bash scripts/fork.sh install` prints `Installed. Backups:` and a `To undo:` line, saved in `scratch/install-A.txt`. Deferred to the operator: no agent runs the install
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- transcriber-app/fork/patches/0004-dictionary-threshold-and-import-diagnostics.patch | wc -l` prints 1 or more. Deferred to the operator: the commit and push need the operator's go-ahead, and the patch path in the check is retired with the patch folder (014-fork-model-switch)
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:log -->
## 4. LOG
<!-- FILL: Record each step with its command output. Keep this table current. GOOD: T001 Done. `ls logs/archive | wc -l` printed 3. WEAK: Progress is good. -->

Everything below is VOLATILE. It is not part of the directive, it is not copied
into the objective, and it is expected to grow. Progress, evidence, deviations
and findings belong here.

### Progress

| Item | State | Evidence |
|------|-------|----------|
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |
| Goal amended | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `amend`, from the amended spec.md, plan.md, tasks.md and acceptance-criteria.md |
| Patch 0004 saved and gated | Done | `Test run with 41 tests in 4 suites passed` from the tree, 109 tests in 7 suites for the whole list, `bash scripts/fork.sh build` ended `ok ... fork settings`, `grep -c 'TranscribeCommand.swift'` on the patch printed 0 |
| Install point A, in-app check and commit | Open | Operator steps, T019, T020 and T023 |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
