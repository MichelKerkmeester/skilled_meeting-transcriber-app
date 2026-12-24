---
title: "Checklist: veil-port-widget-system"
description: "The working checklist for phase 101: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port widget system checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-widget-system

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The data feed passes its tests against sample data. Evidence: `WidgetDataTests.sampleFeed`, `liveCalendarMapping`, `weatherFixture` and `musicFeed` pass in the focused run and both gates; the feed maps calendar events without emails, parses weather fixtures and reads the not-configured music state.
- [x] CHK-102 Every widget kind renders with live and sample data. Evidence: `WidgetLayoutTests.everyKindRenders`, `everyLookAndSizeRenders` and `unconfiguredAndAccessStatesRender` pass in the focused run and both gates, and each gate log holds 49 `WIDGET-RENDER` lines covering the seven kinds, their looks, resized boxes, the music not-configured and configured states and the three reminders access states.
- [x] CHK-103 Placement persists across relaunch and adapts across window sizes. Evidence: `WidgetDataTests.placementAndAdaptation` and `gridAndSanitising`, plus `WidgetLayoutTests.inspectorResizeAndPersistence`, `adaptationAcrossWindowSizes` and `boardLayoutPlacement` pass; `MyWidgets` reloads the boards, style and pages from defaults, and `WidgetSpot.adapted` and `WidgetBoardLayout.arrange` keep widgets on the page and clear of the Up next area.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused.log` shows 67 tests in 10 suites passed after 10.418 seconds with `gate exit=0`; gate run 1 and gate run 2 each show 3284 tests in 308 suites passed with zero failures and `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=b45ddf3e`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`) and ends with the signed staging `ok` line and `build exit=0`.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
