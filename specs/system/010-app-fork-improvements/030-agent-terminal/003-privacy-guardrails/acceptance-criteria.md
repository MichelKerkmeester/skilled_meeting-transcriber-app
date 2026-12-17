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
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/030-agent-terminal/003-privacy-guardrails
**Level:** 2
**Status:** Draft
**Date:** 2026-12-09
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given app launch, tab open, folder preparation, a setting change or restored state, When the policy is asked, Then it refuses, and for the operator's Start action it allows | `swift test --filter AgentTerminalGuardrailTests` exits 0 with one test per trigger | Unmet | - |
| AC-002 | REQ-002 | Given the idle, running and exited states, When the screen model is read, Then the notice is visible and cannot be dismissed | the notice test of `AgentTerminalGuardrailTests` passes | Unmet | - |
| AC-003 | REQ-003 | Given private mode turns on, When the policy and a running session are checked, Then a start is refused, the row is hidden and the session has ended | the private-mode tests pass and `scratch/manual-check.txt` holds `private-on: pass` | Unmet | - |
| AC-004 | REQ-004 | Given the phase is done, When spec.md section 3 and the root rule file are read, Then the replacement for line 13 is written and `AGENTS.md` is unchanged | `git diff --stat -- AGENTS.md` prints nothing and `rg -c 'two exceptions' spec.md` prints 1 | Unmet | - |
| AC-005 | REQ-005 | Given the notice constant, When it is read, Then it names the provider, the linked library folder and the inherited permissions with `probably` | `rg -c 'probably' scratch/notice-draft.txt` prints 1 or more | Unmet | - |
| AC-006 | REQ-006 | Given the catalog entry and the scenario, When both checkers run, Then each prints `violations=0` with its count raised by one | the two checker commands of tasks T009 and T010 | Unmet | - |
| AC-007 | REQ-007 | Given the fork bookkeeping, When the gate and the build run, Then both pass with the new suite listed | gate exits 0 and `bash scripts/fork.sh build` ends with its `ok` line | Unmet | - |
| AC-008 | REQ-008 | Given the built app, When the operator runs the manual check, Then the four lines pass | `rg -c ': pass' scratch/manual-check.txt` prints 4 | Unmet | - |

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

**Closeable:** No

Nothing has been built. Every row is `Unmet` until its command prints the expected output.
<!-- /ANCHOR:closure -->
