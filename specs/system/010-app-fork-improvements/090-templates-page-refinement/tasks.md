---
title: "Tasks: Phase 90: templates-page-refinement"
description: "The task list for the Templates page guided stack and the shared form parts, with the evidence for each done task."
trigger_phrases:
  - "templates page refinement tasks"
  - "phase 90 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 90: templates-page-refinement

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

- [x] T001 089 passed its gates: 2957 tests in 253 suites twice, per `~/transcriber-recovery/builds/q089-summary.md`. The clone starts from its head `51f7b1a2`
- [x] T002 Checker baseline at `51f7b1a2`: catalog entries 276 with one known finding, playbook 276 and 0, convention 0, README images PASS
- [x] T003 `decision.md` section 1.6 confirms the `###` heading fix is in scope
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Page rules

- [x] T004 `MeetingTemplatesPageLogic`: `listOrder`, `promptHeadings` at both levels with fences skipped, `promptHeadingOutline`, `modelPlaceholder(forHeading:)`, `sectionsWithoutModelPlaceholder`, `headingHelperNote`
- [x] T005 Copy helpers: `statusLine`, `defaultSwitchHelp`, `instructionsHelp`, `layoutHelp`, `outlineIntro`, the starters, Auto and starter notes and the layout rule
- [x] T006 `MeetingTemplatesGuidedStackTests` with 10 tests, in `TEST_FILTERS`
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Shared parts and design system

- [x] T007 `form-parts.swift`: `TranscriberFormSectionHeader`, `TranscriberCallout`, `TranscriberTagGroup`, `TranscriberInsertTag`, `TranscriberPopoverTitle`
- [x] T008 `TranscriberMenuButton` in `item-context-menu.swift`, and the `editorColumnMaxWidth` token
- [x] T009 Design system README Guided forms section, the HTML Guided Form entry and two mapping rows
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Templates page

- [x] T010 List: Custom first, the starters note, the Fallback tag on Auto, the Layout tag on custom rows
- [x] T011 Page against the sidebar with the page inset, editor capped at 760 points
- [x] T012 Editor: icon button with titled popover, status line, default switch card, Instructions, Output layout with chips, heading helper callout, Preview with the outline
- [x] T013 Starter detail: Starter and Fallback badges, Auto and starter callouts, Instructions and Output layout reading cards
- [x] T014 The native insert menu and the native Start from a starter menu removed, the latter rebuilt on `TranscriberMenuButton`
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Renders and docs

- [x] T015 Renders 57 to 57f updated, `57g-templates-instructions-only` and the `form-parts` gallery new, full set redrawn at the code commit, `check_set.py` passes
- [x] T016 Catalog entries and anchors, playbook scenarios, changelog `v0.1.1.0.md` and the skill reference
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:phase-6 -->
## Phase 6: Verification

- [x] T017 Build prints its `ok` line, recorded in `scratch/build.log`
- [x] T018 Two gate runs pass at or above 2928 tests, recorded in `scratch/gate1.log` and `scratch/gate2.log`
- [x] T019 `scripts/done-check.sh` fails only on the manual and VoiceOver rows
- [O] T020 Manual and VoiceOver checks in the installed app, listed in `scratch/manual.md`
<!-- /ANCHOR:phase-6 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` except the operator's `[O]` rows
- [x] Unit tests for the order, the keyboard order, the heading reader and the copy pass in focused runs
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
- [x] CHK-103 [P1] 089 gate results read and the checker baseline captured at `51f7b1a2`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed page code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `MeetingTemplatesGuidedStackTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The render fixture uses invented names
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, skill reference and design system updated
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
