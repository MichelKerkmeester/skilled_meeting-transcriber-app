---
title: "Implementation Plan: Phase 88: dictionary-inline-fields"
description: "How the Dictionary editable table and the shared inline-table component are built: sort model in transcriber-core, pure table rules with tests, shared views and design-system entry, the Dictionary page rewrite, renders, docs and the build and gate runs."
trigger_phrases:
  - "dictionary inline fields plan"
  - "inline table plan"
  - "phase 88 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 88: dictionary-inline-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS 14.2 and later, Swift Testing |
| **Files** | `transcriber-core/dictionary-browser.swift`, new `inline-table-layout.swift` and `transcriber-inline-table.swift`, `dictionary-list-layout.swift`, `dictionary-view.swift`, `control-styles.swift`, tests, renders, design system, catalog, playbook, changelog and README |
| **Storage** | None. Cells save through the existing `updateCustomWord` path |
| **Testing** | New `DictionaryTableTests` and `TranscriberInlineTableTests` in `scripts/fork.sh` `TEST_FILTERS`, updated Dictionary browser and layout suites, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The sort becomes a key and a direction so every column can sort, while the four sort names the command line knows keep their order and meaning. The table rules that do not depend on the Dictionary live in one pure file: column widths and drop order, header clicks, sort words, tab order and the commit and revert model of a cell edit. A second file holds the views that draw them with theme roles only: the text cell, the header, the sort chip and the meter. The Dictionary page then becomes the first user of both, so People and Templates can follow on the same parts.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Baseline captured at `b57d455b`: 2928 tests in 249 suites, catalog one known finding, playbook and convention clean
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults for the open questions named in the brief: keep the filters, add no Suggestions marker

### Definition of Done
- [ ] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [ ] Two gate runs pass with zero failures at or above 2928 tests, both new suites running
- [ ] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [ ] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

| Layer | Owner | Change |
|-------|-------|--------|
| Sort model | `DictionarySortKey`, `DictionarySort` in `transcriber-core` | Key and direction, header click, words, missing values last |
| Table rules | `TranscriberInlineTableLayout`, `TranscriberInlineTableFocus`, `TranscriberInlineEdit` | Pure and tested, no SwiftUI |
| Table views | `TranscriberInlineTextCell`, `TranscriberTableHeader`, `TranscriberTableSortChip`, `TranscriberInlineMeter`, `transcriberInlineCell` | Theme roles and `rem` only |
| Page | `DictionaryView` with `DictionaryTableRow`, `DictionaryMatchCell`, `DictionaryTagsCell` | Focus moves commit, Escape reverts, filters stay |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | Editable Table entry with tokens, states and usage |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Baseline: gate, checkers and screenshot counts at `b57d455b`.
2. Sort model and table rules, with `TranscriberInlineTableTests` and `DictionaryTableTests`.
3. Shared views and the design-system entry.
4. Dictionary page rewrite on the shared parts.
5. Fixture renders of the changed screens and a full re-render so the README check sees a current index.
6. Docs: catalog, anchors, playbook, changelog line and README.
7. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Every column sorts, missing values last | `DictionaryTableTests.everyColumnSorts` |
| Old sorts unchanged | `DictionaryTableTests.legacySortsStay` |
| Header click and reverse | `TranscriberInlineTableTests.headerClickSortsAndReverses`, `DictionaryTableTests.headerClicks` |
| Commit and revert | `TranscriberInlineTableTests.commitSavesChangedText`, `emptyCells`, `escapeRevertsThenLeaves`, `DictionaryTableTests.commitAndRevert` |
| Keyboard | `TranscriberInlineTableTests.tabOrder`, `DictionaryTableTests.tabWalksTheTable`, `cellKeys`, `thresholdSteps` |
| Narrow window and zoom | `TranscriberInlineTableTests.narrowTableDropsInOrder`, `zoomScalesTheBreakpoints`, `DictionaryTableTests.narrowWindowKeepsTheEditableCells` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

The People and Templates pages build on the shared component from this commit next. Nothing here depends on another open packet.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q088` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. No stored data changes shape, so an install of an older build reads the same dictionary.
<!-- /ANCHOR:rollback -->
