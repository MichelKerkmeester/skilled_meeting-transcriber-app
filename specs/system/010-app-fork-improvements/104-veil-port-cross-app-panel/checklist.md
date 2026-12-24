---
title: "Checklist: veil-port-cross-app-panel"
description: "The working checklist for phase 104: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port cross app panel checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-cross-app-panel

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. The packet closed as superseded on 2026-12-19 before any build ran, so the Build lines are moot except CHK-101, whose recorded decision is why the phase was dropped.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The operator decision is recorded before any build. Evidence: the operator decision of 2026-12-18 dropped the phase per the 086 research recommendation, recorded at `app/design-system/styles/veil-provenance.md:33` and in `spec.md` Status. No build ran.
- [ ] CHK-102 The panel shows over other apps and dismisses on Escape in tests.
- [ ] CHK-103 The hotkey tap is listen-only and the synthetic event tests pass.
- [ ] CHK-104 The runtime swipe check on real hardware is the operator's row.
- [ ] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`.
- [ ] CHK-191 `fork.sh build` ends with `ok`.
- [ ] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`.
- [ ] CHK-193 Operator rows, deferred to the operator.

Closure note, 2026-12-19 (veil lane): the packet closed as superseded, dropped per the 086 research recommendation (`app/design-system/styles/veil-provenance.md:33`). The phase was never built, so CHK-102 to CHK-193 are moot and stay unticked, not met. No panel, hotkey tap, swipe or blocker exists to test, render or check on real hardware. Operator rows are listed in `implementation-summary.md`.
