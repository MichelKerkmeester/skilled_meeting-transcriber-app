---
title: "Goal: Hook runner status, log rotation and payload"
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
    packet_pointer: "system/010-app-fork-improvements/001-hook-runner-status-log-payload"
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
# Goal: Hook runner status, log rotation and payload

<!-- SPECKIT_TEMPLATE_SOURCE: goal | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->
<!-- GOAL_AUTHORING: .skilled/skills/sk-doc/sk-create-goal/SKILL.md -->

---

<!-- ANCHOR:directive -->
## 1. DURABLE DIRECTIVE
<!-- FILL: Write one sentence: what the packet is for, not how. GOOD: Keep only the newest n archives on request. WEAK: Improve the script. -->

**Objective:** Make the meeting hook runner log the exit status the process reports, keep `meeting-hook.log` under 1 MiB and hand hook scripts the meeting's title, start time, duration and source, as fork patch 0003.

### Decisions

Frozen choices. Changing one is an amendment.

| ID | Decision |
|----|----------|
| D1 | `schemaVersion` stays 1 and the four new payload keys are optional, because `scripts/file_new_meeting.py` line 194 rejects any other version. The five existing keys keep their names and types |
| D2 | The hook log never holds the meeting title. Log lines keep the id and the path only |
| D3 | Log rotation is a private helper in `MeetingHookRunner.swift`, shared with no other file, so the patch applies alone |
| D4 | This phase adds patch 0003 and does not amend 0001. It also turns the single filter in `run_tests` of `scripts/fork.sh` into the filter list every later phase extends |

<!-- /ANCHOR:directive -->

---

<!-- ANCHOR:completion -->
## 3. COMPLETION CRITERIA
<!-- FILL: Write one command-checkable criterion per line. GOOD: `--keep 3` leaves 3 archives in `logs/archive` and exits 0. WEAK: The work is done. -->

- [x] `gate 'MeetingHookRunnerTests|MeetingHookIntegrationTests'` exits 0 with a `passed` line, and the five existing runner tests (disabled, empty path, stdin payload, timeout, non-zero exit) pass unchanged. Observed 2026-12-05 and again in the fixA gate runs of 2026-12-18, where both suites pass inside the full filter list
- [x] `grep -c 'var terminationStatus' muesli-app/native/MuesliNative/Sources/MuesliNativeApp/MeetingHookRunner.swift` prints 0 and test `nonZeroExitLogsReportedStatus` passes with a `failed:` log line that holds `exit=3`. Observed 2026-12-18 in the fixA lane: the grep on `app/muesli-native/sources/muesli-native-app/meeting-hook-runner.swift` prints 0 and the test passed in the fixA gate run
- [x] Test `logRotatesPastOneMegabyte` passes: a `meeting-hook.log` of 1,048,577 bytes becomes `meeting-hook.log.1` and the fresh `meeting-hook.log` holds one line. Observed in the fixA gate run of 2026-12-18, beside the new `logAtExactLimitIsNotRotated` for the exact 1,048,576-byte boundary
- [x] Tests `payloadCarriesMeetingDetails` and `logOmitsMeetingTitle` pass: the stdin JSON holds `title` with `schemaVersion` 1, the log holds no title, and `read_event` of `scripts/file_new_meeting.py` still accepts the payload, checked with the command in `plan.md` and never by running the script. Observed 2026-12-05 for the `read_event` check and in the fixA gate run of 2026-12-18 for both tests
- [x] Both dispatch call sites in `muesli-app/native/MuesliNative/Sources/MuesliNativeApp/MuesliController.swift` pass `details:`, so `grep -c 'details:'` on that file rises by 2 against the count in `scratch/baseline.txt`. Observed 2026-12-18 in the fixA lane: `grep -c 'details:'` on `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` prints 2
- [x] `grep -c 'MeetingHookRunnerTests' scripts/fork.sh` prints 1, `bash -n scripts/fork.sh` exits 0 and the filter list holds `AppConfigTests`, `MeetingHookRunnerTests` and `MeetingHookIntegrationTests`. Observed 2026-12-18 in the fixA lane
- [ ] Patch `muesli-app/fork/patches/0003-harden-meeting-hook-runner.patch` is saved and applied to the tree, and `bash scripts/fork.sh build` ends with its `ok` line. Superseded and blocked, not met: 014-fork-model-switch deleted the patch folder on purpose and made the tree the source (`specs/system/010-app-fork-improvements/014-fork-model-switch/spec.md:38-40`), and the build at this head stops at the README-images check on a stale screenshot index that predates the fixA lane, recorded in the fixA lane summary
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

### Deviations and findings

| Item | Note |
|------|------|
| Source docs | Authored from the plan docs as they stood on 2026-12-05, while a review was still editing them. Amend this goal if spec, plan, tasks or acceptance criteria change |
<!-- /ANCHOR:log -->
