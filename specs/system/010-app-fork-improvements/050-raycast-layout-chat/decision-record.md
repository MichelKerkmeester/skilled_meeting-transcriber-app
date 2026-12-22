---
title: "Decision Record: Phase 50: raycast-layout-chat"
description: "Records the supersession of this packet by 070-chat-popover-redesign, which replaced the Chat page with a separate chat window on purpose."
trigger_phrases:
  - "050-raycast-layout-chat operator decisions"
importance_tier: "normal"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/050-raycast-layout-chat"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Recorded the supersession by 070-chat-popover-redesign"
    next_safe_action: "The operator may reverse ADR-001"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "recb-lane-050"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
# Decision Record: Phase 50: raycast-layout-chat

<!-- SPECKIT_TEMPLATE_SOURCE: decision-record | v2.2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:adr-001 -->
## ADR-001: This packet closes as superseded by 070-chat-popover-redesign

### Metadata

| Field | Value |
|-------|-------|
| **Status** | Accepted, the operator may reverse it |
| **Date** | 2026-12-18 |
| **Deciders** | The recB lane session, closing the packet records and recording the replacement made by the later packet |

---

### Context

All five criteria of this packet were Met in the clone at 40385e5 on 2026-12-12 (the gate passed twice at 2099 tests in 194 suites and the build printed its `ok` line), and the work landed through later packets. 070-chat-popover-redesign later replaced the Chat page with a separate chat window on purpose: at HEAD `chat-terminal-page.swift` is deleted and `chat-popover-layout-tests.swift:405-415` asserts no source names the retired page, its mode switch or its tab route. The behavioral core survives in the window (Command-Return send, Escape order, the chat index logic in `chat-index-layout.swift`, Chat and Terminal as window modes).

### Decision

**We chose**: close this packet as superseded, keeping every criterion row Met with its observed evidence, and record the later packet and the code that replaced the area here instead of marking the rows Superseded.

**Why not mark the rows Superseded**: the rows record what was observed in the clone on 2026-12-12. Marking them Superseded would erase the evidence that the work was built, gated twice and reviewed, which the later packets built on.

**Doc fix applied by the recB lane on 2026-12-18**: `references/user-guide.md` items 6 and 11 no longer document the retired Chat page (verified at lines 59 and 64). Item 6 now says Command J opens the separate chat window and the Ask button opens the floating panel, and item 11 documents the chat window.

**Deliberately not done**: `transcriber-keyed-segments.swift` (`TranscriberKeyedSegments`, no usage at HEAD) is not deleted, because 107-component-library-reference records the operator's choice to merge the segment controls in a later packet (its implementation-summary.md). `pageStopsAnswer` (`meeting-chat-view.swift:1574`) is test-only and left in place. The patch artifact `scratch/050.patch` is gitignored (`.gitignore:41`) and absent, so the hand-back check cannot re-run.

### Consequences

**What improves**:
- The records name the later packet and the code that replaced this packet's Chat page
- The user guide no longer documents the retired page

**What it costs**:
- The patch artifact `scratch/050.patch` is gitignored and absent, so the hand-back check cannot re-run. The code is verified at HEAD instead

**Risks**: none known.

### Implementation

**What changes**: spec.md Status, the acceptance-criteria.md metadata and closure statement, implementation-summary.md, `references/user-guide.md`, and this record.

**How to roll back**: set the Status rows back, restore the user guide wording and remove this record.

**Operator items never ticked**: the live key-press checks for the retired page were never done (review.md section 6). The equivalent manual and VoiceOver checks for the chat window, plus the hidden install, are deferred to the operator by 070-chat-popover-redesign, 091 and 092.
<!-- /ANCHOR:adr-001 -->
