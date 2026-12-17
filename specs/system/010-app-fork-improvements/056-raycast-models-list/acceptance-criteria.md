---
title: "Acceptance Criteria: Phase 56: raycast-models-list"
description: "The criteria the Models list step satisfies before it closes, each with evidence observed in the clone, rebased onto d81a564."
trigger_phrases:
  - "raycast models list acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 56: raycast-models-list

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/056-raycast-models-list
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
| AC-001 | REQ-001 | Given Models, When it opens, Then one searchable list grouped by category with a status chip per row and a detail pane shows | Renders 31 to 35 and 31b to 31f in `~/muesli-recovery/056-work/after5/`; `ModelsListLayoutTests` checks grouping, search, scope and chips | Met | - |
| AC-002 | REQ-002 | Given any model, When a person downloads, pauses, updates, sets active, deletes or changes a variant or language, Then the same flow runs as before from the pane, Return and Command-K | The cards keep their flow calls and alerts; the actions call the same functions; delete and every update, the Nemotron 3.5 update included, set a confirmation state that the pane, Return, double-click and Command-K share; rows read only the model library and `settingsModelAvailability` | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then no new failures appear and the build passes | `~/muesli-recovery/056-work/loop/r1-gate1.log` and `r1-gate2.log`: `Test run with 2106 tests in 195 suites passed` twice; `build3.log`: the `ok` line | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it and the new keys avoid the menu | `ModelsListLayoutTests` (7 tests) with the menu collision check; the section list order test updated | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockup | `render-r5.log`: `wrote 117 pictures`; the 23 Settings and Models pictures copied, two full-height Models ones removed; 10 comparison images listed in `audit.md` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `85782c0` and `d81a564`, playbook 0, convention 21 and 0 | Met | - |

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

**Closeable:** Yes, for the hand-back. The design review and landing on main stay with the coordinator.
<!-- /ANCHOR:closure -->
