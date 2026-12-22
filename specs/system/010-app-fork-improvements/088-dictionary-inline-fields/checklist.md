---
title: "Checklist: dictionary-inline-fields"
description: "The working checklist for the Dictionary editable table and the shared inline-table component: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "dictionary inline fields checklist"
  - "inline table checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: dictionary-inline-fields

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code landed locally in `0c96770d` and the screenshots in `fa39cdaf`, both on branch `q088` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Table

- [x] CHK-001 Every field of a word shows at rest. Met: `DictionaryTableRow` draws Heard as, Write as or "Same as heard", the Match meter, percent and band, up to three tags with a count, and the date. Proven by render `17-dictionary` and `DictionaryTableTests.addedLabels`.
- [x] CHK-002 Heard as and Write as save on Return or on leaving and revert on Escape. Met: `TranscriberInlineEdit` and `DictionaryView.commitCell` and `escapeCell`, proven by `TranscriberInlineTableTests.commitSavesChangedText`, `emptyCells`, `escapeRevertsThenLeaves` and `DictionaryTableTests.commitAndRevert`.
- [x] CHK-003 Headers sort and reverse, with missing values last. Met: `DictionarySort.clicked` and `TranscriberTableHeader`, proven by `DictionaryTableTests.everyColumnSorts`, `headerClicks` and `TranscriberInlineTableTests.headerClickSortsAndReverses`.
- [x] CHK-004 The sort chip and the action panel offer every column and both orders. Met: `TranscriberTableSortChip` and the action panel Sort page, proven by `TranscriberInlineTableTests.sortWords` and render `17c-dictionary-action-panel`.
- [x] CHK-005 The Match cell steps on Left and Right and opens its popover. Met: `DictionaryMatchCell` and `DictionaryTable.stepped`, proven by `DictionaryTableTests.thresholdSteps`.
- [x] CHK-006 The new word row stays on top and Command-N focuses it. Met: `DictionaryNewWordRow`, proven by `DictionaryTableTests.tabWalksTheTable` and render `17-dictionary`.
- [x] CHK-007 Rows, marks, the bulk bar and the context menu keep working. Met: `DictionaryListLogic.outcome`, proven by the updated layout tests in the `DictionaryBrowserTests` suite and renders `17d-dictionary-bulk` and `context-menu-dictionary`.
- [x] CHK-008 Tags then Added give way in a narrow window at every zoom. Met: `TranscriberInlineTableLayout.layout`, proven by `TranscriberInlineTableTests.narrowTableDropsInOrder`, `zoomScalesTheBreakpoints`, `DictionaryTableTests.narrowWindowKeepsTheEditableCells` and renders `17f-dictionary-200` and `17g-dictionary-min`.
- [x] CHK-009 The replacement and band filters stay and the CLI sort names keep their order. Met: the Show and Threshold filter sections in `dictionary-view.swift` and `DictionaryTableTests.legacySortsStay`.

## Design system

- [x] CHK-010 The shared component uses theme roles and `rem` only. Met: no raw color in either shared file and the role map unchanged, checked by done-check leg 4.
- [x] CHK-011 The design system documents the Editable Table with tokens, states and usage. Met: `README.md` Editable tables, `design-system.html` `#editable-table` and the `mapping.md` ledger row.

## Docs and renders

- [x] CHK-012 Catalog, playbook, changelog and README describe the table. Met: done-check leg 5.
- [x] CHK-013 Checkers keep their baselines. Met: catalog one known finding, playbook 276 and 0, convention 0, README images PASS.
- [x] CHK-014 Renders re-taken and `check_set.py` passes. Met: 194 pictures at `0c96770d`, `RESULT: PASS`.

## Build and gate

- [x] CHK-015 `bash scripts/fork.sh build` prints its `ok` line, in `scratch/build.log`. Met: `build exit=0` in 1108 seconds, head `fa39cdaf`.
- [x] CHK-016 Two gate runs pass with zero failures at or above 2928 tests, in `scratch/gate1.log` and `scratch/gate2.log`. Met: 2947 tests in 251 suites both times, `gate exit=0`.

## Operator

- [ ] CHK-017 Manual checks in the installed app: focus and hit testing, input methods and dictation, keyboard, zoom and narrow window. Listed in `scratch/manual.md`.
- [ ] CHK-018 VoiceOver on the table and the Match cell. Listed in `scratch/manual.md`.
