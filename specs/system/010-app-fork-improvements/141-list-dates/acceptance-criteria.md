---
title: "Acceptance Criteria: Write every list date as 25.12.2026"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "list dates acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/141-list-dates"
    last_updated_at: "2026-12-25T11:50:00Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-141-list-dates"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Write every list date as 25.12.2026

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/141-list-dates`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given a folder and the Folders column, When they show an older meeting, Then the date reads as `25.12.2026` | Pictures 01n, 01o and 01v at 100 and 150 percent | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given a narrow list, When dates and near days mix, Then none is cut and the faces stand on one line | `DesignSystemMoleculeTests` prints `issues 0`, pictures 01o and 01x | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given another year, When a date shows, Then its form is the same | Folder browser and People suites print `issues 0` | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given the lists in scope, When their suites run, Then they pass | The suites of the lists print `issues 0` | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met by tests and pictures.
<!-- /ANCHOR:closure -->
