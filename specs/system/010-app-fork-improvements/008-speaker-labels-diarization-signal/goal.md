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

- [ ] `gate 'MeetingSessionDiagnosticsTests|TranscriptFormatterTests'` exits 0 with a `passed` line, including `singleSpeakerDiarizationFallback` and `nilDiarizationFallback`
- [ ] `grep -c 'try? await transcriptionCoordinator.diarizeSystemAudio' muesli-app/native/MuesliNative/Sources/MuesliNativeApp/MeetingSession.swift` prints 0
- [ ] Tests `systemDiarizationFailureIsRecordedWithoutDiagnosticsFlag`, `systemDiarizationFailuresAppend` and `systemDiarizationFailureRecordNeverThrows` pass: a failure appends one line to `meeting-diarization-failures.log` in a folder that holds no `MeetingDiagnostics.enabled` file
- [ ] `grep -c 'system diarization failed' muesli-app/native/MuesliNative/Sources/MuesliNativeApp/MeetingSession.swift` prints 1, and the line starts with `[meeting] system diarization failed:`
- [ ] `grep -c 'TranscriptFormatter.swift' muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` prints 0, `grep -c 'MeetingSessionDiagnostics.swift' muesli-app/fork/patches/0010-system-diarization-failure-signal.patch` prints 0 and `grep '0010-system-diarization-failure-signal.patch' muesli-app/fork/README.md | grep -c 'MIT'` prints 1
- [ ] `bash scripts/fork.sh build` ends with its `ok` line, and after install point C a call with two remote speakers still shows `Speaker 1` and `Speaker 2` and a one-to-one call still shows `Speaker 1` for the other side
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- muesli-app/fork/patches/0010-system-diarization-failure-signal.patch | wc -l` prints 1 or more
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
