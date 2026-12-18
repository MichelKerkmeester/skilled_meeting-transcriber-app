---
title: "Acceptance Criteria: Merged meetings browser"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "merged meetings browser acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Merged meetings browser

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/112-merged-meetings-browser` |
| **Scope** | Merged browser, width-driven default view, migration, one-row header, sidebar without folders, people parts, design system, docs, renders, build, gates and done-check |
| **Evidence** | `scripts/done-check.sh`, `scratch/` logs, the tests named below |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R1 | Given the Meetings page, When it opens, Then no grouping switch, key or hint exists and column 1 lists All meetings, Unfiled and the top-level folders | `mergedColumns`, done-check leg 4 | Met | - |
| AC-002 | R2 | Given All meetings, Unfiled or a folder, When it opens, Then rows group by day with a folder chip, or subfolders then week and month groups, and meetings are rows in every view | `weeklySections`, renders `01u`, `01v` | Met | - |
| AC-003 | R3 | Given a place with no picked view, When the width or zoom changes, Then Columns shows when two 220 point columns fit and List otherwise, and a pick or Use as defaults wins | `responsiveView`, render `01w` | Met | - |
| AC-004 | R4 | Given a stored store from an earlier build, When it migrates, Then views are dropped once and sorts and icon sizes stay, and the grouping preference is gone | `migrationKeepsSortAndSize`, done-check leg 4 | Met | - |
| AC-005 | R5 | Given the browser, When it draws, Then one 40 point header holds back, forward, the full path with Menu panel parts, the meta figure, the slider in icon view and the view switch, and a path too long for the row folds its middle so the place and the selection read whole | renders `01h`, `01q`, `01u`, `01w`, `MergedMeetingsBrowserTests.pathTrailsFoldTheMiddleFirst` | Met | - |
| AC-006 | R6 | Given the sidebar, When Meetings is listed, Then no folder rows sit under it | `sidebarLeavesTheFolderTreeToTheBrowser` | Met | - |
| AC-007 | R7 | Given a meeting with people, When the person hovers, clicks or presses the key, Then the avatar stack and chips, the person card, People and its three actions work | `avatarOverflow`, `personFilterByIdentity`, `personKey`, render `01x` | Met | - |
| AC-008 | R8 | Given the diff, When it is scanned, Then no native dropdown, menu, picker or context menu is added and no raw colour is used | done-check leg 5 | Met | - |
| AC-009 | R9 | Given the final tree, When the design system, docs, renders, build and two gates run, Then each passes at its baseline and both gates pass at or above 2928 tests | done-check legs 2, 3, 6, 7 and 8 | Met | - |
| AC-010 | R5, R7 | Given the installed app, When the operator runs the manual and VoiceOver rows | `scratch/manual.md` rows | Deferred to the operator | Needs the installed app when nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-009 are met with the evidence named. AC-010 is the operator's after an install, when nothing is recording.
<!-- /ANCHOR:closure -->
