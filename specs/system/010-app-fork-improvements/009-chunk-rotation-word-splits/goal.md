---
title: "Goal: Forced chunk cut waits for end of speech"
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
    packet_pointer: "system/010-app-fork-improvements/009-chunk-rotation-word-splits"
    last_updated_at: "2026-12-05T15:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Forced chunk cut waits for end of speech

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Make a forced audio chunk cut wait for the next end of speech, within a hard limit, so a word is no longer cut in half at a chunk boundary, as fork patch 0011.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | A cut waits only while speech is active. At the 5 second maximum during silence the boundary is emitted at once, and the hard limit is the maximum plus 3 seconds, so a chunk is at most 8 seconds with the shipped values |
| D2 | The forced cut as the cause of split words is inferred, not measured. The first test must fail on today's code by showing the mid-speech cut, and if it does not fail the phase stops and is re-planned |
| D3 | Only `StreamingVadController.swift` and its test file change. The three text join helpers, `shouldConcatenateDirectly` and `MeetingSession.swift` stay untouched and no config key is added |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [ ] `gate 'StreamingVadControllerTests'` exits 0 with a `passed` line, and the five existing controller tests pass unchanged
- [ ] Test `forcedRotationWaitsForSpeechEnd` failed on the unpatched code and now passes: no boundary is emitted at the maximum duration until the VAD reports the end of speech
- [ ] Tests `pendingRotationIsForcedAtHardLimit` and `forcedRotationDuringSilenceIsImmediate` pass: speech that never ends gets one boundary at the hard limit and silence past the maximum gets one at once
- [ ] Test `pendingRotationDoesNotSurviveRestart` passes: stopping and starting the controller emits no boundary from the old session
- [ ] `grep -c '^diff --git' muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` prints 2, and `bash scripts/fork.sh build` ends with its `ok` line
- [ ] After install point C a meeting of five minutes of continuous speech shows no word split by a space at a chunk boundary in its transcript
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch | wc -l` prints 1 or more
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

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
