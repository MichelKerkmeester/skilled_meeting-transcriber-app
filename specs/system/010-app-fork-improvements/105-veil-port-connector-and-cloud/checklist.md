---
title: "Checklist: veil-port-connector-and-cloud"
description: "The working checklist for phase 105: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port connector and cloud checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-connector-and-cloud

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The stdio server passes the protocol tests. Evidence: `ConnectorProtocolTests` passes in `scratch/focused.log`, `scratch/gate1.log` and `scratch/gate2.log`, covering initialize version negotiation, ping, notifications, tools list schemas, tools call dispatch, method and parse errors, line framing, command and spec registration and the built `transcriber-cli` process over stdio.
- [x] CHK-102 The theme tools pass schema tests and refuse bad arguments. Evidence: `ConnectorToolTests` and `ConnectorProtocolTests` pass in the focused run and both gates, checking all eight tool schemas and required properties, missing name or id, a bad style type, a bad shape enum, an unknown theme id, an unknown tool, a bad scope type and a calendar scope with plain reasons, plus create, get, update, built-in copy, delete and apply round trips.
- [x] CHK-103 No tool reads live data and sync off makes no network call. Evidence: `ConnectorToolTests.previewsUseSampleDataOnly` proves previews repeat the invented `Sample meeting` picture and name sample data only, `sourceGuardProvesNoLiveDataOrNetwork` scans the connector and preview sources for calendar, meeting, store and network symbols, and `syncDefaultsOffAndMakesNoNetworkCall` runs every tool with a spy transport seeing zero calls and checks the off default and not-configured state with no transport.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` on the feature tree shows 29 tests in 5 suites passed with `gate exit=0`. Gate run 1 and gate run 2 each show 3338 tests in 316 suites passed with zero failures, equal counts and `gate exit=0`, each with `VEIL-PROVENANCE registered=34 marked=34`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=73b2ba4bcfdd40c17b92b1fc9bf8795352e5dfcb`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`) and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
