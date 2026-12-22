---
title: "Acceptance Criteria: Phase 48: raycast-layout-people"
description: "The criteria the People screen satisfies before it closes, each with evidence observed in the clone at 31e36ad."
trigger_phrases:
  - "raycast layout people acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 48: raycast-layout-people

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/048-raycast-layout-people
**Level:** 2
**Status:** Complete
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the mockup, When the screen is drawn, Then its numbers match or each difference is listed | audit.md:45 and audit.md:72; `audit.md` sections 1 to 3: pane bands within 1 point, row, avatar and pane insets equal; `~/transcriber-recovery/048-work/sbs/people-list.png` and `people-detail.png` viewed | Met | - |
| AC-002 | REQ-002 | Given a speaker naming flow, When a person needs it, Then it is reachable | tasks.md:49; Play and delete a sample in the pane and the panel; Forget voice and Forget all voices in the panel; name an unnamed voice through Return; switches, review, undo and calibration in the voice settings sheet; playbook scenarios updated | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | tasks.md:61 and tasks.md:62; `gate-final6.log` and `gate-final8.log`: `Test run with 2068 tests in 191 suites passed`; `build.log`: `ok` ending in `Shortcuts metadata` | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it | tasks.md:51; `PeopleListLayoutTests` and `PeopleStoreTests` in `people-list-layout-tests.swift`, in `TEST_FILTERS`; 13 new test names against the 2055 baseline, none missing | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the changed shots are copied and set beside the mockup | tasks.md:53; `render-after.log`: `wrote 105 pictures`; 12-people, 12b-people-action-panel and 13-people-empty copied, 12-people-full removed | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | tasks.md:63; anchors 42 with a sorted diff against `31e36ad` that is empty, playbook 0, convention 21 and 0 | Met | - |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every row is `Met` with evidence observed in the clone. Nothing is applied on main or installed; landing waits for the design review of the comparison images.
<!-- /ANCHOR:closure -->
