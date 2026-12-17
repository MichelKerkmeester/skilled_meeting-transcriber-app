---
title: "Implementation Plan: Short deep reviews of each fork improvement phase before its commit"
description: "Run one short fan-out deep review per phase on two executor groups, merge the lineages and verify the findings against the working tree before the phase's commit question."
trigger_phrases:
  - "phase reviews plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Short deep reviews of each fork improvement phase before its commit

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift review target, Node deep-loop runtime |
| **Framework** | `/deep:review:auto` fan-out through `fanout-run.cjs` |
| **Storage** | `review/` packet files, JSONL state log |
| **Testing** | None: the review reads code and runs no test |

### Overview
Two lineages review the phase in parallel, one on `cli-pi` with `deepseek-v4.1-flash-1017` at max and one on `cli-mistral-vibe` with `deepseek-flash`. The orchestrator merges the registries with strongest-restriction and checks each reported finding against the code. The first review covers phase 007, the auto-export overwrite and log rotation patch.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] `validate.sh --strict` prints `RESULT: PASSED`
- [ ] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Fan-out review loop.

### Key Components
- **`fanout-run.cjs`**: spawns the two lineages in a pool of two and rewrites their state.
- **`fanout-merge.cjs`**: merges the lineage registries and binds the P0, P1 and P2 counts.

### Data Flow
Each lineage writes iterations and deltas under `review/lineages/<label>/`. The merge reads those registries and the report step compiles `review/review-report.md`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

`validate.sh --strict` on the packet prints `RESULT: PASSED`. Each reported finding is read against the working tree before the report ranks it.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

`pi`, `vibe` 3.2.1 and Node with `--preserve-symlinks`. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a lineage writes outside the packet. Remove `review/` in this packet. The review changes nothing else.
<!-- /ANCHOR:rollback -->

---
