---
title: "Acceptance Criteria: Phase 24: conversation-scenarios"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "conversation scenarios acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/024-conversation-scenarios"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 024 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs the 6 sample conversations at install point E"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-024-conversation-scenarios"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 24: conversation-scenarios

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/024-conversation-scenarios
**Level:** 2
**Status:** Complete, commit pending
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the new category, When its files are counted and parsed, Then 12 hold one valid conversation block each | `grep -rl '```json conversation' manual-testing-playbook/conversations \| wc -l` prints 12. Observed 12 | Met | - |
| AC-002 | REQ-002 | Given every script, When the second reading is done, Then no script coaches and each first `send` equals the prompt | `specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/second-read.md` holds no open finding. `scratch/second-read.md` ends with `Open findings: 0` | Met | - |
| AC-003 | REQ-003 | Given every scenario, When its criteria are read, Then a rule file and a `FAIL when` sentence stand there | `grep -L 'FAIL when' manual-testing-playbook/conversations/*.md \| wc -l` prints 0. Observed 0, and each Expected item names its file | Met | - |
| AC-004 | REQ-004 | Given scenarios 5, 7 and 10, When their scripts are read, Then the turn after the confirmation sends `no` | The review confirms it for all three. The three scripts were parsed: turn 2 sends `no` in each | Met | - |
| AC-005 | REQ-005 | Given the scenarios, When they are searched for an address pattern, Then none is found | `grep -rEl '[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]{2,}' manual-testing-playbook/conversations \| wc -l` prints 0, and the review reads for names. Observed 0. The scan of added lines and the review found no name | Met | - |
| AC-006 | REQ-006 | Given every scenario, When its catalog link is followed, Then the file exists | The validator with `--coverage` reports no broken link. Validator `violations=0 warnings=0` and a link check with `broken=0` | Met | - |
| AC-007 | REQ-007 | Given the root playbook, When the validator runs, Then it passes | `node .skilled/skills/sk-doc/sk-create-manual-testing-playbook/scripts/validate-playbook-package.cjs --package manual-testing-playbook --repo-root . --coverage` ends with `violations=0`. `PASS ... violations=0` | Met | - |
| AC-008 | REQ-008 | Given the sample list, When it is counted, Then it holds 6 ids | `wc -l < specs/system/010-app-fork-improvements/024-conversation-scenarios/scratch/sample.txt` prints 6. Observed 6 | Met | - |
| AC-009 | REQ-009 | Given the working tree, When status is read, Then the app and the skill files are unchanged | `git status --short -- transcriber-app SKILL.md ROUTER.md references scripts` prints nothing. Observed nothing before the timeline line that the tasks require | Met | - |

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

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane.

Every row is `Met` with the evidence recorded on 2026-12-08, and two rows were re-verified at the recB head on 2026-12-18: AC-001 (`grep -rl 'json conversation' manual-testing-playbook/conversations | wc -l` prints 12, all tracked) and AC-007 (the sk-doc package validator on the root playbook prints `PASS ... violations=0 warnings=0`, exit 0). The content is tracked at HEAD through the 2026-12-17 fresh-history root `6ebeae95`. The phase's own commit id was orphaned by that rewrite. What stays open is the operator's: the 6-sample conversation run at install point E (packet 026 task T019), listed in `implementation-summary.md` and never ticked here.
<!-- /ANCHOR:closure -->
