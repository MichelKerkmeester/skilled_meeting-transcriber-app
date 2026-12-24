---
title: "Checklist: veil-port-overlay-artwork"
description: "The working checklist for phase 100: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "veil port overlay artwork checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: veil-port-overlay-artwork

One line per thing that has to be true before this phase is called done. Planning lines are ticked from the r086 lane on 2026-12-18. Build lines stay unticked until the build lane runs and reads its own evidence.

## Planning

- [x] CHK-001 Packet docs authored (spec.md, plan.md, tasks.md, checklist.md, description.json, graph-metadata.json, scripts/done-check.sh).
- [x] CHK-002 Registered in the parent phase map and the parent graph metadata children_ids.
- [x] CHK-003 Named in the 086 research phase plan at `../086-veil-feature-port/research/research.md` section Q5.

## Build

- [x] CHK-101 The artwork renders inside our overlay window at the fixed snapshot sizes. Evidence: `OverlayArtworkTests.backgroundsRenderAtFixedSizes` and `compositionsRenderAtFixedSizes` passed in the focused run and both gates, with `OVERLAY-ARTWORK-RENDER` lines naming all 13 `ThemeLayout` compositions at 1120x790 and 520x600, covering the 14 Veil composition files including ThemeGrid and CardParts.
- [x] CHK-102 The shader compile test and the quality fallback pass. Evidence: `OverlayArtworkTests.shadersCompileAndFallBack` compiled the Metal library and pipeline, snapshotted liquid, and rendered all nine Canvas fallbacks at both fixed sizes. `qualityTiersAndScaleAdaptation` proved the tier fallback and the scale controller.
- [x] CHK-103 Reduced motion removes the urgency animation. Evidence: `OverlayArtworkTests.urgencyMotionAndReducedMotion` proved the urgency curve and that `OverlayUrgency.forOverlay`, `OverlayMotion.entranceAnimation` and `OverlayMotion.artworkAnimates` all remove motion under Reduce Motion, and rendered the reduced overlay.
- [x] CHK-190 The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: focused run 9 tests in 2 suites passed after 0.604 seconds, gate run 1 and gate run 2 each 3269 tests in 306 suites passed with zero failures, both `gate exit=0`.
- [x] CHK-191 `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=c43d8284`, passes the README image check (`readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS`) and ends with the signed staging `ok` line.
- [x] CHK-192 `validate.sh --strict` on this packet prints `RESULT: PASSED`. Evidence: validator output recorded in `implementation-summary.md`.
- [ ] CHK-193 Operator rows, deferred to the operator.
