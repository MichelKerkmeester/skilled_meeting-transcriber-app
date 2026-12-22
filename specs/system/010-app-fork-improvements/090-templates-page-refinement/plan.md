---
title: "Implementation Plan: Phase 90: templates-page-refinement"
description: "How the Templates page becomes the guided stack of Option A: pure order, heading and copy helpers with tests, the list and editor rewritten on new shared form parts, the native insert and starter menus replaced, renders, docs and the build and gate runs."
trigger_phrases:
  - "templates page refinement plan"
  - "templates guided stack plan"
  - "phase 90 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 90: templates-page-refinement

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS 14.2 and later, Swift Testing |
| **Files** | `meeting-templates-view.swift`, new `form-parts.swift`, `item-context-menu.swift`, `theme.swift`, tests, renders, design system, catalog, playbook, changelog and skill reference |
| **Storage** | No write and no schema change. The stored `prompt` and `skeleton` keep their names |
| **Testing** | New `MeetingTemplatesGuidedStackTests` in `scripts/fork.sh` `TEST_FILTERS`, the existing Templates suites, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The rules that decide what the page says live in `MeetingTemplatesPageLogic` as pure functions: the list order, the heading reader at both levels, the section outline, the count of sections a layout would leave without content, the helper note, the status line, the default switch line and the help lines. The view draws them on new shared form parts. The two native menus on the page go: the placeholder menu becomes chips and Start from a starter opens the Menu panel through a new `TranscriberMenuButton`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 089 passed its gates, per `~/transcriber-recovery/builds/q089-summary.md`: 2957 tests in 253 suites twice
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults named in the brief: renames on this page only, Fallback in the list, no custom placeholder editor
- [x] `decision.md` section 1.6 confirms the `###` heading fix is in scope

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suite running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

| Layer | Owner | Change |
|-------|-------|--------|
| Page rules | `MeetingTemplatesPageLogic` | `listOrder`, `promptHeadings`, `promptHeadingOutline`, `modelPlaceholder(forHeading:)`, `sectionsWithoutModelPlaceholder`, `headingHelperNote`, `statusLine`, `defaultSwitchHelp`, help lines and notes. Pure and tested |
| Page | `TemplatesPage` | Custom first, starters note, Fallback tag, sidebar alignment, guided editor, chips, callouts, outline preview, icon popover |
| Shared form parts | `TranscriberFormSectionHeader`, `TranscriberCallout`, `TranscriberTagGroup`, `TranscriberInsertTag`, `TranscriberPopoverTitle` | Added once for every guided form |
| Shared menu trigger | `TranscriberMenuButton` | The Menu panel from a primary click, in place of a native `Menu` |
| Token | `editorColumnMaxWidth` | 760 points through `rem` |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | The Guided Form entry |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read 089's summary, clone and branch from its head, copy the packet.
2. Page rules and the guided stack suite.
3. Shared form parts, the menu button and the token, then the design-system entry.
4. Page rewrite: list, alignment, editor, starter detail.
5. Focused test runs, then a full re-render at the code commit.
6. Docs: catalog and anchors, playbook, changelog line, skill reference.
7. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Custom first, keyboard in screen order | `MeetingTemplatesGuidedStackTests.customFirstOrder`, `keyboardFollowsScreenOrder` |
| Selection after delete with the new order | `MeetingTemplatesGuidedStackTests.reconciliationWithCustomFirst` |
| `##` and `###` headings, fences skipped | `MeetingTemplatesGuidedStackTests.headingsAtBothLevels`, `layoutFromBothLevels` |
| Section count and helper wording | `MeetingTemplatesGuidedStackTests.sectionsWithoutPlaceholder`, `helperNoteWords` |
| Status line, default switch and help lines | `MeetingTemplatesGuidedStackTests.statusAndDefaultCopy`, `helpFollowsLayout` |
| Chip groups and the end-of-text fallback | `MeetingTemplatesGuidedStackTests.chipGroups` |
| Save, Cancel and dirty state stay as before | `MeetingTemplatesPageTests` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

This packet builds on the 089 commit `51f7b1a2`.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q090` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. No stored data changes shape.
<!-- /ANCHOR:rollback -->
