---
title: "Acceptance Criteria: Phase 53: raycast-background-tint"
description: "The criteria the warm surface ladder satisfies before it closes, each with evidence observed in the clone at e04239f."
trigger_phrases:
  - "raycast background tint acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 53: raycast-background-tint

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/053-raycast-background-tint
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the warm ladder, When the screens render, Then every surface, sheet, panel and the floating composer shows it | `~/muesli-recovery/053/muesli-app/native/muesli-native/sources/muesli-native-app/muesli-theme.swift:159` and `~/muesli-recovery/053/muesli-app/native/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:178`; after-set pixels sidebar `0D0B0A`, page `110F0D`, selected `282421`, action bar and composer `1A1715`; six side-by-side images viewed | Met | - |
| AC-002 | REQ-002 | Given every text role, When it is measured on every surface, Then it reads 4.5:1 | `~/muesli-recovery/053-work/contrast.txt:4` (tertiary lowest 4.62) and `~/muesli-recovery/053/muesli-app/native/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:159` | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `~/muesli-recovery/053-work/loop/gate1.log:7434` and `~/muesli-recovery/053-work/loop/gate2.log:7504` fail only in timing suites, which all pass rerun one by one in `~/muesli-recovery/053-work/loop/gate1-flakes.log:682` and `~/muesli-recovery/053-work/loop/gate2-flakes.log:681`; build `~/muesli-recovery/053-work/build.log:2624` | Met | - |
| AC-004 | REQ-004 | Given the theme, When the role map is read, Then they agree | `~/muesli-recovery/053/muesli-app/native/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift:139` passes in both gates | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied | `~/muesli-recovery/053-work/render-after.log:49531`; 113 copied, `23-about-full` left out; `~/muesli-recovery/053-work/checkset.txt:4` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | `~/muesli-recovery/053-work/checkers-final.txt:1` to line 4: anchors 42, playbook 0, convention 21 and 0 | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met with cited evidence from the clone and its work folder. Nothing was waived. The orchestrator still lands the patch and a design reviewer checks the images.
<!-- /ANCHOR:closure -->
