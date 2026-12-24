---
title: "Checklist: veil-port-theme-engine"
description: "The working checklist for phase 099: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port theme engine checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-theme-engine

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The theme model resolves every colour through our roles and the conformance tests pass. Evidence: `OverlayThemeConformanceTests.chromeResolvesThroughRoleMap` passed in the focused run and both gates, with the seven-row theme role table in `mapping.md` checked against `TranscriberTheme`.
- [x] CHK-102 The .veiltheme codec round-trips and refuses a bad file with a reason. Evidence: `OverlayThemeCodecTests.builtInThemesRoundTrip` and `badInputIsRefused` passed in the focused run and both gates.
- [x] CHK-103 Chrome stays on our tokens under every theme. Evidence: `OverlayThemeConformanceTests.artworkFollowsTheFlag` and `chromeViewsStayedOnDesignTokens` passed in the focused run and both gates.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: focused run 15 tests in 3 suites, gate run 1 and gate run 2 each 3264 tests in 305 suites with zero failures, both `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=22c80fe7`, passes the README image check and ends with the signed staging `ok` line.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
