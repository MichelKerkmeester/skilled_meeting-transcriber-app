---
title: "Tasks: Competitor research: what Skilled Transcriber can learn from open-source meeting apps"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "competitor research tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Competitor research: what Skilled Transcriber can learn from open-source meeting apps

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup
<!-- FILL: Replace the sample tasks with the real setup steps. Each task names a file and a verify command. GOOD: T001 Confirm `logs/archive/` holds 10 archives. Verify: `ls logs/archive | wc -l` prints 10. WEAK: T001 Set up the project. -->

- [x] T001 Clone Meeting Transcriber beside the six other competitors (`specs/system/context/repositories/meeting-transcriber`). Verify: `ls specs/system/context/repositories | wc -l` prints 7.
- [x] T002 Seed the research frontier with six questions (`research/frontier-seed.json`). Verify: `wc -l < research/frontier-nodes.jsonl` prints 6 or more.
- [x] T003 Write the root config (`research/deep-research-config.json`). Verify: `rg -c fanout research/deep-research-config.json` prints 1 or more.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation
<!-- FILL: Write one implementation task per file change. Add a `Verify:` line with the command and its expected output. GOOD: T002 Add the `--keep <n>` branch. Verify: `--keep 3` leaves 3 archives. WEAK: T002 Implement the feature. -->

- [x] T004 Run the five research lineages (`research/lineages/`). Verify: `ls research/lineages` lists every lineage folder.
- [x] T005 Steer lineages that repeat themselves or miss a repository (`research/lineages/*/inbox.jsonl`). Verify: every one of the seven repositories appears in the iteration files.
- [x] T006 Merge the lineages (`research/findings-registry.json`). Verify: `ls research/findings-registry.json` prints the path.
- [x] T007 Write the synthesis (`research/research.md`). Verify: `ls research/research.md` prints the path.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification
<!-- FILL: Write one verification task per requirement. Each one runs a command. GOOD: T003 Run both invocations. Verify: `ls logs/archive | wc -l` prints 3 and 10. WEAK: T003 Test everything. -->

- [x] T008 Spot-check the cited lines of the top ideas (`research/research.md`). Verify: each checked file and line exists and shows the claim.
- [x] T009 Validate the packet (`spec.md`). Verify: `validate.sh specs/system/014-competitor-research --strict` prints `RESULT: PASSED`.
- [x] T010 Save continuity (`implementation-summary.md`). Verify: `rg -n "recent_action" implementation-summary.md` prints one line.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria
<!-- FILL: Keep the three completion lines and add the one artifact that proves the phase is done. GOOD: `--keep 3` leaves 3 archives and the suite passes. WEAK: Work is complete. -->

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References
<!-- FILL: Name the spec and plan files. Add the decision record when the packet has one. GOOD: Specification: `spec.md`. Plan: `plan.md`. WEAK: See the other docs. -->

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---



