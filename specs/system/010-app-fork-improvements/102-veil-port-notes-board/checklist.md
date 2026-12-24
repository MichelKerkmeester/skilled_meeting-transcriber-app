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

- [x] CHK-101 The board store passes create, colour, label and delete tests. Evidence: `BoardStoreTests.createColourLabelDelete`, `taskLifecycle` and `labelLifecycle` pass in the focused run and both full gates, alongside the undo, conversion, ordering, persistence and sample tests of the suite.
- [x] CHK-102 The masonry layout passes at the fixed widths. Evidence: `BoardLayoutTests.masonryColumns` and `masonryPlacement` pass at widths 190, 200, 400, 610, 800 and 2000, and the card, task rail, editor and board renders pass with 8 `BOARD-RENDER` lines per gate log.
- [x] CHK-103 The task parser passes for tasks, due dates and completion. Evidence: `TaskParserTests` passes all 6 tests for titles, important marks, day words, clock times, rolling a passed time to tomorrow, invalid times, completion, sections and smart sorting.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` shows 28 tests in 5 suites passed with `gate exit=0`, `scratch/focused2.log` shows 155 tests in 19 suites passed with `gate exit=0`, and gate run 1 and gate run 2 each show 3308 tests in 312 suites passed with zero failures and `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=2a2e8f59`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`) and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
