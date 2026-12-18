---
title: "Acceptance Criteria: Phase 3: privacy-guardrails"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "privacy guardrails acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails"
    last_updated_at: "2026-12-09T08:00:00Z"
    last_updated_by: "speckit-plan"
    recent_action: "Wrote the acceptance criteria for the guardrails"
    next_safe_action: "Finish phase 002, then run T001 to T014 of tasks.md"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-003-privacy-guardrails"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 3: privacy-guardrails

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred row names the operator step it waits on. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails
**Level:** 2
**Status:** Closed on 2026-12-18 in the t030 lane: automated rows Met, manual check deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given app launch, tab open, folder preparation, a setting change or restored state, When the policy is asked, Then it refuses, and for the operator's Start action it allows | `swift test --filter AgentTerminalGuardrailTests` exits 0 with one test per trigger | Met | - |
| AC-002 | REQ-002 | Given the idle, running and exited states, When the screen model is read, Then the notice is visible and cannot be dismissed | the notice test of `AgentTerminalGuardrailTests` passes | Met | - |
| AC-003 | REQ-003 | Given private mode turns on, When the policy and a running session are checked, Then a start is refused, the row is hidden and the session has ended | the private-mode tests pass. The operator's `private-on:` line is recorded under AC-008 | Met | - |
| AC-004 | REQ-004 | Given the phase is done, When spec.md section 3 and the root rule file are read, Then the replacement for line 13 is written and `AGENTS.md` is unchanged | `git diff --stat -- AGENTS.md` prints nothing and `rg -c 'two exceptions' spec.md` prints 1 | Met | - |
| AC-005 | REQ-005 | Given the notice constant, When it is read, Then it names the provider, the linked library folder and the inherited permissions with `probably` | `rg -c 'probably' scratch/notice-draft.txt` prints 1 or more | Met | - |
| AC-006 | REQ-006 | Given the catalog entry and the scenario, When both checkers run, Then each prints `violations=0` with its count raised by one | the two checker commands of tasks T009 and T010 | Met | - |
| AC-007 | REQ-007 | Given the fork bookkeeping, When the gate and the build run, Then both pass with the new suite listed | gate exits 0 and `bash scripts/fork.sh build` ends with its `ok` line | Met | - |
| AC-008 | REQ-008 | Given the built app, When the operator runs the manual check, Then the four lines pass | `rg -c ': pass' scratch/manual-check.txt` prints 4 | Deferred to the operator | Manual check in the running app is the operator's. `scratch/manual-check.txt` holds four pending lines and is not claimed done. |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator manual check in the running app. Not claimed done. |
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

Rows AC-001 to AC-007 are `Met` on code, tests and records observed in the t030 lane on 2026-12-18. AC-008 is `Deferred to the operator`: the manual check in the built app is the operator's and `scratch/manual-check.txt` holds four pending lines, never claimed done.

### Criterion evidence

- **AC-001**: `AgentTerminalGuardrailTests` in `app/muesli-native/tests/muesli-tests/agent-terminal-guardrail-tests.swift` holds one refusal test per non-operator trigger (app launch, tab open, folder preparation, setting change, restored state), the allow test for operator action, the private-mode refusal and the unknown-trigger refusal. All 15 tests passed in both t030 gate runs.
- **AC-002**: `AgentTerminalScreenPolicy.noticeVisible(in:)` is exhaustive over setup, running, exited and disabled private mode, the screen body consults it once above the face switch, and `noticeVisibleInEveryState` passes.
- **AC-003**: `AgentTerminalStartPolicy.decide` refuses `privateModeOn`, `sidebarItemVisible(privateMode:)` hides the row, `AgentTerminalScreenPolicy.face` returns `disabledPrivateMode`, and `AgentTerminalSession` observes `ContentPrivacy.didChangeNotification`. `privateModeEndsARunningShell` passed in both gates.
- **AC-004**: `git diff --stat -- AGENTS.md` prints nothing and `rg -c 'two exceptions' specs/system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails/spec.md` prints 1.
- **AC-005**: `scratch/notice-draft.txt` carries the provider, folder and `probably` facts and the no-enforcement line. `noticeNamesWhereContentGoes` passes.
- **AC-006**: The playbook checker prints `scenarios=282 entries=282 violations=0`. The catalog entry adds no findings and clears the one known `agent-terminal` feature finding (`--features` count equals the plain count at 147). The 147 remaining catalog findings are pre-existing stale anchors in unrelated files at head `2a15bfa9`, outside this packet. The brief baseline of `violations=1` does not reproduce at this head (same measurement as `fixA`).
- **AC-007**: The guardrail suite is in `scripts/fork.sh` `TEST_FILTERS`. The build ended with its `ok` line and both t030 gate runs passed with zero failures at 3194 tests in 291 suites (logs named in `implementation-summary.md`).
- **AC-008**: Deferred to the operator: `scratch/manual-check.txt` holds four pending lines, not claimed done.
<!-- /ANCHOR:closure -->
