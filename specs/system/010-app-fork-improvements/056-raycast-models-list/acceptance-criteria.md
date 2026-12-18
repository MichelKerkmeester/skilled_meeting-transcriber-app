---
title: "Acceptance Criteria: Phase 56: raycast-models-list"
description: "The criteria the Models list step satisfies at HEAD, each with evidence in this repository, the superseding 071 and 093 packets and the fixB lane verification."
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
**Status:** Closed on 2026-12-18 in the fixB lane, row and Settings navigation superseded by 071 and 093, manual checks in the running app deferred to the operator
**Date:** 2026-12-18
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given Models, When it opens, Then one searchable list grouped by category with a status chip per row and a detail pane shows | `app/muesli-native/sources/muesli-native-app/models-list-layout.swift:150-177` groups the list, `:248-256` and `:704-778` hold the 071 row fields, `app/muesli-native/sources/muesli-native-app/models-view.swift:158-166` puts the search in the Models tab of the Settings window, and `app/muesli-native/tests/muesli-tests/models-list-layout-tests.swift:68` covers grouping, search and scope. The published Dark renders include `31-models-dictation.png`, `31g-models-status-column.png`, `31h-models-language-chip-menu.png` and `31i-models-precision-download-pane.png`. Packet 071 restated the row and packet 093 made Models a Settings window tab (`specs/system/010-app-fork-improvements/093-settings-modal/implementation-summary.md:71`) | Met | - |
| AC-002 | REQ-002 | Given any model, When a person downloads, pauses, updates, sets active, deletes or changes a variant or language, Then the same flow runs as before from the pane, Return and Command-K | `app/muesli-native/sources/muesli-native-app/models-view.swift:925-955` builds the backend actions, `:1062-1136` keeps the shared alerts, the Nemotron 3.5 alert at `:1119-1136` and the pane Update button at `:1789`. The rows read the model library and `settingsModelAvailability` and no view body reads a model file | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then no new failures appear and the build passes | `specs/system/010-app-fork-improvements/056-raycast-models-list/implementation-summary.md:91-93` records the fixB lane build `ok` and both gates each `3179 tests in 290 suites passed` at head `c2dbdb47`, resolving the old contradictory hand-off counts | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it and the new keys avoid the menu | `app/muesli-native/tests/muesli-tests/models-list-layout-tests.swift:33-125` covers status, grouping, search, scope, row labels and key collisions, and `:170` and `:189` cover Bodhan chips. `app/muesli-native/tests/muesli-tests/models-list-layout-tests.swift:118` passes in both fixB lane gates | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockup | `app/assets/screenshots/screens/index.md:15` names Head `fb093240`, the Models pictures are present and `check_set.py` printed `RESULT: PASS` with 219 linked pictures. Packet 093 retired 31d and 31f (`specs/system/010-app-fork-improvements/093-settings-modal/scripts/done-check.sh:243`). The original 3A comparison images sit in `~/muesli-recovery/056-work/sbs/` outside this repository and are listed for the operator in `implementation-summary.md` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | fixB lane checkers: catalog anchors 147 before and 147 after, playbook 0, convention 55 before and after, README images `RESULT: PASS` with `stale=0`. This clone's parent already carried those catalog and convention counts and this lane added no finding | Met | - |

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

Every criterion is met with cited evidence at HEAD and the fixB lane verification. Packet 071 restated the row fields, packet 093 rebuilt Settings as a separate window with the Models tab, and the fixB lane closed the guide, playbook and dead search fields and removed the old contradictory hand-off counts. Manual checks in the running app are deferred to the operator and stay unticked. The original 3A comparison images sit outside this repository and remain an operator item.
<!-- /ANCHOR:closure -->
