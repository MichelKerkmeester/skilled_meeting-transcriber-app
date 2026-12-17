---
title: "Acceptance Criteria: the Templates page guided stack"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "templates page refinement acceptance criteria"
  - "templates guided stack acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Templates page guided stack

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `090-templates-page-refinement`
**Level:** 2
**Status:** Built locally on branch `q090`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Templates page, When it opens, Then Custom lists above Starters with the starters note and Up and Down follow that order | `MeetingTemplatesGuidedStackTests.customFirstOrder`, `keyboardFollowsScreenOrder`, renders `57` and `57d` | Met | - |
| AC-002 | REQ-002 | Given a wide window, When the page draws, Then it sits against the sidebar and the editor stops at 760 points | done-check leg 2, render `57` | Met | - |
| AC-003 | REQ-003 | Given a custom template, When it opens, Then the editor reads icon and name, status line, default switch, Instructions, Output layout and Preview with one help line each | `statusAndDefaultCopy`, `helpFollowsLayout`, renders `57` and `57g` | Met | - |
| AC-004 | REQ-004 | Given the Output layout, When read, Then the layout rule is stated once and matches the summary call | `helpFollowsLayout`, `MeetingTemplatesPageLogic.layoutRule` | Met | - |
| AC-005 | REQ-005 | Given the layout editor, When a chip is clicked, Then its placeholder goes to the caret, or on its own line at the end without the caret | `chipGroups`, done-check leg 2, `scratch/manual.md` caret row | Met for the code, the caret itself deferred | The caret position can only be seen in the installed app |
| AC-006 | REQ-006 | Given instructions with `##` and `###` headings, When the helper runs, Then every heading becomes a section at its level, fences are skipped and the callout states the count | `headingsAtBothLevels`, `layoutFromBothLevels`, `sectionsWithoutPlaceholder`, `helperNoteWords`, render `57g` | Met | - |
| AC-007 | REQ-007 | Given an instruction-only template, When previewed, Then the preview lists the sections it asks for | render `57g`, `helpFollowsLayout` | Met | - |
| AC-008 | REQ-008 | Given Auto and the starters, When selected, Then Auto shows Fallback in the list and detail with its sentence and every starter says it is read-only | renders `57d` and `57f`, done-check leg 2 | Met | - |
| AC-009 | REQ-009 | Given the editor, When the icon is clicked, Then the grid opens in a titled popover | done-check leg 2, `scratch/manual.md` menu and popover row | Met for the code, the popover itself deferred | Popovers are not drawn by the render host |
| AC-010 | REQ-010 | Given the page, When searched for native dropdowns, Then none remains and Start from a starter uses the Menu panel | done-check leg 2 | Met | - |
| AC-011 | REQ-011 | Given the shared parts, When read, Then they use theme roles and `rem` only and the design system documents them with their reference | done-check legs 1 and 4, `form-parts` gallery | Met | - |
| AC-012 | REQ-012 | Given the final tree, When built and gated twice, Then the build prints `ok` and both gates pass at or above 2928 tests with the new suite | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check legs 7 and 8 | Met | - |
| AC-013 | REQ-013 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 5, 6 and 9 | Met | - |
| AC-014 | REQ-005 | Given the installed app, When caret insertion, the menu, the popover, focus, undo and the narrow window are checked by hand, Then each behaves as the playbook says | `scratch/manual.md` manual rows | Deferred to the operator | The brief forbids installing or driving the app because the operator may be recording |
| AC-015 | REQ-003 | Given VoiceOver, When the headings, chips, callouts, status line and buttons are read, Then each reads what it is and does | `scratch/manual.md` VoiceOver row | Deferred to the operator | Same reason as AC-014 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes for the agent rows. AC-001 to AC-013 are Met, with the on-screen part of AC-005 and AC-009 checked by the operator. AC-014 and AC-015 are deferred to the operator, who runs them in the installed app.
<!-- /ANCHOR:closure -->
