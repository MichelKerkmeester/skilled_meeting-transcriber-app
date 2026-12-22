---
title: "Goal: Late calendar auto-record"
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
    packet_pointer: "system/010-app-fork-improvements/005-chime-detection-calendar-window"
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
# Goal: Late calendar auto-record

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Let calendar auto-record still act when the app sees an event up to ten minutes after it started, as fork patch 0007.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `autoRecordGracePeriod` is 600 seconds, applies to calendar auto-record only and never reaches past the event's end. The start prompt and the conflict notice keep the 90 second window |
| D2 | This phase adds patch 0007 and does not amend 0001. `Models.swift` gets no hunk |
| D3 | Amazon Chime detection is dropped by the operator's decision of 2026-12-05. The patch adds no `chime` case, no normalizer branch and no `dedicatedApps` row. The folder keeps its name. The patch file is `0007-late-calendar-auto-record.patch` since the review fix of packet 011 |
| D4 | The phase ends with a commit and push of its patch, which waits for the operator's go-ahead for this phase |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingCandidateResolverTests|MeetingNotificationControllerTests|GoogleCalendarTests'` exits 0 with a `passed` line
- [x] Tests `autoRecordCandidatesAcceptLateStart` and `autoRecordCandidatesStopAtEventEnd` pass: with the auto-record window an event that started 3 minutes ago and ends in 27 minutes is a candidate, and one whose end has passed is not
- [x] Test `startPromptKeepsNinetySecondWindow` and the existing `autoRecordCandidatesIgnoreReminderLeadTime` pass, so the start prompt keeps its 90 second window
- [x] `grep -c 'autoRecordGracePeriod' transcriber-app/native/TranscriberNative/Sources/TranscriberApp/TranscriberController.swift` prints 2, one for the candidate filter and one for the second check
- [x] `grep -ci chime transcriber-app/fork/patches/0007-late-calendar-auto-record.patch` prints 0, so the patch holds no Chime code
- [ ] `bash scripts/fork.sh build` ends with its `ok` line, and after install point B a calendar meeting opened 3 minutes late is acted on while a Slack huddle still records at once
- [ ] After the operator's go-ahead for this phase, `git status --short -- transcriber-app scripts/fork.sh` prints nothing and `git log @{u} --oneline -- transcriber-app/fork/patches/0007-late-calendar-auto-record.patch | wc -l` prints 1 or more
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
| Patch 0007 implemented | Done | Gate printed `Test run with 130 tests in 3 suites passed` and `gate exit=0`, the whole list 352 tests in 17 suites, `bash scripts/fork.sh build` printed its `ok` line, the grep for `autoRecordGracePeriod` printed 2 and the grep for `chime` printed 0 |
| Dedup regression fixed | Done | The operator approved it on 2026-12-05. Gate printed `Test run with 134 tests in 3 suites passed`, the whole list 356 tests in 17 suites, the build printed its `ok` line and the grep for `autoRecordGracePeriod` still prints 2 |
| Patch file renamed | Done | `/create:goal` operation `amend` run 2026-12-06 on the operator's approval C: D3 and two criteria name `0007-late-calendar-auto-record.patch` |
| Packet records closed | Done | recC lane, 2026-12-18: five of seven completion boxes hold at HEAD (policy constants at `app/native/sources/native-app/scheduled-meeting-notification-policy.swift:50-51,84-139`, controller sites at `controller.swift:5230,5250` and helper call at `:5204`, tree grep for chime prints 0). The two unchecked boxes are operator items: the installed-app check after install point B and the push of the original phase commit. The patch-file criterion was superseded by `014-fork-model-switch`, which retired the patch folder and kept the feature at `app/fork/features.tsv:8` |

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Amended on 2026-12-05 for the operator's decisions of that day, after the final review. Amend again if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
