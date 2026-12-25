---
title: "Acceptance Criteria: Show a hand over everything that can be dragged"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "drag hand cursor acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/140-drag-hand-cursor"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-140-drag-hand-cursor"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Show a hand over everything that can be dragged

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/140-drag-hand-cursor`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given a handle, When the pointer enters and drags, Then open and closed hand show in turn | `DragHandCursorTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given a hand, When the drag or the view ends, Then the arrow is back | `DragHandCursorTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given the present suites, When they run, Then they pass unchanged | Notes, sidebar and Insights suites print `issues 0` | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given the sources, When the test looks for hands, Then it finds the shared part only | `DragHandCursorTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met by tests. Only a person sees the hand itself, above all while macOS drags a folder or a heading, and the operator is asked after the install.
<!-- /ANCHOR:closure -->
