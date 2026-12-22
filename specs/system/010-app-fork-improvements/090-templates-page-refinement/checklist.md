---
title: "Checklist: templates-page-refinement"
description: "The working checklist for the Templates page guided stack: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "templates page refinement checklist"
  - "templates guided stack checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: templates-page-refinement

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots landed locally on branch `q090` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Page

- [x] CHK-001 Custom lists above Starters with the starters note, and Up and Down follow it. Met: `listColumn()` and `orderedIDs` through `MeetingTemplatesPageLogic.listOrder`, proven by `MeetingTemplatesGuidedStackTests.customFirstOrder` and `keyboardFollowsScreenOrder` and renders `57` and `57d`.
- [x] CHK-002 The page sits against the sidebar and the editor caps at 760 points. Met: the wide-page frame is gone and the editor and starter detail take `editorColumnMaxWidth`, checked by done-check leg 2.
- [x] CHK-003 The editor reads icon and name, status line, default switch, Instructions, Output layout and Preview with one help line each. Met: `editorPane()`, proven by `statusAndDefaultCopy` and `helpFollowsLayout` and renders `57` and `57g`.
- [x] CHK-004 Chips insert at the caret, and the legend table and native insert menu are gone. Met: two `TranscriberTagGroup` rows feed `insertPlaceholder`, checked by done-check leg 2 and `chipGroups`.
- [x] CHK-005 The heading helper reads `##` and `###`, keeps levels, skips fences and states the count. Met: `promptHeadings`, `skeletonFromPromptHeadings` and `headingHelperNote`, proven by `headingsAtBothLevels`, `layoutFromBothLevels`, `sectionsWithoutPlaceholder`, `helperNoteWords` and render `57g`.
- [x] CHK-006 An instruction-only template previews its sections. Met: `previewPanel` with `promptHeadingOutline`, render `57g`.
- [x] CHK-007 Auto carries Fallback in the list and detail with its sentence, and every starter says it is read-only. Met: `starterRow` and `starterDetail`, renders `57d` and `57f`.
- [x] CHK-008 The icon is a button with a titled popover. Met: `iconButton(current:)` with `TranscriberPopoverTitle`.
- [x] CHK-009 No new native dropdown. Met: Start from a starter is a `TranscriberMenuButton` and the page has no `Menu {`, checked by done-check leg 2.

## Design system

- [x] CHK-010 The new parts use theme roles and `rem` only. Met: no raw color in the new or changed page files and the role map unchanged, checked by done-check leg 4.
- [x] CHK-011 The design system documents the parts and names the reference. Met: `README.md` Guided forms, the HTML Guided Form entry and two `mapping.md` rows, citing Untitled UI and React Aria.

## Docs and renders

- [x] CHK-012 Catalog, playbook, changelog and skill reference describe the page. Met: done-check leg 5.
- [x] CHK-013 Checkers keep their baselines. Met: catalog one known finding, playbook 276 and 0, convention 0, README images PASS.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: full set at the code commit, `RESULT: PASS`.

## Build and gate

- [x] CHK-015 `bash scripts/fork.sh build` prints its `ok` line, in `scratch/build.log`.
- [x] CHK-016 Two gate runs pass with zero failures at or above 2928 tests, in `scratch/gate1.log` and `scratch/gate2.log`.

## Operator

- [ ] CHK-017 Manual checks in the installed app: caret insertion, the menu and the popover, focus and undo, the narrow window. Listed in `scratch/manual.md`.
- [ ] CHK-018 VoiceOver on the headings, chips, callouts, status line and the two buttons. Listed in `scratch/manual.md`.
