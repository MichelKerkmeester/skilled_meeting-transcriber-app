---
title: "Acceptance Criteria: Remove the Widgets feature with its code and stored data"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "remove widgets acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/136-remove-widgets"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-136-remove-widgets"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Remove the Widgets feature with its code and stored data

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/136-remove-widgets`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given the tree, When it is searched for widgets, Then only the purge and the notes on the removal are left | `git grep -il widget` names the purge and its call only | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given saved widget settings and look-alikes, When the app starts for the first time, Then exactly the four settings are gone and a second start deletes nothing | `RetiredFeatureCleanupTests` passed on made-up settings | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given a saved order or page name that names Widgets, When the app opens, Then the row is missing, other places are kept and the name opens Meetings | The sidebar suites passed | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given the meeting notice, Today cards, calendar and dictation, When Widgets is gone, Then none of them lost a function | Overlay, music, calendar and Today suites passed | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given the built app, When its permission texts are read, Then Bluetooth is not among them | `rg -n Bluetooth` prints nothing | Met | - | e1f0e2e30 |
| AC-006 | REQ-006 | Given the View menu, When its number keys are read, Then they run without a gap | The standard menu suite passed | Met | - | e1f0e2e30 |
| AC-007 | REQ-007 | Given an earlier library with widget settings, When it is copied, Then none of them arrives | `IdentityMigrationTests` passed | Met | - | e1f0e2e30 |
| AC-008 | REQ-008 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met. The purge has run on made-up settings only, and the next install is its first real run.
<!-- /ANCHOR:closure -->
