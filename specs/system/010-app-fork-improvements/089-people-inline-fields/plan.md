---
title: "Implementation Plan: Phase 89: people-inline-fields"
description: "How the People editable table is built on the shared inline-table component: a read-only facts query, pure table rules with tests, the row views, the page rewrite without the pane, the shared additions in code and the design system, renders, docs and the build and gate runs."
trigger_phrases:
  - "people inline fields plan"
  - "people table plan"
  - "phase 89 plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 89: people-inline-fields

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift, SwiftUI on macOS 14.2 and later, Swift Testing |
| **Files** | `speaker-identity-store.swift`, new `people-table-layout.swift` and `people-table.swift`, `people-view.swift`, `people-view-model.swift`, `people-list-layout.swift`, `person-voice-detail-view.swift`, the shared table and keyboard files, tests, renders, design system, catalog, playbook, changelog and README |
| **Storage** | No write and no schema change. One new read-only query for email and source |
| **Testing** | New `PeopleTableTests` and `PeopleFactsReadTests` in `scripts/fork.sh` `TEST_FILTERS`, updated People, routing, shared table and render suites, `ScreenshotReferenceRenderTests` fixture renders |
| **Workers** | None. The session wrote and reviewed everything itself |

### Overview

The table rules that are People's own live in one pure file: the columns and the order they give way in, the sort over the named voices with the unnamed ones pinned, the cell words, the fold limits and what each key does. The row views draw them on the shared cells. The page keeps its view model, dialogs, sheets and Command-K panel, drops the pane and the hero, and gains inline name editing, playback from any row and folded meetings. Where People needs a part the Dictionary did not, the part goes into the shared component so the next table reuses it.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 088 passed its gates, per `~/transcriber-recovery/builds/q088-summary.md`: 2947 tests in 251 suites twice
- [x] Option A of `decision.md` approved by the operator with the design system instruction
- [x] Defaults for the open questions named in the brief: Return edits, Space plays, same people, emails read-only, in-place naming only if the API allows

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
| Store read | `meetingPersonFacts()` in `transcriber-core` | First email and strongest source per person, read only |
| Table rules | `PeopleSortKey`, `PeopleSort`, `PeopleTable` | Pure and tested, no SwiftUI |
| Row views | `PeopleTableRow`, `PeopleVoiceCell`, `PeopleVoiceTableRow` | Shared cells, theme roles and `rem` only |
| Page | `PeopleView`, `PeopleViewModel` | Inline name edit, Space playback, folds, keys, bar |
| Shared component | `TranscriberTableGroupHeader`, `TranscriberTableDisclosure`, `TranscriberTableChildRow`, `TranscriberTableSortMemory`, side arrows on the key monitor | Added once for every table |
| Design system | `README.md`, `design-system.html`, `styles/mapping.md` | People parts of the Editable Table |
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Read 088's summary and component, clone and branch from its head.
2. Store read and table rules, with `PeopleTableTests` and `PeopleFactsReadTests`.
3. Shared additions and the design-system entry.
4. People page rewrite on the shared parts, the pane and the hero retired.
5. Focused test runs and People renders, then a full re-render at the code commit so the README check sees a current index.
6. Docs: catalog, anchors, playbook, changelog line, README and fork README.
7. Build, two gate runs, done-check and local commits. No push and no install.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Concern | Test |
|---------|------|
| Every column sorts both ways, empty email last, ties by name | `PeopleTableTests.everyColumnSorts`, `emailsAndTies` |
| Unnamed voices pinned | `PeopleTableTests.unnamedStayPinned` |
| Header click and reverse, sort kept | `PeopleTableTests.headerClicks`, `sortMemory`, `TranscriberInlineTableTests.pinnedGroupAndSortMemory` |
| Name commit and revert | `PeopleTableTests.commitAndRevert` |
| Keyboard | `PeopleTableTests.keys`, `bareKeys`, `tabWalksNames`, `TranscriberKeyRoutingTests.sideArrowsAreOptIn` |
| Narrow window and zoom | `PeopleTableTests.narrowWindowKeepsNameAndVoice` |
| Email and source read | `PeopleFactsReadTests.factsPerPerson` |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

This packet builds on the 088 commit `f207cbc5`. The Templates page builds on this branch next.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The work sits in local commits on branch `q089` in its own clone. Nothing is pushed or installed, so rollback is dropping the branch. No stored data changes shape. The only new stored value is the page's sort in the user defaults, which an older build ignores.
<!-- /ANCHOR:rollback -->
