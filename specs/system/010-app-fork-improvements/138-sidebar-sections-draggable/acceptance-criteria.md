---
title: "Acceptance Criteria: Drag whole sections of the sidebar to another place"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "sidebar sections draggable acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/138-sidebar-sections-draggable"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-138-sidebar-sections-draggable"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Drag whole sections of the sidebar to another place

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/138-sidebar-sections-draggable`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given three sections, When one is dropped above or below another, Then it stays there with all its rows | `SidebarSectionOrderTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given no change by the person, When the sidebar opens, Then it looks as before | The present sidebar suites print `issues 0` | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given a saved row order of an earlier version, When a row or a section moves, Then neither order is lost | `SidebarSectionOrderTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given Capture above Library, When Command-1 is pressed, Then the first shown row opens, and the rail shows the same order | `SidebarSectionOrderTests` prints `issues 0`, picture 23ad shows the rail | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given a menu or VoiceOver, When a section is moved, Then the result is the same as with a pointer | `SidebarSectionOrderTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-006 | REQ-006 | Given a row, folder or meeting that is dragged, When it passes a section, Then no section mark shows | `SidebarSectionOrderTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-007 | REQ-007 | Given moved rows and sections, When Reset sidebar order is used, Then both are back | `SidebarSectionOrderTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-008 | REQ-008 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met by tests and pictures. A drag with a real pointer was not tried before the install.
<!-- /ANCHOR:closure -->
