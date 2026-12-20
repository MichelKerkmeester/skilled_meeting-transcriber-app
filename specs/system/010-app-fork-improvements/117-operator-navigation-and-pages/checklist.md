---
title: "Checklist: operator navigation and pages"
description: "The working checklist for the operator navigation and pages packet: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "operator navigation and pages checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: operator navigation and pages

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read.

## Sidebar folder tree and Insights

- [x] CHK-001 The sidebar lists the nested, collapsible folder tree under the Meetings row with folder click through `openFolderBrowser`, selected highlight, folder rename and delete menus, meeting drops and folder reorder. Met: `SidebarHitAreaTests.sidebarRestoresFolderTree` and render `sidebar` show the nested folder tree, click through `openFolderBrowser`, selected highlight, folder menu and drops.
- [x] CHK-002 The browser column 1 keeps its folders and 112 records the dated note that R6 was reversed by 117. Met: `folder-browser.md` updated, column 1 keeps folders, 112 spec carries the dated note.
- [x] CHK-003 Insights is a Capture sidebar destination with its label, icon, numbered shortcut and saved-order migration, and the stat strip routes stay. Met: `SidebarSectionTests.insightsIsCaptureDestination` and `oldSavedOrderGainsInsights`.

## Navigation, Settings and chat drag

- [x] CHK-004 Mouse buttons 3 and 4 and the swipe gesture route through one app-level monitor to folder browser back and forward, meeting document back and Settings section back and forward, ignoring text fields, sheets and menus. Met: `PageHistoryRoutingTests` covers buttons, swipe, pages, blockers and the single monitor.
- [x] CHK-005 Settings is a regular main window page with in-page section navigation, section history, Command-comma and deep links landing on the right section, with the separate window path removed. Met: `SettingsWindowRoutingTests`, `SettingsSectionListTests` and render `23g-settings-page`.
- [x] CHK-006 The floating chat window drags from any non-interactive point and keeps its remembered frame. Met: `ChatWindowControllerTests.windowDragsFromAnywhere` and the chat window render set.

## Dropdown anchoring

- [x] CHK-007 Anchor frames measure live from the anchor view after scroll, resize and move. Met: `MenuPanelV2Tests.liveAnchorFrame`.
- [x] CHK-008 Placement scales gap, margin, status gap, pop-up row offset and title inset with zoom and chooses the anchor screen across the menu, custom and date panel hosts. Met: `MenuPanelV2Tests.zoomedPlacement` and `anchorScreenSelection`.

## Code, docs and verification

- [x] CHK-009 No raw literals, no new native dropdown and no comment with packet or task ids. Met: raw literal scan raw=0, convention checker violations=0, no native dropdown added.
- [x] CHK-010 Catalog, playbook, changelog, design-system and architecture docs aligned at zero violations. Met: catalog anchors violations=0, playbook violations=0, changelog updated.
- [x] CHK-011 Affected renders re-taken under the render pool from fixtures and `check_set.py` passes. Met: render wrote 330 pictures, `check_set.py` RESULT: PASS.
- [x] CHK-012 Build ok, two gates at or above 3772 tests with zero failures, raw literal scan raw=0, strict validation RESULT: PASSED with Status closed and git status clean. Met: build ok line, gate 1 3783 tests in 319 suites passed, gate 2 3783 tests in 319 suites passed, strict validation RESULT: PASSED, git status clean.
- [ ] CHK-013 Manual checks in the running app. Open: the operator's.
