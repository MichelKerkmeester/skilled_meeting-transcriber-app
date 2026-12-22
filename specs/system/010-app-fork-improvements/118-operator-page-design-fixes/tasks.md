---
title: "Tasks: Operator page design fixes"
description: "The task list for the header action bar, People fixes, manual email and Templates balance, one line per step, each done line naming its evidence."
trigger_phrases:
  - "operator page design fixes tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Operator page design fixes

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
## Phase 1: Header action bar

- [x] T001 `TranscriberActionBarPlacement` with header, header with rule and footer, the title in `calloutSemibold`. Evidence: `action-bar.swift`, `ActionBarHeaderTests`
- [x] T002 The dashboard draws the list screens' bar as a top inset of the detail column. Evidence: `dashboard-root-view.swift` `headerBar`, `ActionBarHeaderTests`
- [x] T003 Dictionary, Templates, Models, Shortcuts and Insights lead with their bar, and global search, the meeting page and the chat history column keep `footer`. Evidence: `ActionBarHeaderTests`
- [x] T004 The Actions panel drops from the header bar through `panelAlignment` and `transcriberActionPanelInset`. Evidence: `action-panel.swift`, `ActionBarHeaderTests`
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: People

- [x] T005 Meetings right-aligned through `alignsTrailing`, the count and voice columns measured from fixed samples, the table width leaves the scroller. Evidence: `PeopleTableTests.countColumnsKeepFixedWidths`, `tableWidthLeavesTheScroller`
- [x] T006 Folded meetings under an indent guide with dates in the Last met column and type, and a Show N more button. Evidence: `TranscriberTableChildRow.Style`, `PeopleTableTests.showMoreFoldsOutMore`
- [x] T007 Last met from every meeting route, a real defect. Evidence: `lastMeetingStartByPerson`, `PeopleFactsReadTests.lastMeetingStartReadsEveryRoute`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Manual email

- [x] T008 `MeetingPersonEmail` and `setManualEmail` store, replace and clear the hand-set address, and the calendar name update skips it. Evidence: `PeopleFactsReadTests.manualEmailSurvivesCalendarSync`, `malformedManualEmailIsRefused`
- [x] T009 The inline email cell, Edit email in the panel, the inline error and the Manual badge. Evidence: `PeopleTableTests.emailCommitRules`, `manualEmailSource`, render `12g-people-1440`
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Templates, docs and renders

- [x] T010 Templates list share, centred editor and token padding. Evidence: `MeetingTemplatesPageTests.listColumnShareOfThePage`, render `57j-templates-1440`
- [x] T011 Design system README, component pages, `components.json`, HTML catalogue and `DESIGN.md` updated. Evidence: `DesignSystemManifestTests`
- [x] T012 Catalog, playbook and pending changelog updated, anchors re-pointed. Evidence: catalog and playbook checkers at `violations=0`
- [x] T013 Full render re-taken from fixtures, two new shots added to the indexes and contact sheet, `check_set.py` passes. Evidence: lane logs `render-4.log`, `render-6.log`, `check-set.log`
- [x] T014 Build and two gates. Evidence: lane logs `build-4.log`, `gate-2.log`, `gate-3.log`
- [O] T015 Walk the People and Templates playbook scenarios in the installed app
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every `[x]` line names its evidence.
- T015 is the operator's.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Decisions**: `decision-record.md`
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
- [x] CHK-102 [P0] Approach defined in `plan.md`
- [x] CHK-103 [P1] Operator screenshots read and never copied into the repo
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] `convention_check.py app` reports `violations=0`
- [x] CHK-111 [P0] `raw-literal-scan.py` prints `raw=0`
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new native dropdown, menu, picker or context menu
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `ActionBarHeaderTests` passes and is in `TEST_FILTERS`
- [x] CHK-121 [P0] People, Templates and design-system manifest suites pass
- [x] CHK-122 [P0] Two gate runs pass with zero failures at or above 3772 tests
- [x] CHK-123 [P1] `check_set.py` passes on the re-taken screenshot set
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-130 [P0] Catalog anchors and playbook scenarios at `violations=0`
- [x] CHK-131 [P0] README image check passes
- [x] CHK-132 [P1] No real names, titles or addresses in tracked files
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-140 [P0] No secret, key or config value added or printed
- [x] CHK-141 [P0] A typed email is validated before it is stored, and a malformed one is refused by the store as well as the cell
- [x] CHK-142 [P1] Renders use fixtures and a synthetic home outside the real home folder
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Lane logs and tools live outside the repository
- [x] CHK-151 [P1] The render output folder is removed after the copy into `app/assets/screenshots`
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 12 | 12/12 |
| P1 Items | 7 | 7/7 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-20
<!-- /ANCHOR:summary -->
