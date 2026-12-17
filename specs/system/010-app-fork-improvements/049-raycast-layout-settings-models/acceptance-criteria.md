---
title: "Acceptance Criteria: Phase 49: raycast-layout-settings-models"
description: "The criteria the Settings and Models step satisfies before it closes, each with evidence observed in the clone at 4391285."
trigger_phrases:
  - "raycast layout settings models acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 49: raycast-layout-settings-models

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/049-raycast-layout-settings-models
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
| AC-001 | REQ-001 | Given Settings or Models, When either opens, Then a section list with a Models group replaces the strips and opens every pane and category | Renders 26 to 35 in `~/muesli-recovery/049-work/after12/` show the list, and 26c shows the section menu at the 520 point minimum; `SettingsSectionListTests` checks the order and opening | Met | - |
| AC-002 | REQ-002 | Given any setting or model, When a person looks for it, Then it is still on its pane and the model buttons still act | Pane bodies are unchanged apart from layout; Models keeps every download, Set Active and delete control and its alerts; the hover link to System Settings stays available to VoiceOver | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `gate6.log` and `gate7.log`: `Test run with 2089 tests in 194 suites passed`; `build.log`: the `ok` line | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it and each changed existing test is explained | Three new suites (11 tests) and the editor test in both styles; reasons in `implementation-summary.md` | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockup | `render-after12.log`: `wrote 108 pictures`; the 20 Settings and Models pictures that differ from a clean 4391285 render copied, each viewed for fixture data only; 13 comparison images in `~/muesli-recovery/049-work/sbs/` listed in `audit.md` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `4391285`, playbook 0, convention 21 and 0 | Met | - |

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
