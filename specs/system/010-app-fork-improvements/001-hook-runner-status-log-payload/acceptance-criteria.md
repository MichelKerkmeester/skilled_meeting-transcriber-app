---
title: "Acceptance Criteria: Phase 1: hook-runner-status-log-payload"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "hook runner status log payload acceptance criteria"
importance_tier: "important"
contextType: "implementation"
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
      session_id: "scaffold-001-hook-runner-status-log-payload"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 1: hook-runner-status-log-payload

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/001-hook-runner-status-log-payload
**Level:** 2
**Status:** Closed on 2026-12-18 in the fixA lane: every row is Met, the install and the manual checks in the running app deferred to the operator
**Date:** 2026-12-05
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate` is the function in the `tasks.md` notation block. `$S`, `$T` and `$C` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a hook that exits 3, When the runner finishes, Then the log line reads `failed:` with `exit=3` | `gate 'MeetingHookRunnerTests'` passes the new test `nonZeroExitLogsReportedStatus` and `grep -c 'var terminationStatus' $S/MuesliNativeApp/MeetingHookRunner.swift` prints 0 | Met | - |
| AC-002 | REQ-002 | Given the existing hook tests, When the gate runs, Then all of them pass | `gate 'MeetingHookRunnerTests\|MeetingHookIntegrationTests'` exits 0 with a `passed` line | Met | - |
| AC-003 | REQ-003 | Given a hook log of 1,048,577 bytes, When the runner writes one line, Then `meeting-hook.log.1` holds the old bytes and `meeting-hook.log` holds one line | New test `logRotatesPastOneMegabyte` in `$T/MeetingHookRunnerTests.swift` | Met | - |
| AC-004 | REQ-004 | Given a completed meeting with a title, When the hook runs, Then the JSON on stdin holds `title` and `schemaVersion` 1 | New test `payloadCarriesMeetingDetails` decodes the stdin capture. The payload check command of the Design Contract in `plan.md` prints 7, which shows that `read_event` at `scripts/file_new_meeting.py:194` still accepts the payload. The script itself is never run, because it opens the real library | Met | - |
| AC-005 | REQ-005 | Given both call sites, When the code is searched, Then each call passes a details argument | `grep -c 'details:' $S/MuesliNativeApp/MuesliController.swift` rises by 2 against the baseline in `scratch/baseline.txt` | Met | - |
| AC-006 | REQ-006 | Given a meeting titled `Secret plan`, When the hook runs, Then the log holds no `Secret plan` | New test `logOmitsMeetingTitle` in `$T/MeetingHookRunnerTests.swift` | Met | - |
| AC-007 | REQ-007 | Given the gate, When `fork.sh` is read, Then the three suites are in the filter list | `grep -c 'MeetingHookRunnerTests' scripts/fork.sh` prints 1 and `bash -n scripts/fork.sh && shellcheck scripts/fork.sh` prints nothing | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` with observed evidence. The seven requirements were implemented and gated on 2026-12-05, and the fixA lane closed the two open items on 2026-12-18: a failed log rotation now reports to stderr while the write continues (`app/muesli-native/sources/muesli-native-app/meeting-hook-runner.swift:280-289`, NFR-R01), and the exact 1,048,576-byte boundary has the test `logAtExactLimitIsNotRotated` in `app/muesli-native/tests/muesli-tests/meeting-hook-runner-tests.swift`. The install at point A, the user-visible check in the running app and the commit and push go-ahead are deferred to the operator and stay unticked in `tasks.md`
<!-- /ANCHOR:closure -->
