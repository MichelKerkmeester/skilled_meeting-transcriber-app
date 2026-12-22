---
title: "Acceptance Criteria: the Settings window"
description: "The criteria this packet must satisfy before it may be closed, each one met, deferred to the operator with a reason, or waived."
trigger_phrases:
  - "settings window acceptance criteria"
  - "settings modal acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the Settings window

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.
> A deferred or waived row names its reason.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `093-settings-modal`
**Level:** 2
**Status:** Built locally on branch `q093`, not pushed or installed, manual and VoiceOver checks deferred to the operator
**Date:** 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given any window, When Settings, Models, Shortcuts or About is opened, Then one separate window shows it and the main window keeps its page | `deepLink`, `movedPages`, `ComputerUseSettingsTests`, done-check leg 2 | Met | - |
| AC-002 | REQ-002 | Given the window, When it opens, Then the toolbar holds the eight tabs and the search, and the title follows the tab | `tabOrder`, `title`, render `26-settings-general` | Met | - |
| AC-003 | REQ-003 | Given the window, When Escape, Command-W or Command-comma is pressed, Then it closes or opens on the last tab | `lastTabStore`, `escapeLayers`, done-check leg 2 | Met | - |
| AC-004 | REQ-004 | Given a deep link or `ui navigate`, When it runs, Then the window opens on its tab, pane or category and heading | `deepLink`, `destinationTabs`, `movedPages`, done-check leg 3 | Met | - |
| AC-005 | REQ-005 | Given a query, When typed, Then settings and shortcuts list with counts on the tabs and Return opens the first | `SettingsWindowSearchTests`, render `26d-settings-search-floating` | Met | - |
| AC-006 | REQ-006 | Given the sidebar, When drawn, Then it holds the main pages, Chat, Terminal and one Settings row with the badge | `grouping`, `viewMenuBindsEveryHint`, `updateBadgeRoute`, render `23e-sidebar-settings-update` | Met | - |
| AC-007 | REQ-007 | Given a zoom step, When the window opens, Then it grows with the zoom within the screen | `zoomedSize`, render `26e-settings-window-zoom` | Met | - |
| AC-008 | REQ-008 | Given the tab list, When the keys or VoiceOver are used, Then tabs move and read their place | `TranscriberToolbarTabsKeysTests` | Met | - |
| AC-009 | REQ-009 | Given the new and changed files, When read, Then none uses a native dropdown | `customControlsOnly`, done-check leg 2 | Met | - |
| AC-010 | REQ-010 | Given the design system, When read, Then the tab list is documented with tokens only and the reference named | done-check leg 5 | Met | - |
| AC-011 | REQ-011 | Given the final app tree, When built and gated twice, Then the build prints `ok` and both runs pass at or above 2928 tests | done-check legs 8 and 9 | Met | build `ok` at `378ffc22`, 3012 tests in 264 suites passed twice |
| AC-012 | REQ-012 | Given the docs and renders, When the checkers run, Then they keep their baselines and `check_set.py` passes | done-check legs 6, 7 and 10 | Met | catalog 1020 anchors with the one known finding, playbook 0, convention 0, README images PASS, `check_set.py` PASS on 202 pictures |
| AC-013 | REQ-002, REQ-003, REQ-005, REQ-006, REQ-008 | Given the installed app, When the operator checks the window, the keys, the search, the sidebar row and VoiceOver | `scratch/manual.md` five rows | Deferred to the operator | Needs the installed app, which waits until nothing is recording |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Not yet. AC-011 and AC-012 wait on the build, the gates and the renders.
<!-- /ANCHOR:closure -->
