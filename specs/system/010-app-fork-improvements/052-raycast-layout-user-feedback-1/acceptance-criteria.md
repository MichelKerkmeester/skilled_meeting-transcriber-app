---
title: "Acceptance Criteria: Phase 52: raycast-layout-user-feedback-1"
description: "The criteria the four user-requested changes satisfy before they close, each with evidence observed in the clone at d81a564."
trigger_phrases:
  - "raycast layout user feedback acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 52: raycast-layout-user-feedback-1

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/052-raycast-layout-user-feedback-1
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
| AC-001 | REQ-001 | Given the four requests, When the pass ends, Then each is built and shown before and after | Five images in `~/muesli-recovery/052-work/sbs/`, each viewed: pane notes, column, player, player row, People | Met | - |
| AC-002 | REQ-002 | Given new keys, When they are checked, Then none belongs to a menu item or the page, and every old action stays | `columnKeysAvoidMenuAndPage` passes; the People and meeting panels are unchanged | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | Both gates: `Test run with 2110 tests in 194 suites passed` (base 2099), logs in `~/muesli-recovery/052-work/loop/`; `fork.sh build` printed its `ok` line | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it | 7 new tests, 1 replaced, 1 updated in five test files, all passing in both gates | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied with fixtures only | `render-after.log`: `wrote 111 pictures` (108 at `d81a564`); 20 pictures copied (3 new); each added picture viewed, fixture names only | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42, playbook 0, convention 21 and 0; `check_set.py` prints `RESULT: PASS` | Met | - |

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

Every row is `Met` from evidence observed in the clone. The design review of the images, landing the patch and checking the real window, which no harness render shows, stay with the orchestrator and the operator.
<!-- /ANCHOR:closure -->
