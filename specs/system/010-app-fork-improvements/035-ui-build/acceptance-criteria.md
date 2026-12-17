---
title: "Acceptance Criteria: Phase 35: ui-build"
description: "The criteria the UI build packet satisfies before it closes, each one met with the evidence observed in the scratch clone."
trigger_phrases:
  - "ui build acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
# Acceptance Criteria: Phase 35: ui-build

<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/035-ui-build
**Level:** 2
**Status:** Complete
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given each build phase, When it is gated, Then the full gate passes twice and the build prints its `ok` line before the next phase | `tasks.md` T040 and T041; phase 5: `035-work/logs/refine/gate-final1.log` and `gate-final2.log` print `1886 tests in 153 suites passed`, `build.log` ends with the `ok` line | Met | - |
| AC-002 | REQ-002 | Given a behavior change, When it is built, Then a test fails before the fix, passes after, and catches a named mutant | Phase 1 to 4 mutants in `tasks.md` T007, T015, T019, T020, T025, T036; phase 5: `field-red.log` 10 issues, `find-red.log` 3, `hue-red.log` 9, `floor-red.log` 1, then green, and `mutants.log` 13 issues across four tests | Met | - |
| AC-003 | REQ-003 | Given a visual change, When the gate runs, Then the view tests stay green and the render harness shows the changed screens | `035-work/renders/p1-100` to `final-100` and `refine-100` in Light, Dark and Ultra Dark; the unreachable views are named in T043 | Met | - |
| AC-004 | REQ-004 | Given a skipped item, When `tasks.md` records it, Then it names the item, the reason and the evidence | `tasks.md` T008 to T013, T029 to T031, T038, T045 | Met | - |
| AC-005 | REQ-005 | Given the code changes, When the docs are checked, Then catalog, playbook, history, fork markers and the delta list follow and the checkers match the baseline | `docchecks.sh`: anchors 1, playbook 0, convention 21 and 0, as at the baseline; T017, T028, T053, T052 | Met | - |
| AC-006 | REQ-006 | Given an empty field, When it renders in Light, Dark or Ultra Dark, Then its placeholder is clearly dimmer than a value, still at 4.5:1, and at the value's weight | `muesli-color-roles-tests.swift` `fieldPlaceholderAndValue` failed when the placeholder took the value color and passes now; placeholder 4.61, 5.94 and 8.42 against value 14.81, 13.62 and 19.80 on the field fill; `035-work/renders/refine-100/dictionary-*-100-1225x800.png` | Met | - |
| AC-007 | REQ-007 | Given the verify pass, When it finds a defect, Then the finding carries a file and the evidence and is fixed with a test or a render, or reported with its reason | `implementation-summary.md`, Findings of the verify pass and Known Limitations | Met | - |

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
`decision-record.md`.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met with evidence observed in the scratch clone. The live check in the running app is not a criterion of this packet: it waits for the operator to apply and install the patch, and `tasks.md` T045 records it as not run.
<!-- /ANCHOR:closure -->
