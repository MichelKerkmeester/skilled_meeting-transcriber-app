---
title: "Tasks: Phase 88: dictionary-inline-fields"
description: "The task list for the Dictionary editable table and the shared inline-table component, with the evidence for each done task."
trigger_phrases:
  - "dictionary inline fields tasks"
  - "phase 88 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 88: dictionary-inline-fields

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

- [x] T001 Gate at `b57d455b`: 2928 tests in 249 suites passed, gate exit 0
- [x] T002 Checker baseline: catalog entries 276, one known finding, playbook 276 and 0, convention 0
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Sort model and table rules

- [x] T003 `DictionarySortKey` and `DictionarySort` with key and direction in `dictionary-browser.swift`, CLI sort names unchanged
- [x] T004 `inline-table-layout.swift`: metrics, columns, layout with drop order, header click, sort words, focus order, edit model
- [x] T005 `TranscriberInlineTableTests` with 10 tests and `DictionaryTableTests` with 10 tests, both in `TEST_FILTERS`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shared views and design system

- [x] T006 `transcriber-inline-table.swift`: cell state, text cell, header, sort chip, meter, theme roles only
- [x] T007 `transcriberField` takes an optional resting text, additive
- [x] T008 Design system README, HTML Editable Table entry and mapping ledger row
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Dictionary page

- [x] T009 `dictionary-view.swift` rebuilt on the shared parts with the new word row, Match cell and popover, tags cell
- [x] T010 `dictionary-list-layout.swift` table columns, cell keys and outcomes, the edit row handoff removed
- [x] T011 Filters for replacement and band kept, action panel Sort page lists every column and both orders
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Renders and docs

- [x] T012 Renders 17 to 17g, 18, the context menu and two component galleries, full set redrawn at `0c96770d`, `check_set.py` passes on 194 pictures
- [x] T013 Catalog entries and 21 anchors, playbook scenarios, changelog `v0.1.1.0.md`, README line
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T014 Build prints its `ok` line, recorded in `scratch/build.log`
- [x] T015 Two gate runs pass with 2947 tests each, recorded in `scratch/gate1.log` and `scratch/gate2.log`
- [ ] T016 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T017 Manual and VoiceOver checks in the installed app, listed in `checklist.md`
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` except the operator's `[O]` rows
- [x] Unit tests for sorting, cell commit and revert and the keyboard pass in focused runs
- [x] Both gate runs pass at or above 2928 tests, 2947 each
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
- [x] CHK-103 [P1] Baseline gate and checker counts captured at `b57d455b`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the shared component, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `DictionaryTableTests` and `TranscriberInlineTableTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests, 2947 each
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, README and design system updated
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
| P0 Items | 7 | 7/7 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
