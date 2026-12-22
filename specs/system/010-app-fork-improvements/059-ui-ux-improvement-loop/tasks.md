---
title: "Tasks: Graph loop for iterative Skilled Transcriber UI and UX improvement"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "ui ux improvement loop tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Graph loop for iterative Skilled Transcriber UI and UX improvement

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`L` is `node .skilled/skills/system-deep-loop/deep-loop/scripts/loop.cjs`, run from the nested repo root. `C` is `scripts/node-check.sh` in this packet.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the `/deep:loop` command, its workflow and presentation, the deep-loop packet and `loop-contract.md`. Verify: the loop files follow `loop-contract.md` §2 and §3.
- [x] T002 Read node states from the handover note and the clones. Verify: `git log origin/main --oneline -2` shows 85782c0 (050) on top of 40385e5.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Write the graph Loop row and decisions (`goal.md`). Verify: `L check --packet <packet>` prints `"shape":"graph","cap":1`.
- [x] T004 Write the 20 graph items (`loop.md`). Verify: the same check lists 20 items.
- [x] T005 Write ten child rotation loops (`nodes/*/`). Verify: `L check --packet nodes/<node>` prints ok true for each.
- [x] T006 Write the verify helper (`scripts/node-check.sh`). Verify: `shellcheck` exits 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Smoke-test the verify helper. Verify: `C design-done 050` exits 0, `C design-done 052` and `C review 052` exit 1.
- [x] T008 Validate the packet. Verify: `validate.sh <packet> --strict` prints `RESULT: PASSED`.
- [ ] T009 Start the loop (operator). Verify: `L status --packet <packet>` prints a round line after the pin. Moot as of 2026-12-18: the loop was never started and will not be, the vehicle is superseded (decision-record.md ADR-001). Stays unticked as an operator item closed as moot.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] `L status --packet <packet>` prints `"stop":"done"`

Closure note, 2026-12-18 (recD lane): the packet closes as superseded by operator decision (Q001 in `decision-record.md`). These criteria are moot, not met: the loop never started, the runner it names is absent at HEAD and the `nodes/` folders are absent and unverifiable from this clone (ADR-004). They stay unticked. The vehicle was replaced by the parent Wednesday-queue loop and then by the 2026-12-17 UI wave lane convention (parent `goal.md:132,133`), which produced the packets this loop planned (ADR-001). The helper scripts are retired in place (ADR-003).
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md
- [x] CHK-002 [P0] Technical approach defined in plan.md
- [x] CHK-003 [P1] Dependencies identified: `loop.cjs`, node 058 for real-window checks
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `shellcheck scripts/node-check.sh` exits 0
- [x] CHK-011 [P0] `bash -n scripts/node-check.sh` exits 0
- [x] CHK-012 [P1] Every verify fails with a named reason when its bar is unmet
- [x] CHK-013 [P1] Code follows the sk-code shell style: header, strict mode, numbered sections
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] All acceptance criteria met. Superseded 2026-12-18: every row is dispositioned Superseded in `acceptance-criteria.md` (ADR-001 to ADR-004 in `decision-record.md`), so this stays unticked as written
- [x] CHK-021 [P0] Smoke runs of `design-done`, `land`, `review`, `design`, `seed`, `real-window-checks` and `audit`
- [x] CHK-022 [P1] Verdict and counts that disagree fail the review verify
- [x] CHK-023 [P1] A missing note fails with its path named
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secrets; the helper reads no settings, meeting content or app support files
- [x] CHK-031 [P0] The node argument must name an existing `nodes/` folder
- [x] CHK-032 [P1] N/A: no auth surface
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and goal name the same 20 items and caps
- [x] CHK-041 [P1] Helper comments carry the why, no packet ids
- [x] CHK-042 [P2] N/A: no README
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Loop files sit at the packet root and child loops under `nodes/`
- [x] CHK-051 [P1] Smoke-test notes removed from `nodes/056/rounds/`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 7/8 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-12
<!-- /ANCHOR:summary -->

---
