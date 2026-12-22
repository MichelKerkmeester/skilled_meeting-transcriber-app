---
title: "Goal: Call-end detection for every call source"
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
    packet_pointer: "system/010-app-fork-improvements/067-call-end-detection"
    last_updated_at: "2026-12-16T04:56:54Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the durable directive"
    next_safe_action: "Execute against the completion criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "create-goal-2026-12-16"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
# Goal: Call-end detection for every call source

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE

**Objective:** Give every call source in the Skilled Transcriber app fork a reliable end, a clean boundary between calls and a repair path for an already merged recording, with audio kept and every stop undoable.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | This packet runs inside the single `/deep:loop` graph loop owned by the 010 parent. Open questions Q1 to Q12 take the proposed defaults in `spec.md` section 8; work stops for the operator only on a one-way decision. |
| D2 | One-way decisions this packet holds: none. It rewrites no history, creates no new public repo, changes no bundle ID, renames no repo or folder and deletes no user data. A split keeps the original `.m4a`, writes one backup and one undo record in one transaction, defaults to dry run, and touches a real meeting only on the operator's yes. |
| D3 | The upstream project is never repinned again. This packet carries no repin or upstream update decision. |
| D4 | The operator's decision of 2026-12-14 fixes the stop shape: a reliable end signal stops the recording at once with no prompt and a post-stop Undo that never delays the stop; an unreliable source gets the live 10 second countdown with Keep recording and Stop now, plus the silence net. The class comes from observed signals per source, with a stored override, never from the platform name. |
| D5 | Defaults from the open questions: merge under 10 seconds and split at 60 seconds, both tunable; the silence net is on for unreliable sources only at 10 minutes, range 5 to 30; split applies to every platform with Slack as the tested case; a source with no process is unreliable. |
| D6 | Scope stays on end detection, the boundary split, repair and the two notices. Call-start detection, helper attribution, the capture pipeline, recording format, transcription, summary, folders, meeting list layout, permissions, network calls and the summary provider do not change. No session reads the operator's library, repairs a real meeting or changes the running app; Phase 0 captures need the operator's yes and carry no meeting content. |
| D7 | Done means `bash scripts/fork.sh build` prints its `ok` line, both `gate.sh` runs pass from the final tree, `validate.sh --strict` prints `RESULT: PASSED`, and the closing `/local-skilled-alignment` report-only run is recorded. Landing is commit, push the public repo, AI Systems mirror and push, and a hidden install after the no-recording check. |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA

- [ ] `bash scripts/fork.sh build` prints its `ok` line from the final tree.
- [ ] Two runs of `bash specs/system/010-app-fork-improvements/059-ui-ux-improvement-loop/scripts/gate.sh` from the final tree both end with `gate exit=0` and print the same suite and test counts.
- [ ] `grep -c` in `scripts/fork.sh` prints 1 for `MeetingAutoStopPolicyTests`, `MeetingCallEndPolicyTests`, `MeetingCallBoundaryPolicyTests`, `MeetingSilenceAutoStopTests` and `MeetingSplitServiceTests`, and `MeetingCallEndPolicyTests` prints eleven named source cases, one per call source row of `spec.md` 3.13.
- [ ] `MeetingCallEndPolicyTests`, `MeetingAutoStopPolicyTests`, `MeetingNotificationControllerTests` and a fake controller log show a reliable end stops once with no prompt and a post-stop Undo, a tracked release beats a stale positive, an unreliable source shows the live 10 second countdown with Keep recording and Stop now, and the silence net stops only after both streams stay quiet past the threshold; four renders exist for the countdown, its final state, the post-stop undo, and both notices beside the signal-lost notice.
- [ ] `MeetingCallBoundaryPolicyTests` prints three meetings from three fake huddles separated past the split threshold with the first transcribed before the second starts, a merge for a gap under the merge floor, and a failed stop that keeps the old recording running with no new row.
- [ ] `MeetingSplitServiceTests` and `TranscriberCLITests` print a dry run that writes nothing and equals apply, an apply that writes one backup, keeps the original `.m4a` and rejoins the slices to the original duration, a second apply as a no-op, a line on a cut in the later segment, and four refusals with a fix sentence.
- [ ] Strict validation `validate.sh --strict` prints `RESULT: PASSED` for `specs/system/010-app-fork-improvements/067-call-end-detection`, every row of `acceptance-criteria.md` is `Met`, `Waived` or `Superseded`, `python3 transcriber-app/fork/conversion/check_catalog_anchors.py` holds its pre-change violation count, the playbook checker stays at 0 violations, the convention source checker holds its baseline, and the closing `/local-skilled-alignment` report-only run is recorded with its report path in `implementation-summary.md`.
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
| Goal authored | Done | `create-goal-auto.yaml` run 2026-12-16 with operation `child` from `spec.md`, `acceptance-criteria.md`, `plan.md`, `tasks.md` and `checklist.md`, with loop context from `../wednesday-queue.md` |

### Deviations and findings

| Item | Note |
|------|------|
| Parent binding row | Owned by the 010 parent goal amendment in the runbook; this child goal writes only this packet |
<!-- /ANCHOR:log -->
