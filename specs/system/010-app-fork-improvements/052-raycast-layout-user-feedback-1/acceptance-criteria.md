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
**Status:** Closed as superseded on 2026-12-18 in the recD lane
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the four requests, When the pass ends, Then each is built and shown before and after | Five images in `~/transcriber-recovery/052-work/sbs/`, each viewed: pane notes, column, player, player row, People | Met | - |
| AC-002 | REQ-002 | Given new keys, When they are checked, Then none belongs to a menu item or the page, and every old action stays | `columnKeysAvoidMenuAndPage` passes; the People and meeting panels are unchanged | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | Both gates: `Test run with 2110 tests in 194 suites passed` (base 2099), logs in `~/transcriber-recovery/052-work/loop/`; `fork.sh build` printed its `ok` line | Met | - |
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

Closed on 2026-12-18 in the recD lane as superseded, by operator decision (Q001 in `decision-record.md`). Every row above was Met from evidence observed in the clone on 2026-12-12 and stays Met as a record of that verification. Two built elements were deliberately undone after landing and are recorded as superseded, not as open work: the People hero blocks (AC-001, T014) were removed on purpose by 089-people-inline-fields (ADR-001), and the player's Info Blue color (AC-001, T013) was reversed to Mist by a later pass (ADR-002). Both carry path:line evidence at HEAD in `decision-record.md` and `implementation-summary.md`, and nothing is restored. The design review of the side-by-side images and the live-window checks no render shows stay with the operator and are listed as operator items in `implementation-summary.md`.
<!-- /ANCHOR:closure -->
