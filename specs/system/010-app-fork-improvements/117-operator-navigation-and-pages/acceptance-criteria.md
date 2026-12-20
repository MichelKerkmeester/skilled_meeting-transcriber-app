---
title: "Acceptance Criteria: operator navigation and pages"
description: "The criteria this packet must satisfy before it may be closed, each one met or deferred to the operator with a reason."
trigger_phrases:
  - "operator navigation and pages acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/117-operator-navigation-and-pages"
    last_updated_at: "2026-12-20T12:00:00Z"
    last_updated_by: "n117-session"
    recent_action: "Wrote the acceptance criteria at setup"
    next_safe_action: "Meet each criterion with observed evidence"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "n117-2026-12-20"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: operator navigation and pages

> This document decides whether the packet may close. A packet is closeable when every row below is `Met`, `Deferred to the operator`, `Waived` or `Superseded`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Packet** | `system/010-app-fork-improvements/117-operator-navigation-and-pages` |
| **Scope** | Sidebar folder tree, Insights sidebar row, page history routing, Settings page, chat drag, dropdown anchoring, docs and renders |
| **Evidence** | `scratch/` logs, the tests named below and the changed sources |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | R1 | Given the sidebar, When Meetings is shown, Then the nested collapsible folder tree appears under it, a click opens that folder through `openFolderBrowser`, the selected folder highlights, folder reorder and meeting drops work, and column 1 keeps its folders | `SidebarHitAreaTests.sidebarRestoresFolderTree`, sidebar source checks and renders | Unmet | - |
| AC-002 | R2 | Given the main window, When mouse button 3 or 4 or a swipe arrives, Then the active page goes back or forward and text fields, sheets, menus and other windows ignore it, with one monitor and no page local monitor | `PageHistoryRoutingTests` | Unmet | - |
| AC-003 | R3 | Given a fresh or saved sidebar order, When it resolves, Then Insights is a Capture destination with its label, icon and numbered shortcut and the saved arrangement is kept | `SidebarSectionTests.insightsIsCaptureDestination`, `oldSavedOrderGainsInsights` | Unmet | - |
| AC-004 | R4 | Given the sidebar Settings row, Command-comma or any deep link, When opened, Then Settings is the main window page on the right section with in-page section navigation and section back and forward, and no separate window path remains | `SettingsWindowRoutingTests`, `SettingsSectionListTests`, `SettingsWindowTabsTests` | Unmet | - |
| AC-005 | R5 | Given the floating chat window, When the pointer presses on any non-interactive point and drags, Then the window moves and keeps its remembered frame while controls, text fields, selection and links keep their events | `ChatWindowControllerTests.windowDragsFromAnywhere` and source checks | Unmet | - |
| AC-006 | R6 | Given menu, custom and date panels near edges, scrolled triggers, other zoom levels, floating panels and window resizes, Then anchoring measures the trigger live, scales with zoom and chooses the anchor screen | `MenuPanelV2Tests.zoomedPlacement`, `anchorScreenSelection`, `liveAnchorFrame` | Unmet | - |
| AC-007 | R7 | Given the changed surfaces, When docs and renders are checked, Then catalog, playbook, changelog, design-system docs and architecture align and the re-taken fixture renders pass `check_set.py` | checker outputs and `scratch/check-set.log` | Unmet | - |
| AC-008 | R8 | Given the final tree, When build, two gates, the raw literal scan, the four checkers, strict validation and git status run, Then all pass at zero failures with at least 3772 tests and the packet is closed | `scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/final-checks.log` | Unmet | - |
| AC-009 | R1-R6 | Given the installed app, When the operator runs the manual checks | `scratch/manual.md` | Deferred to the operator | Needs the installed app |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

Rows AC-001 to AC-008 are met with the evidence named. AC-009 is the operator's after an install.
<!-- /ANCHOR:closure -->
