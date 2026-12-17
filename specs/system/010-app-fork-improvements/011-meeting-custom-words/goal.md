---
title: "Goal: Meeting custom words in transcripts and live captions"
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
    packet_pointer: "system/010-app-fork-improvements/011-meeting-custom-words"
    last_updated_at: "2026-12-05T16:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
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
<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
# Goal: Meeting custom words in transcripts and live captions

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Apply the personal dictionary to meeting transcripts and live captions after all stitching and give a Whisper meeting model a vocabulary prompt of at most 32 tokens, as fork patch 0013.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | The replacement runs on the formatted transcript, line by line, in the live session, re-transcription and audio import. `transcribeMeeting`, `transcribeMeetingChunk`, the reconciler, the formatter and `CustomWordMatcher` get no dictionary logic |
| D2 | A line's timestamp, its speaker label and its line break never change |
| D3 | Live captions show replaced text in committed lines. Stored checkpoints and partial lines keep the engine's text |
| D4 | The Whisper prompt holds whole dictionary terms within 32 tokens and is bound to meeting decodes only. A dictation decode carries none |
| D5 | Parakeet vocabulary boosting is recorded in `decision-record.md` ADR-003 and not built. The patch adds no FluidAudio call and no model download |
| D6 | The phase needs patches 0004 and 0011 in the tree, installs at point D and ends with a commit and push that waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---


<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [ ] `gate 'MeetingVocabularyTests|TranscriptReconcilerTests|MeetingRecordingTranscriberTests'` prints `Test run with 43 tests in 3 suites passed` and then `gate exit=0`
- [ ] Test `lineBreakAndTimestampSurviveLineEndMatch` passes: with the entry `Caivex`, the two lines `[10:00:05] Speaker 1: we talked to caivex` and `[10:00:09] You: yes` keep their line break and both prefixes, the first line ends in `Caivex` and the changed line count is 1
- [ ] Test `meetingChunksCarryTheHintAndDictationDoesNot` passes: with the hint terms `["Caivex"]` set on the coordinator, `transcribeMeetingChunk` and `transcribeMeeting` see them inside the route and `transcribeDictation` sees an empty list
- [ ] `grep -c '^diff --git' muesli-app/fork/patches/0013-meeting-custom-words.patch` prints 7 and `grep -c 'VocabularyBoostingSession\|downloadAndLoad' muesli-app/fork/patches/0013-meeting-custom-words.patch` prints 0
- [ ] `grep '^[+-]' muesli-app/fork/patches/0013-meeting-custom-words.patch | grep -c 'Checkpoint'` prints 0 and `grep -c 'intentionally skip Qwen/custom-word post-processing' muesli-app/native/MuesliNative/Sources/MuesliNativeApp/TranscriptionRuntime.swift` prints 2
- [ ] After the operator's go-ahead for this phase, `git status --short -- muesli-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- muesli-app/fork/patches/0013-meeting-custom-words.patch | wc -l` prints 1 or more
- [ ] Install point D is reached once the operator has quit Muesli: `bash scripts/fork.sh build` ends with its `ok` line, then `bash scripts/fork.sh install` prints `Installed. Backups:` and a `To undo:` line, saved in `scratch/install-D.txt`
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-05 with operation `phase-add`, from this phase's spec.md, acceptance-criteria.md, plan.md and tasks.md |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Authored on 2026-12-05 with the phase. Amend if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
