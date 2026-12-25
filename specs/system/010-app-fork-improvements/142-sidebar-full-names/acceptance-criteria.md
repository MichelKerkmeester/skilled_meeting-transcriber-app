---
title: "Acceptance Criteria: Show a cut folder name whole in the sidebar"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "sidebar full names acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/142-sidebar-full-names"
    last_updated_at: "2026-12-25T12:30:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-142-sidebar-full-names"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Show a cut folder name whole in the sidebar

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/142-sidebar-full-names`
**Level:** 2
**Status:** Draft
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given a folder name longer than its row, When the pointer rests on it, Then the whole name stands beside the row | `SidebarNameTipTests` prints `issues 0`, picture 23ae at 100 and 150 percent | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given a name that fits, When the pointer rests on it, Then no new tooltip shows | `SidebarNameTipTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given a window resize, When no pointer is on a row, Then no name is measured | The performance suite prints `issues 0`. The meeting page resize suite failed once in a batch on the place of its find field and passed all seven reruns | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given a shown name, When the row is pressed, dragged or left, Then the name goes away | Operator in the installed version | Unmet | - | - |
| AC-005 | REQ-005 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** No

Four criteria are met by tests and pictures. AC-004 needs a real pointer, so the operator checks it in the next installed version.
<!-- /ANCHOR:closure -->
