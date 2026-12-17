---
title: "Acceptance Criteria: Phase 47: raycast-layout-fidelity"
description: "The criteria the fidelity pass satisfies before it closes, each with evidence observed in the clone at 459bdae."
trigger_phrases:
  - "raycast layout fidelity acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 47: raycast-layout-fidelity

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/047-raycast-layout-fidelity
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
| AC-001 | REQ-001 | Given the audit's gap list, When the pass ends, Then each gap is fixed or listed with its reason | The fixed and open list in `audit.md` section "Phase 2 result"; the comparison images in `~/muesli-recovery/047-work/sbs-final/` reviewed | Met | - |
| AC-002 | REQ-002 | Given a control the mockup drops, When a person needs it, Then it is a Command-K row | Search date range and Filter by app are panel rows (`global-search-panel.swift`); Dictations app filter moved to the search bar chip; folder add and fold stay on the hovered Meetings row | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | Gate twice: not run, held by the coordinator's stop on runs that may ask for screen access; one earlier gate passed (`gate-pre2.log`: `2055 tests in 189 suites passed`). Build: `build.log` prints the `ok` line from the final tree | Unmet | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it | Tests added or updated in `sidebar-layout-tests.swift`, `meetings-list-layout-tests.swift`, `activity-list-layout-tests.swift`, `global-search-layout-tests.swift`, `meeting-detail-chrome-tests.swift`; they passed in `gate-pre2.log` | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockups | `render-after2.log`: `wrote 105 pictures`; 68 pictures copied; six comparison images listed in `audit.md` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with a sorted diff against `459bdae` that is empty, playbook 0, convention 21 and 0 | Met | - |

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

**Closeable:** No

AC-003 is open: the two final gates wait for the coordinator to clear running the test binary again. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
