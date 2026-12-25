---
title: "Acceptance Criteria: Arrange, hide and add the cards of Insights on the page itself"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "insights editable dashboard acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/137-insights-editable-dashboard"
    last_updated_at: "2026-12-25T09:24:23Z"
    last_updated_by: "scaffold"
    recent_action: "Authored the acceptance criteria for this packet"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-137-insights-editable-dashboard"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Arrange, hide and add the cards of Insights on the page itself

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `system/010-app-fork-improvements/137-insights-editable-dashboard`
**Level:** 2
**Status:** Accepted
**Date:** 2026-12-25
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver | Verified-At |
|---|---|---|---|---|---|---|
| AC-001 | REQ-001 | Given the Insights page, When a card is moved or hidden, Then it happens there at once, without an editing mode and without another page, window or sheet | `InsightsCardLayoutTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-002 | REQ-002 | Given a card, When it is dropped at another place, Then it stays there and the others close the gap | `InsightsCardLayoutTests` prints `issues 0`, picture 21ae shows a held card | Met | - | e1f0e2e30 |
| AC-003 | REQ-003 | Given a card, When it is hidden, Then it leaves the page, stands unmarked in the Cards menu and comes back from there | `InsightsCardLayoutTests` prints `issues 0`, pictures 21ac and 21ag | Met | - | e1f0e2e30 |
| AC-004 | REQ-004 | Given no change by the person, When the page opens at any width, Then it looks as before | The three present Insights suites print `issues 0` | Met | - | e1f0e2e30 |
| AC-005 | REQ-005 | Given a damaged, older or partial stored order, When the page opens, Then no card is lost and the page is never empty by accident | `InsightsCardLayoutTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-006 | REQ-006 | Given a keyboard or VoiceOver, When a card is moved or hidden, Then the result is the same as with a pointer | `InsightsCardLayoutTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-007 | REQ-007 | Given several steps, When Undo and Redo are used, Then each step goes back and forth, Reset layout too | `InsightsCardLayoutTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-008 | REQ-008 | Given a drag or a resize, When cards are counted, Then no card is described more often than before | `WindowResizePageWidthsTests` prints `issues 0` | Met | - | e1f0e2e30 |
| AC-009 | REQ-009 | Given every card hidden, When the page is read, Then it says so and offers the Cards menu | Picture 21ai says that all cards are hidden and offers the Cards menu | Met | - | e1f0e2e30 |
| AC-010 | REQ-010 | Given the documents, When the checkers run, Then they print zero violations | All checkers print `violations=0` | Met | - | e1f0e2e30 |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met by tests and pictures. A drag with a real pointer was not tried before the install.
<!-- /ANCHOR:closure -->
