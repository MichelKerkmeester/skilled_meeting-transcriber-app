---
title: "Checklist: veil-port-cross-app-panel"
description: "The working checklist for phase 104: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port cross app panel checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-cross-app-panel

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [ ] CHK-101 The operator decision is recorded before any build.
- [ ] CHK-102 The panel shows over other apps and dismisses on Escape in tests.
- [ ] CHK-103 The hotkey tap is listen-only and the synthetic event tests pass.
- [ ] CHK-104 The runtime swipe check on real hardware is the operator's row.
- [ ] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`.
- [ ] CHK-191 `fork.sh build` ends with `ok`.
- [ ] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`.
- [ ] CHK-193 Operator rows, deferred to the operator.
