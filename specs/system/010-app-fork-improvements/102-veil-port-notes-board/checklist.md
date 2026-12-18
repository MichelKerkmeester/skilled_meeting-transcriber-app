---
title: "Checklist: veil-port-notes-board"
description: "The working checklist for phase 102: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port notes board checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-notes-board

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [ ] CHK-101 The board store passes create, colour, label and delete tests.
- [ ] CHK-102 The masonry layout passes at the fixed widths.
- [ ] CHK-103 The task parser passes for tasks, due dates and completion.
- [ ] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`.
- [ ] CHK-191 `fork.sh build` ends with `ok`.
- [ ] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`.
- [ ] CHK-193 Operator rows, deferred to the operator.
