---
title: "Acceptance Criteria: Operator page design fixes"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "operator page design fixes acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Operator page design fixes

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/118-operator-page-design-fixes` |
| **Scope** | Header action bar, People alignment and Last met, manual email, Templates balance, design system, docs, renders, build and two gates |
| **Evidence** | The tests named below, the lane logs named in `implementation-summary.md`, the re-taken renders |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R1 | Given a list page, When it draws, Then the action bar is its first row on the page surface with no second stacked bar, and the title uses `calloutSemibold` | `ActionBarHeaderTests`, renders `01-meetings-list`, `12-people`, `17-dictionary`, `57j-templates-1440` | Met | - |
| AC-002 | R2 | Given a header bar, When Command-K opens the panel, Then it drops from the top-trailing corner and the bar keeps its key hints | `ActionBarHeaderTests` panel alignment, render `01b-meetings-action-panel` | Met | - |
| AC-003 | R3 | Given the People table, When it draws, Then Meetings is right-aligned in a fixed column, the voice column is fixed, the plate stays inside the list, and folded dates start in the Last met column in its type | `PeopleTableTests.countColumnsKeepFixedWidths`, `tableWidthLeavesTheScroller`, the folded date leading test, render `12g-people-1440` | Met | - |
| AC-004 | R4 | Given a person with more meetings than fit, When the fold opens, Then an indent guide groups the rows and Show N more folds out the next twenty | `PeopleTableTests.showMoreFoldsOutMore`, render `12g-people-1440` | Met | - |
| AC-005 | R5 | Given a person linked to meetings by participant, assignment and voice, When Last met is read, Then it is the newest of them | `PeopleFactsReadTests.lastMeetingStartReadsEveryRoute`, `PeopleTableTests.lastMetFollowsTheNewestMeeting` | Met | - |
| AC-006 | R6 | Given a typed email, When it is saved, the store reopened, the calendar reconciled and the field cleared, Then it persists with the Manual badge, is not overwritten and clears, and a malformed address is refused with an inline error | `PeopleFactsReadTests.manualEmailSurvivesCalendarSync`, `malformedManualEmailIsRefused`, `PeopleTableTests.emailCommitRules`, `manualEmailSource` | Met | - |
| AC-007 | R7 | Given Templates at 1440 by 900 and narrow, When it draws, Then the list takes its clamped share and the editor sits capped and centred | `MeetingTemplatesPageTests.listColumnShareOfThePage`, renders `57j-templates-1440`, `57e-templates-narrow` | Met | - |
| AC-008 | R8 | Given the final tree, When the docs checks run, Then raw literals, conventions, catalog anchors, playbook scenarios, README images and the screenshot set all pass | `raw=0`, `violations=0` three times, README image check PASS, `check_set.py` exit 0 | Met | - |
| AC-009 | R9 | Given the final tree, When the build and two gates run, Then both gates pass with zero failures at or above 3772 tests | lane logs `build-4.log`, `gate-2.log` and `gate-3.log`, 3787 tests each | Met | - |
| AC-010 | R1, R6 | Given the installed app, When the operator walks the People and Templates playbook scenarios | `manual-testing-playbook/meetings-library/people-page.md`, `summaries-and-templates/templates-manager.md` | Deferred to the operator | The lane never drives or installs the app |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-009 are met with the evidence named. AC-010 is the operator's after an install.
<!-- /ANCHOR:closure -->
