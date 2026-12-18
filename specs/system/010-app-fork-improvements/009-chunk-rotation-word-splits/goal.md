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
    last_updated_at: "2026-12-18T12:00:00Z"
    last_updated_by: "worker"
    recent_action: "Closed packet records in the recC lane on 2026-12-18"
    next_safe_action: "Operator runs the installed app check and proves the original push"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 95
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

- [x] `gate 'StreamingVadControllerTests'` exits 0 with a `passed` line, and the five existing controller tests pass unchanged. Evidence: tasks.md T016 recorded 11 tests in 1 suite passed and `gate exit=0`, at HEAD the suite at `app/muesli-native/tests/muesli-tests/streaming-vad-controller-tests.swift` holds 11 `@Test` cases and is listed at `scripts/fork.sh:119`
- [x] Test `forcedRotationWaitsForSpeechEnd` failed on the unpatched code and now passes: no boundary is emitted at the maximum duration until the VAD reports the end of speech. Evidence: `streaming-vad-controller-tests.swift:359`, AC-001 row, and the deferral at `app/muesli-native/sources/muesli-native-app/streaming-vad-controller.swift:237-243,319-323`
- [x] Tests `pendingRotationIsForcedAtHardLimit` and `forcedRotationDuringSilenceIsImmediate` pass: speech that never ends gets one boundary at the hard limit and silence past the maximum gets one at once. Evidence: `streaming-vad-controller-tests.swift:405,451`, AC-002 and AC-003 rows, and `streaming-vad-controller.swift:136,147,237-260`
- [x] Test `pendingRotationDoesNotSurviveRestart` passes: stopping and starting the controller emits no boundary from the old session. Evidence: `streaming-vad-controller-tests.swift:482`, AC-005 row, and flag resets at `streaming-vad-controller.swift:164-165,192-193,220`
- [x] `grep -c '^diff --git' muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch` prints 2, and `bash scripts/fork.sh build` ends with its `ok` line. Evidence: tasks.md T018 recorded the build `ok` line and the historical patch grep printed 2. Note: `014-fork-model-switch` retired the patch folder on purpose and the feature lives at `app/fork/features.tsv:12`
- [ ] After install point C a meeting of five minutes of continuous speech shows no word split by a space at a chunk boundary in its transcript. Operator item: the running-app check stays unticked in `scratch/user-check.txt`
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- muesli-app/fork/patches/0011-defer-forced-chunk-rotation-to-speech-end.patch | wc -l` prints 1 or more. Operator item: the code is in the fresh public history and the push stays unticked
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
| Packet records closed | Done | recC lane, 2026-12-18: five of seven completion boxes hold at HEAD (deferral, hard limit and flag resets at `app/muesli-native/sources/muesli-native-app/streaming-vad-controller.swift:136,147,164-165,192-193,220,237-260,319-323`, 11 tests at `app/muesli-native/tests/muesli-tests/streaming-vad-controller-tests.swift`, suite listed at `scripts/fork.sh:119`, feature record `app/fork/features.tsv:12` and `app/fork/markers.json:9`, README row `app/fork/README.md:60`). The two unchecked boxes are operator items: the five minute running-app check and the original push. Patch file `0011` was retired by `014-fork-model-switch` and the feature survives |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decision of that day that each phase ends with a commit and push on the operator's go-ahead. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
