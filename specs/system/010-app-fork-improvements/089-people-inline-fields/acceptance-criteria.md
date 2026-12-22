---
title: "Acceptance Criteria: the People editable table"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "people inline fields acceptance criteria"
  - "people table acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the People editable table

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `089-people-inline-fields`
**Level:** 2
**Status:** Built locally on branch `q089`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given People, When it opens, Then every field of each person shows on the row | Render `12-people`, `PeopleTableTests.words` | Met | - |
| AC-002 | REQ-002 | Given the page, When a row is selected, Then no pane opens, samples play from the row and the panel, and meetings fold out | done-check leg 2, renders `12-people` and `12c-people-editing` | Met | - |
| AC-003 | REQ-003 | Given a name, When it is edited, Then Return or leaving saves, Escape reverts then leaves, an empty name is refused and a Contacts name shows its lock and note | `PeopleTableTests.commitAndRevert`, `keys`, render `12c-people-editing` | Met | - |
| AC-004 | REQ-004 | Given a column header, When it is clicked, Then the table sorts in the column's first direction and a second click reverses, empty email last, ties by name | `PeopleTableTests.everyColumnSorts`, `emailsAndTies`, `headerClicks` | Met | - |
| AC-005 | REQ-005 | Given unnamed voices, When any sort is chosen, Then they stay pinned above the people | `PeopleTableTests.unnamedStayPinned` | Met | - |
| AC-006 | REQ-006 | Given an empty search, When Space or the side arrows are pressed, Then the voice plays or stops and the meetings fold out or in, and with a query they stay with the field | `PeopleTableTests.keys`, `bareKeys`, `TranscriberKeyRoutingTests.sideArrowsAreOptIn` | Met | - |
| AC-007 | REQ-007 | Given the sort chip, When opened, Then every column and both directions are offered and the choice is kept for the next visit | `PeopleTableTests.sortMemory`, `TranscriberInlineTableTests.pinnedGroupAndSortMemory` | Met | - |
| AC-008 | REQ-008 | Given a narrow window or 200 percent zoom, When the page draws, Then Source, Email, Last met and Meetings give way in turn and Name and Voice stay | `PeopleTableTests.narrowWindowKeepsNameAndVoice`, renders `12d-people-200` and `12e-people-min` | Met | - |
| AC-009 | REQ-009 | Given the shared component, When read, Then the additions use theme roles and `rem` only and the design system documents them | done-check legs 1 and 4 | Met | - |
| AC-010 | REQ-010 | Given the store, When the page reads it, Then emails are only read, no schema changes and the same people are listed | `PeopleFactsReadTests.factsPerPerson`, done-check leg 2 | Met | - |
| AC-011 | REQ-011 | Given the final tree, When built and gated twice, Then the build prints `ok` and both gates pass at or above 2928 tests with both new suites | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check legs 7 and 8 | Met | Both gates 2957 tests in 253 suites, exit 0 |
| AC-012 | REQ-012 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 5, 6 and 9 | Met | - |
| AC-013 | REQ-003 | Given the installed app, When focus, input methods, dictation, the keyboard, playback, zoom and the narrow window are checked by hand, Then each behaves as the playbook says | `scratch/manual.md` manual rows | Deferred to the operator | The brief forbids installing or driving the app because the operator may be recording |
| AC-014 | REQ-001 | Given VoiceOver, When a row, a header, the pinned group and the voice cell are read, Then each reads its values and the play and fold actions work | `scratch/manual.md` VoiceOver row | Deferred to the operator | Same reason as AC-013 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes for the agent rows. AC-001 to AC-012 are Met. AC-013 and AC-014 are deferred to the operator, who runs them in the installed app.
<!-- /ANCHOR:closure -->
