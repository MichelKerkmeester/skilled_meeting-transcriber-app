---
title: "Tasks: Short deep reviews of each fork improvement phase before its commit"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "phase reviews tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Short deep reviews of each fork improvement phase before its commit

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Snapshot `git status` and confirm the links (`.skilled`, `.opencode`, `.pi`, `.vibe`). Verify: `ls -d .skilled .opencode .pi .vibe` lists all four.
- [x] T002 Scaffold this packet and write `goal.md` (`goal.md`). Verify: the goal checker prints `PASSED`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Run the phase 007 fan-out review with two lineages (`review/`). Verify: `review/orchestration-summary.json` lists two lineages with three iterations each.
- [x] T004 Rerun a failed or empty lineage on the other executor (`review/lineages/`). Verify: no lineage reports fewer than three iterations.
- [x] T005 Merge the lineages and compile the report (`review/review-report.md`). Verify: the report names a verdict and the merged counts.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T006 Read each P0 and P1 finding against the working tree (`review/review-report.md`). Verify: each finding is marked verified or refuted in the report notes.
- [x] T007 Validate the packet (`specs/system/013-phase-reviews`). Verify: `validate.sh --strict` prints `RESULT: PASSED`.
- [x] T008 Compare `git status` with the starting snapshot. Verify: no path outside `specs/personal/` differs.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] `review/review-report.md` exists and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
