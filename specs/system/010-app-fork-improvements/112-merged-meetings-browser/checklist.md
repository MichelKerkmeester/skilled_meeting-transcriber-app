---
title: "Checklist: merged meetings browser"
description: "The working checklist for the merged meetings browser: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "merged meetings browser checklist"
  - "person card checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: merged meetings browser

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and screenshots land locally on branch `q112`, then `o112`, with the Spec trailer, never pushed and never installed.

## Browser and header

- [x] CHK-001 No `MeetingsGrouping`, Date and Folder switch, Group by hint or grouping key remains in the app sources. Met: done-check leg 4.
- [x] CHK-002 Column 1 lists All meetings, Unfiled and the top-level folders, and a nested folder adds one column per level. Met: `MergedMeetingsBrowserTests.mergedColumns`.
- [x] CHK-003 All meetings and Unfiled show day groups with a folder chip, and a folder shows subfolders, then This week, Last week, Earlier in the month and months. Met: `MergedMeetingsBrowserTests.weeklySections`.
- [x] CHK-004 With no picked view the browser shows Columns when two 220 point columns fit at the zoom and List otherwise, re-resolved on every layout. Met: `MergedMeetingsBrowserTests.responsiveView`.
- [x] CHK-005 The migration drops stored views once and keeps sorts and icon sizes. Met: `MergedMeetingsBrowserTests.migrationKeepsSortAndSize`.
- [x] CHK-006 One 40 point header row holds back, forward, the full path, the meta figure, the slider in icon view and the view switch, and only the action hint footer sits at the foot. A path too long for the row folds its middle. Met: renders `01h`, `01l`, `01u`, `01w` and `MergedMeetingsBrowserTests.pathTrailsFoldTheMiddleFirst`.
- [x] CHK-007 The sidebar's Meetings row lists no folders. Met: `UpdateFailureGuidanceTests.sidebarLeavesTheFolderTreeToTheBrowser`.

## People

- [x] CHK-008 Rows show at most three avatars and a +N chip. Met: `MergedMeetingsBrowserTests.avatarOverflow`.
- [x] CHK-009 Meetings with a person filters by the person id and shows a removable chip. Met: `MergedMeetingsBrowserTests.personFilterByIdentity`.
- [x] CHK-010 Control-Command-P opens the card for the focused row's first person and the shortcuts table lists it. Met: `MergedMeetingsBrowserTests.personKey`, `shortcuts-table-layout.swift`.
- [x] CHK-011 The person card opens in the Menu panel with avatar, name, meeting count, last meeting, shared folders and its three actions. Met: render `01x-browser-person`.

## Code, docs and verification

- [x] CHK-012 No new native dropdown, menu, picker or context menu is added. Met: done-check leg 5.
- [x] CHK-013 Comments keep the durable why and name no packet or task id. Met: done-check leg 5.
- [x] CHK-014 Four design-system components registered with README entries naming Untitled UI, shadcn/ui, Radix and React Aria, and HTML specimens. Met: `DesignSystemManifestTests`, done-check leg 6.
- [x] CHK-015 Catalog, playbook, changelog, ARCHITECTURE and READMEs aligned, checkers at baseline. Met: done-check leg 7.
- [x] CHK-016 No colleague name, private meeting title, email address or third-party image is tracked in the packet. Met: done-check leg 7.
- [x] CHK-017 Renders re-taken and `check_set.py` passes with plain `python3`. Met: done-check leg 8.
- [x] CHK-018 Build `ok`, two gates at or above 2928 tests with zero failures. Met: done-check legs 2 and 3.
- [ ] CHK-019 Manual and VoiceOver rows in `scratch/manual.md`. Open: the operator's, after an install when nothing is recording.
