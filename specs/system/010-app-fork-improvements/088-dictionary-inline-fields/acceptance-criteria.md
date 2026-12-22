---
title: "Acceptance Criteria: the Dictionary editable table"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "dictionary inline fields acceptance criteria"
  - "inline table acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Dictionary editable table

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `088-dictionary-inline-fields`
**Level:** 2
**Status:** Built locally on branch `q088` as `0c96770d` and `fa39cdaf`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Dictionary, When it opens, Then every field of each word shows at rest | Render `17-dictionary`, `DictionaryTableTests.addedLabels` | Met | - |
| AC-002 | REQ-002 | Given a Heard as or Write as cell, When it is edited, Then Return or leaving saves, Escape reverts then leaves, empty Heard as is refused and empty Write as clears | `TranscriberInlineTableTests` commit, empty and escape tests, `DictionaryTableTests.commitAndRevert` | Met | - |
| AC-003 | REQ-003 | Given a column header, When it is clicked, Then the table sorts in the column's first direction and a second click reverses, missing values last | `DictionaryTableTests.everyColumnSorts`, `headerClicks` | Met | - |
| AC-004 | REQ-004 | Given the sort chip or the action panel, When opened, Then every column and both orders are offered | `TranscriberInlineTableTests.sortWords`, render `17c-dictionary-action-panel` | Met | - |
| AC-005 | REQ-005 | Given a focused Match cell, When Left or Right is pressed, Then the threshold steps one point inside its range | `DictionaryTableTests.thresholdSteps` | Met | - |
| AC-006 | REQ-006 | Given the page, When Command-N is pressed, Then the new word row above the first word takes the caret | `DictionaryTableTests.tabWalksTheTable`, render `17-dictionary` | Met | - |
| AC-007 | REQ-007 | Given no focused cell, When the arrows, Return, Command-K or marks are used, Then rows move and the bulk bar and context menu still work | `DictionaryTableTests.cellKeys`, layout tests, renders `17d-dictionary-bulk` and `context-menu-dictionary` | Met | - |
| AC-008 | REQ-008 | Given a narrow window or 200 percent zoom, When the page draws, Then Tags then Added give way and the editable cells stay | `DictionaryTableTests.narrowWindowKeepsTheEditableCells`, renders `17f-dictionary-200` and `17g-dictionary-min` | Met | - |
| AC-009 | REQ-009 | Given the shared component, When read, Then it uses theme roles and `rem` only and the design system documents it | done-check legs 1 and 4 | Met | - |
| AC-010 | REQ-010 | Given the filters and the CLI, When used, Then the replacement and band filters and the four CLI sort names are unchanged | `DictionaryTableTests.legacySortsStay`, `Section("Show")` and `Section("Threshold")` in `dictionary-view.swift` | Met | - |
| AC-011 | REQ-011 | Given the final tree, When built and gated twice, Then the build prints `ok` and both gates pass at or above 2928 tests with both new suites | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, done-check legs 7 and 8 | Met | - |
| AC-012 | REQ-012 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 5, 6 and 9 | Met | - |
| AC-013 | REQ-002 | Given the installed app, When focus, input methods, dictation, keyboard, zoom and the narrow window are checked by hand, Then each behaves as the playbook says | `scratch/manual.md` manual rows | Deferred to the operator | The brief forbids installing or driving the app because the operator may be recording |
| AC-014 | REQ-001 | Given VoiceOver, When a row, a header and the Match cell are read, Then each reads its values and sort and the Match cell adjusts | `scratch/manual.md` VoiceOver row | Deferred to the operator | Same reason as AC-013 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes, with AC-013 and AC-014 deferred to the operator

Every built criterion is met with a cited test, render or log. The manual and VoiceOver checks wait for an install, which the brief forbids while the operator may be recording.
<!-- /ANCHOR:closure -->
