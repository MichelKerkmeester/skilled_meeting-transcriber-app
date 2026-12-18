---
title: "Goal: System diarization failure signal"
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
    packet_pointer: "system/010-app-fork-improvements/008-speaker-labels-diarization-signal"
    last_updated_at: "2026-12-05T15:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Amended the durable directive"
    next_safe_action: "Operator runs the deferred manual checks in the running app"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-05"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Goal: System diarization failure signal

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Record why speaker labeling of system audio failed, in a log the app always writes and on one stderr line, without changing any transcript label, as fork patch 0010.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | Label rules stay as upstream ships them. A single-label result still labels every system segment the same, and `TranscriptFormatter.swift` gets no hunk |
| D2 | No speaker renaming, owner recognition, speaker cap change, `diarize_system_audio` toggle or failure banner. Upstream #638 and PRs #642, #644 and #648 own the speaker work, and this is the first patch to drop if they land |
| D3 | The stderr line goes through `ContentPrivacy.shared.logDescription` and holds no transcript text |
| D4 | The reason goes to `meeting-diarization-failures.log` in the Muesli support folder, with no diagnostics flag file. `MeetingSessionDiagnostics.swift` gets no hunk |
| D5 | Upstream code is reused where the pinned tree holds it: the catch follows upstream's microphone branch and the append follows `MeetingHookRunner.writeLog`. The fork README row names PR, commit and the MIT licence. Nothing is ported from #642, #644 or #648 |
| D6 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` exits 0 with a `passed` line, including `singleSpeakerDiarizationFallback` and `nilDiarizationFallback`
- [x] `grep -c 'try? await transcriptionCoordinator.diarizeSystemAudio' app/muesli-native/sources/muesli-native-app/meeting-session.swift` prints 0, and the catch records the failure at `meeting-session.swift:1083`
- [x] Tests `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag`, `systemDiarizationFailuresAppend` and `systemDiarizationFailureRecordNeverThrows` pass: a failure appends one line to `meeting-diarization-failures.log` in a folder that holds no `MeetingDiagnostics.enabled` file
- [x] `grep -c 'system diarization failed' app/muesli-native/sources/muesli-native-app/meeting-session.swift` prints 1, and the line starts with `[meeting] system diarization failed:`
- [x] Superseded on purpose by packet 076: the patch file is gone and the fork README row was rewritten as a feature row at `app/fork/README.md:59`. The feature is in `system-diarization-failure-log.swift:10`
- [ ] Operator item: the recA lane gates pass at HEAD, the build command stops at the baseline README image stale check, and the label check in the running app after install point C stays with the operator. Deferred to the operator on 2026-12-18
- [ ] Operator item: the commit landed in the fresh history published by packet 108, and the push stays with the operator. Deferred to the operator on 2026-12-18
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
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day, after the final review. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
