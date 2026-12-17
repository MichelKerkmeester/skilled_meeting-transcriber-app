---
title: "Tasks: Phase 2: transcript-summary-improvement"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "transcript summary improvement tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 2: transcript-summary-improvement

<!-- SPECKIT_LEVEL: 1 -->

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

`IMP` is `references/improving-meetings.md`. `CLIP` is a 70 s wav cut from one meeting's recording.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Copy the router and skill into the phase scratch folder (`scratch/`). Verify: `ls scratch` listed `ROUTER.md` and `SKILL.md`. The copies now sit in `context/spec-scratch/` (git-ignored).
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Write the improvement workflows (`references/improving-meetings.md`). Verify: `rg -c '^### ' $IMP` prints at least 5.
- [x] T003 Add the `IMPROVE` intent and resource entry (`ROUTER.md`). Verify: `rg -n 'improving-meetings.md' ROUTER.md` prints a line.
- [x] T004 Add triggers, reference and rules (`SKILL.md`). Verify: `rg -n 'improving-meetings.md' SKILL.md` prints at least one line.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T005 Run the documented reading-copy command on the clip (`references/improving-meetings.md`). Verify: with the dictionary the output holds the right name and no misheard form. Without it, the misheard form.
- [x] T006 Run the router on an improvement request (`ROUTER.md`). Verify: the selection includes `references/improving-meetings.md`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] The clip run and the router run printed what T005 and T006 expect
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
