---
title: "Checklist: settings-modal"
description: "The working checklist for the Settings window: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "settings window checklist"
  - "settings modal checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: settings-modal

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code and the screenshots land locally on branch `q093` with the Spec trailer. Nothing is pushed or installed. The manual and VoiceOver lines are the operator's.

## Window

- [x] CHK-001 Settings, Models, Shortcuts and About open in one separate window and the main window keeps its page. Met: `deepLink`, `movedPages`, `ComputerUseSettingsTests`, done-check leg 2.
- [x] CHK-002 The toolbar holds the eight tabs in order with the search at the trailing edge, and the title follows the tab. Met: `tabOrder`, `title`, render `26-settings-general`.
- [x] CHK-003 Command-comma opens it, Escape or Command-W closes it, and it reopens on the last tab. Met: `lastTabStore`, `escapeLayers`, done-check leg 2.
- [x] CHK-004 Every deep link goes through `openSettings` and lands on its tab and heading, `ui navigate` included. Met: `deepLink`, `destinationTabs`, done-check leg 3.
- [x] CHK-005 One search finds settings and shortcuts with counts on the tabs, and Command-F focuses it while the window is in front. Met: `SettingsWindowSearchTests`, `findTarget`, `resultInset`, renders `26d-settings-search-floating` and `26f-settings-search-shortcuts`.
- [x] CHK-006 The sidebar keeps the main pages, Chat and Terminal, and one Settings row at the foot with the badge. Met: `grouping`, `viewMenuBindsEveryHint`, `updateBadgeRoute`, render `23e-sidebar-settings-update`.
- [x] CHK-007 The window follows the zoom within the screen. Met: `zoomedSize`, render `26e-settings-window-zoom`.
- [x] CHK-008 The tab list has keys and VoiceOver reading. Met: `TranscriberToolbarTabsKeysTests`.
- [x] CHK-009 No new native dropdown, and the section menu is gone. Met: `customControlsOnly`, done-check leg 2.

## Build and docs

- [x] CHK-010 The tab list documented in the design-system README, HTML and mapping with tokens only and the reference named. Met: done-check leg 5.
- [x] CHK-011 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-012 Catalog, playbook, changelog, architecture, README and features list aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-013 Renders re-taken and `check_set.py` passes. Met: done-check leg 10.
- [ ] CHK-014 Manual and VoiceOver rows, deferred to the operator in `scratch/manual.md`.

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
- [x] CHK-103 [P1] 092 gate results read and the checker baseline captured at `418aa70b`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations
- [x] CHK-111 [P1] Theme roles and `rem` only in the new and changed code, no raw color
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No new SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu`, checked by `customControlsOnly`
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] The four new suites in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests. Evidence: 3012 tests in 264 suites twice, then 3014 in 264 twice after the refinement
- [ ] CHK-122 [P1] Manual and VoiceOver checks, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files
- [x] CHK-131 [P0] Third-party reference images removed from `research/references/`, links kept in `research/research.md`
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Catalog, playbook, changelog, ARCHITECTURE.md, README, user guide and design system updated
- [x] CHK-141 [P1] Catalog anchors moved and the anchor checker at baseline. Evidence: 1020 anchors, one known finding as at the base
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
| P0 Items | 8 | 7/8 |
| P1 Items | 7 | 5/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
