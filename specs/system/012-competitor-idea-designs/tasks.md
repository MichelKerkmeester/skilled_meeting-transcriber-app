---
title: "Tasks: Competitor idea designs for the Skilled Transcriber fork"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "competitor idea designs tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Competitor idea designs for the Skilled Transcriber fork

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation
<!-- FILL: Keep the prefix table and add the two shell variables this task list uses. GOOD: `R` is `scripts/rotate-logs.sh`. `A` is `logs/archive/`. WEAK: Variables are defined below. -->

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`P` is `specs/system/012-competitor-idea-designs`. `R` is `P/research`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup
<!-- FILL: Replace the sample tasks with the real setup steps. Each task names a file and a verify command. GOOD: T001 Confirm `logs/archive/` holds 10 archives. Verify: `ls logs/archive | wc -l` prints 10. WEAK: T001 Set up the project. -->

- [x] T001 Scaffold the packet (`P`). Verify: `ls P` lists `spec.md`, `plan.md` and `tasks.md`.
- [x] T002 Write the packet goal with `/create:goal :auto` (`P/goal.md`). Verify: `node .skilled/skills/sk-doc/sk-create-goal/scripts/check-goal.cjs P` prints `RESULT: PASSED`.
- [x] T003 Seed the frontier and write the fan-out inputs (`R/frontier-seed.json`, `R/fanout-config.json`). Verify: `ls R` lists both files.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation
<!-- FILL: Write one implementation task per file change. Add a `Verify:` line with the command and its expected output. GOOD: T002 Add the `--keep <n>` branch. Verify: `--keep 3` leaves 3 archives. WEAK: T002 Implement the feature. -->

- [x] T004 Run the fan-out with `fanout-run.cjs` (`R/lineages/`). Verify: `R/orchestration-summary.json` lists four lineages as succeeded.
- [x] T005 Merge the lineage registries (`R/findings-registry.json`). Verify: `fanout-merge.cjs` exits 0.
- [x] T006 Synthesize the ranked designs (`R/research.md`). Verify: `rg -c '^## ' R/research.md` prints 17 or more.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification
<!-- FILL: Write one verification task per requirement. Each one runs a command. GOOD: T003 Run both invocations. Verify: `ls logs/archive | wc -l` prints 3 and 10. WEAK: T003 Test everything. -->

- [x] T007 Spot check five cited source tags against the committed tree (`R/research.md`). Verify: each tagged line shows the cited code.
- [x] T008 Validate the packet (`P`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh P --strict` prints `RESULT: PASSED`.
- [x] T009 Record the result (`P/implementation-summary.md`). Verify: `rg -n 'YOUR_VALUE_HERE' P/implementation-summary.md` prints nothing.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria
<!-- FILL: Keep the three completion lines and add the one artifact that proves the phase is done. GOOD: `--keep 3` leaves 3 archives and the suite passes. WEAK: Work is complete. -->

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] `R/research.md` holds the ranked designs and `validate.sh --strict` prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References
<!-- FILL: Name the spec and plan files. Add the decision record when the packet has one. GOOD: Specification: `spec.md`. Plan: `plan.md`. WEAK: See the other docs. -->

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
