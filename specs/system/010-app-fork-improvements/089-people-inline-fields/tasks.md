---
title: "Tasks: Phase 89: people-inline-fields"
description: "The task list for the People editable table on the shared inline-table component, with the evidence for each done task."
trigger_phrases:
  - "people inline fields tasks"
  - "phase 89 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 89: people-inline-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[x]` | Done, with the evidence named on the line |
| `[ ]` | Open |
| `[O]` | The operator's, in the installed app |
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline

- [x] T001 088 passed its gates: 2947 tests in 251 suites twice, per `~/transcriber-recovery/builds/q088-summary.md`. The clone starts from its head `f207cbc5`
- [x] T002 Checker baseline at `f207cbc5`: catalog entries 276, one known finding, playbook 276 and 0, convention 0, README images PASS
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Store read and table rules

- [x] T003 `meetingPersonFacts()` in `speaker-identity-store.swift`: first email and strongest source per person, one SELECT
- [x] T004 `people-table-layout.swift`: sort keys, `PeopleSort` with memory, columns with drop order, sort with the unnamed voices pinned, cell words, fold limits and key outcomes
- [x] T005 `PeopleTableTests` with 12 tests and `PeopleFactsReadTests` with 1, both in `TEST_FILTERS`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shared additions and design system

- [x] T006 `transcriber-inline-table.swift`: group line, disclosure, child row. `inline-table-layout.swift`: sort memory and the pinned group words
- [x] T007 Key monitor takes the side arrows on an opt-in, and a Space key cap reads Space, tested in `TranscriberKeyRoutingTests.sideArrowsAreOptIn`
- [x] T008 Design system README bullets, the People block in the HTML Editable Table entry and the mapping row for the pinned group
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: People page

- [x] T009 `people-table.swift`: person row with the name field or Contacts lock, voice cell, unnamed voice row
- [x] T010 `people-view.swift` rebuilt on the table: inline name edit, Space playback, folds, keys, bar, panel actions. Hero, pane and rename alert removed
- [x] T011 `people-view-model.swift`: email and source per person, unnamed voice ranges, folded meetings, the sample a row plays
- [x] T012 The People marker string kept as the name cell's help and hint, so the build's marker check still finds it
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Renders and docs

- [x] T013 Renders 12, 12b to 12e, 13, the context menu and two component galleries, full set redrawn at the code commit, `check_set.py` passes
- [x] T014 Catalog entries and anchors, playbook scenarios, changelog `v0.1.1.0.md`, README and fork README
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T015 Build prints its `ok` line, recorded in `scratch/build.log`
- [x] T016 Two gate runs pass at or above 2928 tests, recorded in `scratch/gate1.log` and `scratch/gate2.log`
- [x] T017 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T018 Manual and VoiceOver checks in the installed app, listed in `checklist.md`
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` except the operator's `[O]` rows
- [x] Unit tests for sorting, name commit and revert and the keyboard pass in focused runs
- [x] Both gate runs pass at or above 2928 tests
- [ ] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Design decision**: `decision.md` Option A
- **Working checklist**: `checklist.md`
- **Closure gate**: `acceptance-criteria.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, Option A approved in `decision.md`
- [x] CHK-103 [P1] 088 gate results read and the checker baseline captured at `f207cbc5`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed table code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `PeopleTableTests` and `PeopleFactsReadTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. Mockup names swapped for placeholders, fixture emails on `example.com`
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, README, fork README and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 7 | 6/7 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
