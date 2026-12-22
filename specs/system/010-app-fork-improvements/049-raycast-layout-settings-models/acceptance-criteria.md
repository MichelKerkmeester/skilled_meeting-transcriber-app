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
**Status:** Closed on 2026-12-18 in the recB lane as superseded by 093-settings-modal, 056-raycast-models-list and 054-raycast-shared-search
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given Settings or Models, When either opens, Then a section list with a Models group replaces the strips and opens every pane and category | Renders 26 to 35 in `~/transcriber-recovery/049-work/after12/` show the list, and 26c shows the section menu at the 520 point minimum; `SettingsSectionListTests` checks the order and opening | Met | - |
| AC-002 | REQ-002 | Given any setting or model, When a person looks for it, Then it is still on its pane and the model buttons still act | Pane bodies are unchanged apart from layout; Models keeps every download, Set Active and delete control and its alerts; the hover link to System Settings stays available to VoiceOver | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `gate6.log` and `gate7.log`: `Test run with 2089 tests in 194 suites passed`; `build.log`: the `ok` line | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it and each changed existing test is explained | Three new suites (11 tests) and the editor test in both styles; reasons in `implementation-summary.md` | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockup | `render-after12.log`: `wrote 108 pictures`; the 20 Settings and Models pictures that differ from a clean 4391285 render copied, each viewed for fixture data only; 13 comparison images in `~/transcriber-recovery/049-work/sbs/` listed in `audit.md` | Met | - |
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

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane as superseded.

All six rows are Met with evidence observed in the clone at 4391285 on 2026-12-12 (the gate passed twice at 2089 tests in 194 suites and the build printed its `ok` line). The rows stay Met because they record what was observed at landing. The packet is superseded on purpose: 093-settings-modal replaced the section list and the section menu with a Settings window of toolbar tabs and one toolbar search, 056-raycast-models-list (restated by 071) replaced the model groups with one searchable Models list and a detail pane, and 054-raycast-shared-search replaced the per-screen search recipe with `TranscriberSearchBar`. The supersession is recorded in decision-record.md ADR-001. The recB lane implemented the still-live items the audit named on 2026-12-18: the dead section-list API is removed and the playbook steps that described the retired list are reworded. `scratch/049.patch` is gitignored (`.gitignore:41`) and absent, so the patch check cannot re-run. The code landed through later packets and the current tree carries it.
<!-- /ANCHOR:closure -->
