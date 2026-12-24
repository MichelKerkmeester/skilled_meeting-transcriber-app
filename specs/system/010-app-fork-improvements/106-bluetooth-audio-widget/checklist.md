---
title: "Checklist: bluetooth-audio-widget"
description: "The working checklist for phase 106: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "bluetooth audio widget checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: bluetooth-audio-widget

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The device list passes with a fake source. Evidence: `BluetoothAudioTests.deviceListAndState` and `readsRunOnlyWhileWatching` pass in `scratch/focused.log` and both gates, checking the AirPods-first then connected then name order, connected and output state, device symbols, no read before a watcher, no timer after stop and no read for unknown or denied access.
- [x] CHK-102 Click to switch passes through the fake source. Evidence: `BluetoothAudioTests.switchFlow` passes, showing the fake source receives the output request for a connected device and the connect then output requests for a disconnected one, plus the switching state, both error messages and disconnect.
- [x] CHK-103 Permission is asked on Allow only and the denied state renders. Evidence: `BluetoothAudioTests.permissionAskedOnlyOnAllow` proves init, render and denied paths ask nothing, one Allow press asks once and a second press while pending is refused. `BluetoothAudioTests.widgetRenders` renders the unknown and denied states and proves no ask or read at render time.
- [x] CHK-104 The integration pass validates every port packet 097 to 105. Evidence: `validate.sh --strict` prints `RESULT: PASSED` for each packet 097 to 105, the 097 to 103 done-checks print `RESULT: PASS`, the provenance registry reads 32 registered and 32 marked, all checkers hold the lane baseline and the findings are recorded in `implementation-summary.md`.
- [ ] CHK-105 The runtime check on real hardware is the operator's row.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` at head `2b68a896` shows 57 tests in 9 suites passed with `gate exit=0`. Both full gate logs show zero failures, equal counts and `gate exit=0`, recorded in `implementation-summary.md`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=2b68a896004b7d222171a7070ac0142416eb0cc2`, passes the README image check and ends with the signed staging `ok` line and the command exited 0.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
